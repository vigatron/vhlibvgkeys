#!/usr/bin/env python3
"""Эталонный кодек потока GKeys (MSB-first).

Поддерживает:
  * декодирование GKeys-потока в список ключей и таблицу 36-битных слов;
  * кодирование списка ключей в GKeys-поток;
  * сверку реальных GKeys.bin с логами PUSHK (bf16_log_gkeys.txt);
  * эталон разбора полей одной записи GKey (`decode_gkey_record`, режим
    `--record`).

Формат описан в docs/format/gkeys_stream_format_v1.md.
"""
import argparse
import os
import re
import sys

BASE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

MAX_KEYS_FULL = 65536
MAX_KEY_LEN_FULL = 64
MAX_KEYS_RTL = 64
MAX_KEY_LEN_RTL = 4

TYPE_SINGLE = 0
TYPE_MONO = 1
TYPE_MULTI = 2
TYPE_UPSTAIRS = 3

TYPE_NAMES = {
    TYPE_SINGLE: "single",
    TYPE_MONO: "mono",
    TYPE_MULTI: "multi",
    TYPE_UPSTAIRS: "upstairs",
}
TYPE_BY_NAME = {v: k for k, v in TYPE_NAMES.items()}

class GKeysError(ValueError):
    """Ошибка формата/ограничений GKeys."""


class KeyCountError(GKeysError):
    """key_count вне допустимого диапазона."""


class KeyLengthError(GKeysError):
    """Длина ключа вне допустимого диапазона."""


class TruncatedStreamError(GKeysError):
    """Поток закончился до завершения всех полей."""


class BitReader:
    """Чтение полей MSB-first из байтового потока."""

    def __init__(self, data):
        self.data = bytes(data)
        self.pos = 0
        self.total_bits = len(self.data) * 8

    def read(self, nbits, name):
        if nbits <= 0:
            raise ValueError("nbits must be positive")
        if self.pos + nbits > self.total_bits:
            raise TruncatedStreamError(
                "поток оборван при чтении %s: нужен бит %d..%d, всего %d"
                % (name, self.pos, self.pos + nbits - 1, self.total_bits)
            )
        value = 0
        for _ in range(nbits):
            byte = self.data[self.pos >> 3]
            bit = (byte >> (7 - (self.pos & 7))) & 1
            value = (value << 1) | bit
            self.pos += 1
        return value


class BitWriter:
    """Запись полей MSB-first в битовый поток."""

    def __init__(self):
        self.bits = []

    def write(self, value, nbits):
        if nbits <= 0:
            raise ValueError("nbits must be positive")
        if value < 0 or value >= (1 << nbits):
            raise ValueError("value=%d не помещается в %d бит" % (value, nbits))
        for shift in range(nbits - 1, -1, -1):
            self.bits.append((value >> shift) & 1)

    def write_bitstring(self, bitstring):
        for pos, ch in enumerate(bitstring):
            if ch not in "01":
                raise ValueError(
                    "недопустимый символ tail_bits[%d]=%r" % (pos, ch)
                )
            self.bits.append(int(ch))

    def pad_to_byte(self, pad_bit):
        if pad_bit not in (0, 1):
            raise ValueError("pad_bit must be 0 or 1")
        pad = (-len(self.bits)) % 8
        if pad:
            self.write(((1 << pad) - 1) if pad_bit else 0, pad)
        return pad

    def to_bytes(self):
        if len(self.bits) % 8:
            raise ValueError("битовый поток не выровнен по байту")
        out = bytearray()
        for pos in range(0, len(self.bits), 8):
            value = 0
            for bit in self.bits[pos:pos + 8]:
                value = (value << 1) | bit
            out.append(value)
        return bytes(out)


