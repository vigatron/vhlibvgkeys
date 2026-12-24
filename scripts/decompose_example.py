#!/usr/bin/env python3
"""Декомпозиция GKeys.bin в таблицу Markdown (формат v1).

Читает битстрим MSB-first, разбирает заголовок key_count и каждую запись
ключа, выводит сводку и таблицу с позициями, полями и восстановленными
байтами. Формат: docs/format/gkeys_stream_format_v1.md.
"""
import argparse
import os
import sys

MAX_KEYS = 65536
MAX_KEY_LEN = 64
MAX_RESO = 8

TYPE_NAMES = {
    0: "single",
    1: "mono",
    2: "multi",
    3: "upstairs",
}


class GKeysError(ValueError):
    """Ошибка формата GKeys."""


class BitReader:
    """Чтение полей MSB-first из байтового потока."""

    def __init__(self, data):
        self.data = bytes(data)
        self.pos = 0
        self.total_bits = len(self.data) * 8

    def read(self, nbits, name):
        if nbits <= 0:
            raise ValueError("nbits must be positive")
        end = self.pos + nbits
        if end > self.total_bits:
            raise GKeysError(
                "обрыв потока при чтении %s: нужны биты %d..%d, всего %d бит"
                % (name, self.pos, end - 1, self.total_bits)
            )
        value = 0
        for _ in range(nbits):
            byte = self.data[self.pos >> 3]
            value = (value << 1) | ((byte >> (7 - (self.pos & 7))) & 1)
            self.pos += 1
        return value


def bits_slice(data, start, end):
    """Строка из '0'/'1' для битов [start, end) в порядке MSB-first."""
    return "".join(
        "1" if (data[pos >> 3] >> (7 - (pos & 7))) & 1 else "0"
        for pos in range(start, end)
    )


def fmt_hex(value):
    return "0x%02x" % value


def decode_gkeys(data):
    """Разобрать GKeys-поток и вернуть сводку и список ключей с позициями."""
    reader = BitReader(data)
    reader.pos = 0
    key_count_m1 = reader.read(16, "key_count_m1")
    key_count = key_count_m1 + 1
    if key_count > MAX_KEYS:
        raise GKeysError("key_count=%d > %d" % (key_count, MAX_KEYS))

    keys = []
    for index in range(key_count):
        start_bit = reader.pos
        spans = []

        def read_field(nbits, name):
            start = reader.pos
            value = reader.read(nbits, "key[%d].%s" % (index, name))
            spans.append((start, reader.pos))
            return value

        tcode = read_field(2, "ktype")
        if tcode == 0:
            value = read_field(8, "value")
            length = 1
            key_data = bytes([value])
            composition = "value=%s" % fmt_hex(value)
        elif tcode == 1:
            len_m1 = read_field(6, "len_m1")
            length = len_m1 + 1
            if length > MAX_KEY_LEN:
                raise GKeysError(
                    "key[%d]: len=%d > %d" % (index, length, MAX_KEY_LEN)
                )
            value = read_field(8, "value")
            key_data = bytes([value]) * length
            composition = "len_m1=%d, value=%s" % (len_m1, fmt_hex(value))
        elif tcode == 2:
            reso_m1 = read_field(3, "reso_m1")
            reso = reso_m1 + 1
            if reso > MAX_RESO:
                raise GKeysError(
                    "key[%d]: reso=%d > %d" % (index, reso, MAX_RESO)
                )
            len_m1 = read_field(6, "len_m1")
            length = len_m1 + 1
            if length > MAX_KEY_LEN:
                raise GKeysError(
                    "key[%d]: len=%d > %d" % (index, length, MAX_KEY_LEN)
                )
            values = []
            for pos in range(length):
                values.append(read_field(reso, "value[%d]" % pos))
            key_data = bytes(values)
            composition = "reso_m1=%d, len_m1=%d, values=[%s]" % (
                reso_m1,
                len_m1,
                ", ".join(str(v) for v in values),
            )
        else:
            len_m1 = read_field(6, "len_m1")
            length = len_m1 + 1
            if length > MAX_KEY_LEN:
                raise GKeysError(
                    "key[%d]: len=%d > %d" % (index, length, MAX_KEY_LEN)
                )
            first = read_field(8, "from")
            step = read_field(8, "step")
            key_data = bytes(((first + n * step) & 0xFF) for n in range(length))
            composition = "len_m1=%d, from=%s, step=%s" % (
                len_m1,
                fmt_hex(first),
                fmt_hex(step),
            )

        end_bit = reader.pos
        bit_groups = " ".join(
            bits_slice(reader.data, span_start, span_end)
            for span_start, span_end in spans
        )
        keys.append({
            "index": index,
            "start_bit": start_bit,
            "start_byte": start_bit >> 3,
            "start_bit_in_byte": start_bit & 7,
            "end_bit": end_bit,
            "bits": end_bit - start_bit,
            "type_code": tcode,
            "type": TYPE_NAMES[tcode],
            "len": length,
            "composition": composition,
            "data": key_data,
            "bit_groups": bit_groups,
        })

    used_bits = reader.pos
    return {
        "key_count_m1": key_count_m1,
        "key_count": key_count,
        "keys": keys,
        "used_bits": used_bits,
        "tail_bits": reader.total_bits - used_bits,
        "total_bits": reader.total_bits,
    }


