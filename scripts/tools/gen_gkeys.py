#!/usr/bin/env python3
"""Генератор синтетических GKeys-потоков.

Покрывает:
  * все типы ключей 00..11;
  * длины 1..4 (и полный диапазон формата 1..64 в отдельных проверках);
  * reso 1..8 для multi;
  * key_count = 1 и 64, а также максимальный поток 64 x multi len=4 reso=8;
  * невыровненные поля, паддинг и биты начала следующей секции.
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gkeys_ref as G


def build_suite():
    """Возвращает список (name, encode_kwargs, expected_key_specs)."""
    cases = []

    all_types = [
        {"type": "single", "value": 0x81},
        {"type": "mono", "len": 1, "value": 0x00},
        {"type": "mono", "len": 4, "value": 0xFF},
        {"type": "multi", "reso": 1, "values": [1]},
        {"type": "multi", "reso": 8, "values": [0x00, 0x7F, 0x80, 0xFF]},
        {"type": "upstairs", "len": 1, "from": 0xAA, "step": 0x01},
        {"type": "upstairs", "len": 4, "from": 0xFE, "step": 0x03},
    ]
    cases.append(("all_types", {}, all_types))

    len_sweep = []
    for length in range(1, 5):
        len_sweep.append({"type": "mono", "len": length, "value": 0x10 + length})
        len_sweep.append({
            "type": "multi", "reso": 5,
            "values": [((i * 7 + length) & 0x1F) for i in range(length)],
        })
        len_sweep.append({
            "type": "upstairs", "len": length,
            "from": 0x10 + length, "step": 0x11,
        })
    cases.append(("len_sweep", {}, len_sweep))

    reso_sweep = []
    for reso in range(1, 9):
        mask = (1 << reso) - 1
        values = [0, 1, mask, mask >> 1]
        reso_sweep.append({"type": "multi", "reso": reso, "values": values})
    cases.append(("reso_sweep", {}, reso_sweep))

    cases.append((
        "key_count_1",
        {},
        [{"type": "single", "value": 0x5A}],
    ))

    key_count_64 = []
    for i in range(64):
        kind = i % 4
        length = (i % 4) + 1
        if kind == 0:
            key_count_64.append({"type": "single", "value": i & 0xFF})
        elif kind == 1:
            key_count_64.append({
                "type": "mono", "len": length, "value": (i * 3) & 0xFF,
            })
        elif kind == 2:
            reso = (i % 8) + 1
            mask = (1 << reso) - 1
            values = [((i + pos * 5) & mask) for pos in range(length)]
            key_count_64.append({
                "type": "multi", "reso": reso, "values": values,
            })
        else:
            key_count_64.append({
                "type": "upstairs", "len": length,
                "from": i & 0xFF, "step": (i * 3 + 1) & 0xFF,
            })
    cases.append(("key_count_64", {}, key_count_64))

    max_stream = []
    for i in range(64):
        max_stream.append({
            "type": "multi",
            "reso": 8,
            "values": [
                i & 0xFF,
                (0xFF - i) & 0xFF,
                (i * 3) & 0xFF,
                (0x80 | (i & 0x7F)) & 0xFF,
            ],
        })
    cases.append(("max_stream", {}, max_stream))

    cases.append((
        "tail_next_section",
        {"pad_bit": 1, "tail_bits": "10101"},
        [{"type": "single", "value": 0x33}],
    ))

    return cases


def check_case(name, kwargs, specs):
    stream = G.encode_gkeys(specs, **kwargs)
    decoded = G.decode_gkeys(
        stream, max_keys=G.MAX_KEYS_RTL, max_len=G.MAX_KEY_LEN_RTL
    )
    expected = G.expand_key_specs(specs)

    if decoded["key_count"] != len(expected):
        raise AssertionError("%s: key_count mismatch" % name)
    for index, (got, exp) in enumerate(zip(decoded["keys"], expected)):
        if got["type_code"] != exp["type_code"]:
            raise AssertionError("%s key[%d]: type mismatch" % (name, index))
        if got["data"] != exp["data"]:
            raise AssertionError("%s key[%d]: data mismatch" % (name, index))
        if got["len"] != exp["len"]:
            raise AssertionError("%s key[%d]: len mismatch" % (name, index))
    if G.table_words(decoded["keys"]) != G.table_words(expected):
        raise AssertionError("%s: table words mismatch" % name)
    return stream, decoded


def self_test():
    cases = build_suite()
    unaligned = 0
    for name, kwargs, specs in cases:
        stream, decoded = check_case(name, kwargs, specs)
        if decoded["used_bits"] % 8:
            unaligned += 1
        print("%-18s bytes=%3d keys=%2d used_bits=%4d tail_bits=%d" % (
            name, len(stream), decoded["key_count"],
            decoded["used_bits"], decoded["tail_bits"]
        ))

    max_case = [c for c in cases if c[0] == "max_stream"][0]
    stream, decoded = check_case(*max_case)
    if not (len(stream) == 346 and decoded["used_bits"] == 2768
            and decoded["tail_bits"] == 0):
        raise AssertionError("max_stream geometry mismatch")

    # Проверка границ полного формата и ограничений RTL.
    stream_len5 = G.encode_gkeys([
        {"type": "mono", "len": 5, "value": 0x11}
    ])
    G.decode_gkeys(stream_len5)
    try:
        G.decode_gkeys(
            stream_len5,
            max_keys=G.MAX_KEYS_RTL, max_len=G.MAX_KEY_LEN_RTL
        )
    except G.KeyLengthError:
        pass
    else:
        raise AssertionError("len=5 должен давать KeyLengthError при max_len=4")

    stream_65 = G.encode_gkeys([
        {"type": "single", "value": i & 0xFF} for i in range(65)
    ])
    G.decode_gkeys(stream_65)
    try:
        G.decode_gkeys(stream_65, max_keys=G.MAX_KEYS_RTL)
    except G.KeyCountError:
        pass
    else:
        raise AssertionError("key_count=65 должен давать KeyCountError")

    try:
        G.decode_gkeys(b"\x00")
    except G.TruncatedStreamError:
        pass
    else:
        raise AssertionError("обрыв потока должен давать TruncatedStreamError")

    print("cases=%d unaligned=%d limits=OK" % (len(cases), unaligned))
    print("OK")


def emit_suite(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    for name, kwargs, specs in build_suite():
        stream = G.encode_gkeys(specs, **kwargs)
        path = os.path.join(out_dir, name + ".bin")
        with open(path, "wb") as f:
            f.write(stream)
        print("%s: %d bytes" % (path, len(stream)))


def main():
    parser = argparse.ArgumentParser(
        description="Генератор синтетических GKeys-потоков"
    )
    parser.add_argument(
        "--self-test", action="store_true",
        help="сгенерировать и проверить все синтетические случаи"
    )
    parser.add_argument(
        "--out-dir", metavar="DIR",
        help="записать синтетические потоки <case>.bin в каталог"
    )
    args = parser.parse_args()

    if not args.self_test and not args.out_dir:
        parser.print_help()
        return 0

    if args.self_test:
        try:
            self_test()
        except (AssertionError, ValueError) as exc:
            print("FAILED: %s" % exc, file=sys.stderr)
            return 1
    if args.out_dir:
        emit_suite(args.out_dir)
    return 0


if __name__ == "__main__":
    sys.exit(main())