def normalize_key_spec(spec, index=0):
    """Проверить описание ключа и вернуть нормализованный словарь.

    Формат spec:
      single:   {"type": "single", "value": 0..255}
      mono:     {"type": "mono", "len": 1..64, "value": 0..255}
      multi:    {"type": "multi", "reso": 1..8, "values": [..]}
      upstairs: {"type": "upstairs", "len": 1..64,
                 "from": 0..255, "step": 0..255}
    """
    if not isinstance(spec, dict) or "type" not in spec:
        raise ValueError("key[%d]: ожидается dict с полем 'type'" % index)
    tval = spec["type"]
    if isinstance(tval, str):
        if tval not in TYPE_BY_NAME:
            raise ValueError("key[%d]: неизвестный тип %r" % (index, tval))
        tcode = TYPE_BY_NAME[tval]
    elif isinstance(tval, int) and tval in TYPE_NAMES:
        tcode = tval
    else:
        raise ValueError("key[%d]: неизвестный тип %r" % (index, tval))

    if tcode == TYPE_SINGLE:
        value = int(spec["value"])
        if not 0 <= value <= 255:
            raise ValueError("key[%d]: single value вне 0..255" % index)
        data = bytes([value])
        return {
            "type": TYPE_NAMES[tcode],
            "type_code": tcode,
            "len": 1,
            "data": data,
            "value": value,
        }

    if tcode == TYPE_MONO:
        length = int(spec["len"])
        value = int(spec["value"])
        if not 1 <= length <= MAX_KEY_LEN_FULL:
            raise ValueError("key[%d]: mono len=%d вне 1..64" % (index, length))
        if not 0 <= value <= 255:
            raise ValueError("key[%d]: mono value вне 0..255" % index)
        data = bytes([value]) * length
        return {
            "type": TYPE_NAMES[tcode],
            "type_code": tcode,
            "len": length,
            "data": data,
            "value": value,
        }

    if tcode == TYPE_MULTI:
        reso = int(spec["reso"])
        values = [int(v) for v in spec["values"]]
        length = len(values)
        if not 1 <= reso <= 8:
            raise ValueError("key[%d]: multi reso=%d вне 1..8" % (index, reso))
        if not 1 <= length <= MAX_KEY_LEN_FULL:
            raise ValueError("key[%d]: multi len=%d вне 1..64" % (index, length))
        limit = 1 << reso
        for pos, value in enumerate(values):
            if not 0 <= value < limit:
                raise ValueError(
                    "key[%d]: multi value[%d]=%d не помещается в %d бит"
                    % (index, pos, value, reso)
                )
        data = bytes(values)
        return {
            "type": TYPE_NAMES[tcode],
            "type_code": tcode,
            "len": length,
            "data": data,
            "reso": reso,
            "values": values,
        }

    length = int(spec["len"])
    first = int(spec["from"])
    step = int(spec["step"])
    if not 1 <= length <= MAX_KEY_LEN_FULL:
        raise ValueError("key[%d]: upstairs len=%d вне 1..64" % (index, length))
    if not 0 <= first <= 255 or not 0 <= step <= 255:
        raise ValueError("key[%d]: upstairs from/step вне 0..255" % index)
    data = bytes(((first + n * step) & 0xFF) for n in range(length))
    return {
        "type": TYPE_NAMES[tcode],
        "type_code": tcode,
        "len": length,
        "data": data,
        "from": first,
        "step": step,
    }


def expand_key_specs(specs):
    """Нормализовать список описаний ключей (для эталонных проверок)."""
    return [normalize_key_spec(spec, i) for i, spec in enumerate(specs)]