def render_markdown(input_path, decoded):
    name = os.path.basename(input_path)
    total_bits = decoded["total_bits"]
    lines = [
        "# Декомпозиция GKeys: `%s`" % name,
        "",
        "- Файл: `%s`" % input_path,
        "- Размер: %d байт (%d бит)" % (total_bits // 8, total_bits),
        "- Заголовок: байт 0, бит 0, 16 бит; `key_count_m1` = %d (`0x%04x`), "
        "ключей: %d" % (
            decoded["key_count_m1"],
            decoded["key_count_m1"],
            decoded["key_count"],
        ),
        "- Использовано бит: %d" % decoded["used_bits"],
        "- Остаток после ключей: %d бит "
        "(паддинг / возможное начало следующей секции)" % decoded["tail_bits"],
        "",
        "Нумерация бит: MSB-first, бит 0 — старший бит байта; номер ключа с 0.",
        "",
        "## Таблица 1 — декомпозиция ключей",
        "",
        "| № | Тип | Старт. байт | Старт. бит | Смещение, бит | Длина, бит "
        "| Байты ключа |",
        "|---:|---|---:|---:|---:|---:|---|",
    ]
    for key in decoded["keys"]:
        lines.append(
            "| %d | `%s` %s | %d | %d | %d | %d | `%s` |"
            % (
                key["index"],
                format(key["type_code"], "02b"),
                key["type"],
                key["start_byte"],
                key["start_bit_in_byte"],
                key["start_bit"],
                key["bits"],
                key["data"].hex(" "),
            )
        )
    lines.extend([
        "",
        "## Таблица 2 — битовое представление и состав записей",
        "",
        "| № | Битовое представление | Состав записи |",
        "|---:|---|---|",
    ])
    for key in decoded["keys"]:
        lines.append(
            "| %d | `%s` | `%s` |"
            % (key["index"], key["bit_groups"], key["composition"])
        )
    lines.append("")
    return "\n".join(lines)


def default_output_path(input_path):
    dirname = os.path.dirname(input_path)
    stem = os.path.splitext(os.path.basename(input_path))[0]
    return os.path.join(dirname, stem + "_decompose.md")


def main():
    parser = argparse.ArgumentParser(
        description="Декомпозиция GKeys.bin в таблицу Markdown"
    )
    parser.add_argument(
        "input", metavar="GKEYS_BIN",
        help="входной бинарный файл GKeys (например, GKeys.bin)"
    )
    parser.add_argument(
        "-o", "--output", metavar="MD",
        help="выходной .md (по умолчанию <stem>_decompose.md рядом с входом)"
    )
    args = parser.parse_args()
    output_path = args.output or default_output_path(args.input)

    try:
        with open(args.input, "rb") as f:
            data = f.read()
        decoded = decode_gkeys(data)
        markdown = render_markdown(args.input, decoded)
        with open(output_path, "w", encoding="utf-8", newline="\n") as f:
            f.write(markdown)
    except (OSError, GKeysError) as exc:
        print("ERROR: %s" % exc, file=sys.stderr)
        return 1

    print(
        "Записано: %s (ключей: %d, использовано бит: %d)"
        % (output_path, decoded["key_count"], decoded["used_bits"])
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
