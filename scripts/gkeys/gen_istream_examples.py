#!/usr/bin/env python3
"""Генератор векторов gkeyistream для реальных потоков examples/vectors.

Для каждого каталога examples/vectors/* с файлом GKeys.bin читается поток
через эталон scripts/tools/gkeys_ref.py (decode_gkeys с ограничениями RTL
max_keys=64, max_len=4) и проверяется против bf16_log_gkeys.txt.

Формат строки выходного файла istream_examples.hex (128 бит hex):
  заголовок потока (бит 127 = 1):
    [126:125] stream_id
    [124:113] key_count
    [112:100] used_bits  (включая 16-битный key_count)
    [99:87]   total_bits
  запись ключа (бит 127 = 0):
    [126:125] stream_id
    [124:117] key_idx
    [116:113] nreq
    [112:92]  reqpack  — 7 полей по 3 бита (ширина запроса минус 1)
    [91:56]   exp_word — 36 бит {klen, b0, b1, b2, b3}
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "scripts", "tools"))
import gkeys_ref as G


def key_widths(key):
    """Последовательность ширин запросов gkeyistream для ключа."""
    tcode = key["type_code"]
    if tcode == G.TYPE_SINGLE:
        return [2, 8]
    if tcode == G.TYPE_MONO:
        return [2, 6, 8]
    if tcode == G.TYPE_MULTI:
        return [2, 3, 6] + [key["reso"]] * key["len"]
    return [2, 6, 8, 8]


def pack_reqpack(widths):
    if len(widths) > 7:
        raise ValueError("слишком много запросов: %d" % len(widths))
    value = 0
    for pos in range(7):
        width = widths[pos] if pos < len(widths) else 1
        value = (value << 3) | ((width - 1) & 7)
    return value


def collect():
    vectors_root = os.path.join(ROOT, "examples", "vectors")
    names = []
    for entry in sorted(os.listdir(vectors_root)):
        vdir = os.path.join(vectors_root, entry)
        if os.path.isdir(vdir) and os.path.isfile(
                os.path.join(vdir, "GKeys.bin")):
            names.append(entry)
    if not names:
        raise G.GKeysError("не найдены examples/vectors/*/GKeys.bin")

    lines = []
    for sid, name in enumerate(names):
        vdir = os.path.join(vectors_root, name)
        bin_path = os.path.join(vdir, "GKeys.bin")
        log_path = os.path.join(vdir, name + ".bf16_log_gkeys.txt")
        if not os.path.isfile(log_path):
            log_path = os.path.join(vdir, "bf16_log_gkeys.txt")
        decoded = G.check_vector_file(bin_path, log_path)

        header = (1 << 127) | ((sid & 3) << 125)
        header |= (decoded["key_count"] & 0xFFF) << 113
        header |= (decoded["used_bits"] & 0x1FFF) << 100
        header |= (decoded["total_bits"] & 0x1FFF) << 87
        lines.append(header)

        for idx, key in enumerate(decoded["keys"]):
            widths = key_widths(key)
            reqpack = pack_reqpack(widths)
            exp_word = G.pack_key_word(key)
            word = ((sid & 3) << 125)
            word |= (idx & 0xFF) << 117
            word |= (len(widths) & 0xF) << 113
            word |= (reqpack & 0x1FFFFF) << 92
            word |= (exp_word & 0xFFFFFFFFF) << 56
            lines.append(word)

    return names, lines


def main():
    try:
        names, lines = collect()
    except (OSError, ValueError, G.GKeysError) as exc:
        print("ERROR: %s" % exc, file=sys.stderr)
        return 1
    out_path = os.path.join(HERE, "istream_examples.hex")
    with open(out_path, "w", encoding="ascii") as f:
        for word in lines:
            f.write("%032x\n" % word)
    print("written: %s (%d streams, %d lines)" % (
        out_path, len(names), len(lines)))
    for sid, name in enumerate(names):
        print("  stream_id=%d %s" % (sid, name))
    return 0


if __name__ == "__main__":
    sys.exit(main())