def encode_gkeys(keys, pad_bit=0, tail_bits=""):
    """Закодировать список ключей в байтовый GKeys-поток.

    pad_bit  — значение битов выравнивания до границы байта;
    tail_bits — строка из '0'/'1', добавляемая после ключей до выравнивания
                (имитация начала следующей секции полного PUSH-потока).
    """
    if not 1 <= len(keys) <= MAX_KEYS_FULL:
        raise ValueError("число ключей %d вне 1..65536" % len(keys))

    writer = BitWriter()
    writer.write(len(keys) - 1, 16)

    for i, spec in enumerate(keys):
        key = normalize_key_spec(spec, i)
        tcode = key["type_code"]
        writer.write(tcode, 2)
        if tcode == TYPE_SINGLE:
            writer.write(key["value"], 8)
        elif tcode == TYPE_MONO:
            writer.write(key["len"] - 1, 6)
            writer.write(key["value"], 8)
        elif tcode == TYPE_MULTI:
            writer.write(key["reso"] - 1, 3)
            writer.write(key["len"] - 1, 6)
            for value in key["values"]:
                writer.write(value, key["reso"])
        else:
            writer.write(key["len"] - 1, 6)
            writer.write(key["from"], 8)
            writer.write(key["step"], 8)

    writer.write_bitstring(tail_bits)
    writer.pad_to_byte(pad_bit)
    return writer.to_bytes()


def decode_gkeys(data, max_keys=MAX_KEYS_FULL, max_len=MAX_KEY_LEN_FULL):
    """Декодировать байтовый GKeys-поток.

    max_keys/max_len позволяют применить ограничения RTL:
      decode_gkeys(data, max_keys=64, max_len=4).
    Возвращает dict:
      key_count, keys, used_bits, tail_bits, total_bits.
    """
    reader = BitReader(data)
    key_count = reader.read(16, "key_count") + 1
    if key_count > max_keys:
        raise KeyCountError("key_count=%d > %d" % (key_count, max_keys))

    keys = []
    for index in range(key_count):
        tcode = reader.read(2, "key[%d].ktype" % index)
        if tcode == TYPE_SINGLE:
            value = reader.read(8, "key[%d].value" % index)
            length = 1
            if length > max_len:
                raise KeyLengthError(
                    "key[%d]: len=%d > %d" % (index, length, max_len)
                )
            keys.append({
                "type": TYPE_NAMES[tcode],
                "type_code": tcode,
                "len": length,
                "data": bytes([value]),
                "value": value,
            })
        elif tcode == TYPE_MONO:
            length = reader.read(6, "key[%d].len" % index) + 1
            if length > max_len:
                raise KeyLengthError(
                    "key[%d]: len=%d > %d" % (index, length, max_len)
                )
            value = reader.read(8, "key[%d].value" % index)
            keys.append({
                "type": TYPE_NAMES[tcode],
                "type_code": tcode,
                "len": length,
                "data": bytes([value]) * length,
                "value": value,
            })
        elif tcode == TYPE_MULTI:
            reso = reader.read(3, "key[%d].reso" % index) + 1
            length = reader.read(6, "key[%d].len" % index) + 1
            if length > max_len:
                raise KeyLengthError(
                    "key[%d]: len=%d > %d" % (index, length, max_len)
                )
            values = []
            for pos in range(length):
                values.append(
                    reader.read(reso, "key[%d].value[%d]" % (index, pos))
                )
            keys.append({
                "type": TYPE_NAMES[tcode],
                "type_code": tcode,
                "len": length,
                "data": bytes(values),
                "reso": reso,
                "values": values,
            })
        else:
            length = reader.read(6, "key[%d].len" % index) + 1
            if length > max_len:
                raise KeyLengthError(
                    "key[%d]: len=%d > %d" % (index, length, max_len)
                )
            first = reader.read(8, "key[%d].from" % index)
            step = reader.read(8, "key[%d].step" % index)
            data = bytes(((first + n * step) & 0xFF) for n in range(length))
            keys.append({
                "type": TYPE_NAMES[tcode],
                "type_code": tcode,
                "len": length,
                "data": data,
                "from": first,
                "step": step,
            })

    used_bits = reader.pos
    total_bits = len(reader.data) * 8
    return {
        "key_count": key_count,
        "keys": keys,
        "used_bits": used_bits,
        "tail_bits": total_bits - used_bits,
        "total_bits": total_bits,
    }


def decode_gkey_record(ktype, data):
    """Эталон разбора полей одной записи GKey (для gkeyistream и векторов).

    ktype — 0..3 (00 single, 01 mono, 10 multi, 11 upstairs);
    data  — 48-битное окно payload без ktype (int или bytes(6), MSB-first).
    Возвращает dict:
      ktype, bcnt_in, bcnt_out, db0, db1, db2, db3, err.
    bcnt_in включает 2 бита ktype; при ошибке все выходы нулевые.
    """
    if isinstance(ktype, bool) or not isinstance(ktype, int) \
            or ktype not in (TYPE_SINGLE, TYPE_MONO, TYPE_MULTI, TYPE_UPSTAIRS):
        raise ValueError("ktype=%r вне 0..3" % (ktype,))

    if isinstance(data, (bytes, bytearray)):
        if len(data) != 6:
            raise ValueError("data должно быть 6 байт, получено %d" % len(data))
        data_int = int.from_bytes(data, "big")
    else:
        data_int = int(data)
        if not 0 <= data_int < (1 << 48):
            raise ValueError("data48=0x%x вне диапазона 0..2^48-1" % data_int)

    reader = BitReader(data_int.to_bytes(6, "big"))
    result = {
        "ktype": ktype,
        "bcnt_in": 0,
        "bcnt_out": 0,
        "db0": 0,
        "db1": 0,
        "db2": 0,
        "db3": 0,
        "err": 0,
    }

    def set_error():
        result["err"] = 1
        return result

    if ktype == TYPE_SINGLE:
        value = reader.read(8, "value")
        result["bcnt_in"] = 10
        result["bcnt_out"] = 8
        result["db0"] = value
        return result

    if ktype == TYPE_MONO:
        len_m1 = reader.read(6, "len")
        if len_m1 > MAX_KEY_LEN_RTL - 1:
            return set_error()
        length = len_m1 + 1
        value = reader.read(8, "value")
        result["bcnt_in"] = 16
        result["bcnt_out"] = length * 8
        for pos in range(length):
            result["db%d" % pos] = value
        return result

    if ktype == TYPE_MULTI:
        reso = reader.read(3, "reso") + 1
        len_m1 = reader.read(6, "len")
        if len_m1 > MAX_KEY_LEN_RTL - 1:
            return set_error()
        length = len_m1 + 1
        values = [reader.read(reso, "value[%d]" % pos)
                  for pos in range(length)]
        result["bcnt_in"] = 2 + 3 + 6 + length * reso
        result["bcnt_out"] = length * 8
        for pos, value in enumerate(values):
            # Значения расширяются нулями в старшие биты до 8 бит.
            result["db%d" % pos] = value
        return result

    # TYPE_UPSTAIRS (11): len-1, from, step; байты по модулю 256.
    len_m1 = reader.read(6, "len")
    if len_m1 > MAX_KEY_LEN_RTL - 1:
        return set_error()
    length = len_m1 + 1
    first = reader.read(8, "from")
    step = reader.read(8, "step")
    result["bcnt_in"] = 24
    result["bcnt_out"] = length * 8
    for pos in range(length):
        result["db%d" % pos] = (first + pos * step) & 0xFF
    return result


def pack_key_word(key):
    """Собрать 36-битное слово таблицы для ключа длиной 1..4 байта."""
    data = key["data"]
    if not 1 <= len(data) <= MAX_KEY_LEN_RTL:
        raise KeyLengthError("нельзя упаковать ключ длины %d" % len(data))
    padded = list(data) + [0] * (MAX_KEY_LEN_RTL - len(data))
    klen = len(data) - 1
    return ((klen & 0xF) << 32) | (padded[0] << 24) | (padded[1] << 16) \
        | (padded[2] << 8) | padded[3]


def table_words(keys):
    """Список 36-битных слов таблицы для ключей (длина каждого 1..4)."""
    return [pack_key_word(key) for key in keys]


def parse_gkeys_log(path):
    """Разобрать текстовый лог PUSHK bf16_log_gkeys.txt."""
    total = None
    keys = []
    with open(path, encoding="utf-8") as f:
        for line in f:
            m = re.search(r"Total\s*:\s*(\d+)\s+keys", line)
            if m:
                total = int(m.group(1))
                continue
            m = re.match(
                r"^\s*SEQ #(\d+)\s+.*?T=\[([sm*u])\]\s+(.*?)\s+CNT=",
                line,
            )
            if not m:
                continue
            seq = int(m.group(1))
            if seq != len(keys):
                raise GKeysError(
                    "лог %s: нарушен SEQ #%d (ожидался #%d)"
                    % (path, seq, len(keys))
                )
            tchar = m.group(2)
            tokens = m.group(3).split()
            data = bytearray()
            for token in tokens:
                if not re.fullmatch(r"[0-9A-Fa-f]{2}", token):
                    raise GKeysError("лог %s: неверный байт %r" % (path, token))
                data.append(int(token, 16))
            tcode = TYPE_BY_NAME[{
                "s": "single",
                "m": "mono",
                "*": "multi",
                "u": "upstairs",
            }[tchar]]
            keys.append({
                "type": TYPE_NAMES[tcode],
                "type_code": tcode,
                "len": len(data),
                "data": bytes(data),
            })
    return {"total": total, "keys": keys}


def check_vector_file(bin_path, log_path):
    """Проверить один GKeys.bin против bf16_log_gkeys.txt."""
    with open(bin_path, "rb") as f:
        data = f.read()
    decoded = decode_gkeys(data, max_keys=MAX_KEYS_RTL, max_len=MAX_KEY_LEN_RTL)
    logged = parse_gkeys_log(log_path)

    if logged["total"] is not None and logged["total"] != decoded["key_count"]:
        raise GKeysError(
            "key_count=%d, в логе Total=%d"
            % (decoded["key_count"], logged["total"])
        )
    if len(logged["keys"]) != decoded["key_count"]:
        raise GKeysError(
            "key_count=%d, в логе строк ключей=%d"
            % (decoded["key_count"], len(logged["keys"]))
        )
    for index, (got, exp) in enumerate(zip(decoded["keys"], logged["keys"])):
        if got["type_code"] != exp["type_code"]:
            raise GKeysError(
                "key[%d]: тип %s, в логе %s"
                % (index, got["type"], exp["type"])
            )
        if got["data"] != exp["data"]:
            raise GKeysError(
                "key[%d]: данные %s, в логе %s"
                % (index, got["data"].hex(), exp["data"].hex())
            )
        if got["len"] != exp["len"]:
            raise GKeysError(
                "key[%d]: длина %d, в логе %d"
                % (index, got["len"], exp["len"])
            )
    return decoded


def check_vectors(vectors_root):
    """Проверить все examples/vectors/*/GKeys.bin против логов."""
    names = []
    for entry in sorted(os.listdir(vectors_root)):
        vdir = os.path.join(vectors_root, entry)
        if os.path.isdir(vdir) and os.path.isfile(os.path.join(vdir, "GKeys.bin")):
            names.append(entry)

    if not names:
        raise GKeysError("в %s не найдены каталоги с GKeys.bin" % vectors_root)

    ok = True
    print("%-32s %5s %6s %9s %8s  %s" % (
        "vector", "bytes", "keys", "used_bit", "tail_bit", "result"
    ))
    for name in names:
        vdir = os.path.join(vectors_root, name)
        bin_path = os.path.join(vdir, "GKeys.bin")
        log_path = os.path.join(vdir, name + ".bf16_log_gkeys.txt")
        if not os.path.isfile(log_path):
            log_path = os.path.join(vdir, "bf16_log_gkeys.txt")
        try:
            decoded = check_vector_file(bin_path, log_path)
            with open(bin_path, "rb") as f:
                nbytes = len(f.read())
            table_words(decoded["keys"])
            print("%-32s %5d %6d %9d %8d  OK" % (
                name, nbytes, decoded["key_count"],
                decoded["used_bits"], decoded["tail_bits"]
            ))
        except (OSError, GKeysError) as exc:
            ok = False
            print("%-32s FAIL: %s" % (name, exc))
    return ok


def print_decoded(decoded, with_words=False):
    print("keys=%d used_bits=%d tail_bits=%d total_bits=%d" % (
        decoded["key_count"], decoded["used_bits"],
        decoded["tail_bits"], decoded["total_bits"]
    ))
    for index, key in enumerate(decoded["keys"]):
        extra = ""
        if key["type"] == "multi":
            extra = " reso=%d" % key["reso"]
        elif key["type"] == "upstairs":
            extra = " from=0x%02x step=0x%02x" % (key["from"], key["step"])
        elif key["type"] in ("single", "mono"):
            extra = " value=0x%02x" % key["value"]
        print("  #%03d %-8s len=%2d%s data=%s" % (
            index, key["type"], key["len"], extra, key["data"].hex(" ")
        ))
    if with_words:
        for index, word in enumerate(table_words(decoded["keys"])):
            print("  word[%03d] = 0x%09x" % (index, word))


def parse_int_token(text):
    """Разобрать целое из CLI: 0x.. или десятичное, иначе hex."""
    text = text.strip()
    try:
        return int(text, 0)
    except ValueError:
        return int(text, 16)


def main():
    parser = argparse.ArgumentParser(description="Эталонный кодек GKeys")
    parser.add_argument(
        "--check-vectors", action="store_true",
        help="проверить examples/vectors/*/GKeys.bin против логов"
    )
    parser.add_argument(
        "--vectors-root", default=os.path.join(BASE, "examples", "vectors"),
        help="каталог с векторами (по умолчанию examples/vectors)"
    )
    parser.add_argument(
        "--decode", metavar="PATH", help="декодировать GKeys.bin"
    )
    parser.add_argument(
        "--rtl", action="store_true",
        help="применить ограничения RTL: key_count<=64, len<=4"
    )
    parser.add_argument(
        "--words", action="store_true",
        help="показать 36-битные слова таблицы при --decode"
    )
    parser.add_argument(
        "--record", nargs=2, metavar=("KTYPE", "DATA48"),
        help="эталон разбора записи GKey: ktype (0..3) и data48 (hex/dec)"
    )
    args = parser.parse_args()

    if args.record is not None:
        try:
            ktype = parse_int_token(args.record[0])
            data48 = parse_int_token(args.record[1])
            res = decode_gkey_record(ktype, data48)
            print(
                "ktype=%d bcnt_in=%d bcnt_out=%d "
                "db0=0x%02x db1=0x%02x db2=0x%02x db3=0x%02x err=%d" % (
                    res["ktype"], res["bcnt_in"], res["bcnt_out"],
                    res["db0"], res["db1"], res["db2"], res["db3"],
                    res["err"],
                )
            )
        except ValueError as exc:
            print("ERROR: %s" % exc, file=sys.stderr)
            return 1
        return 0

    if args.check_vectors:
        try:
            ok = check_vectors(args.vectors_root)
        except (OSError, GKeysError) as exc:
            print("ERROR: %s" % exc, file=sys.stderr)
            return 1
        return 0 if ok else 1

    if args.decode:
        try:
            with open(args.decode, "rb") as f:
                data = f.read()
            kwargs = {}
            if args.rtl:
                kwargs = {"max_keys": MAX_KEYS_RTL, "max_len": MAX_KEY_LEN_RTL}
            decoded = decode_gkeys(data, **kwargs)
            print_decoded(decoded, with_words=args.words)
        except (OSError, GKeysError) as exc:
            print("ERROR: %s" % exc, file=sys.stderr)
            return 1
        return 0

    parser.print_help()
    return 0


if __name__ == "__main__":
    sys.exit(main())
