# vhlibvgkeys

[![DUT: Verilog-2005 (IEEE 1364-2005)](https://img.shields.io/badge/DUT_Verilog--2005_(IEEE_1364--2005)-1364FF)](https://standards.ieee.org/ieee/1364/3606/)
[![TB: SystemVerilog-2012 (IEEE 1800-2012)](https://img.shields.io/badge/TB_SystemVerilog--2012_(IEEE_1800--2012)-CC3300)](https://standards.ieee.org/ieee/1800/5713/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Rev: 0.1.0](https://img.shields.io/badge/Rev-0.1.0-informational)](#)
[![Date: 2026-12-24](https://img.shields.io/badge/date-2026--12--24-informational)](#)

Verilog-2005 decoder for the GKeys v1 bitstream. It reconstructs global keys
into a `256 × 36` table.

Author: Viktor Glebov / vigatron / V01G04A81, 2026  
Rev: 0.1.0

## Description

`vhlibvgkeys` is a Verilog-2005 library that decodes the global
GKeys v1 bitstream used by the PUSHK compressor and reconstructs the key table
in a `256 × 36` dual-port RAM. It is intended as part of a PUSHK-based hardware
decompressor for BF16 weight streams. The implementation is a single
`gkeys_top` DUT containing input stream RAM, an FSM parser and a key table
with a simple write/read interface; synthesis stats cover 10 FPGAs.

## Architecture

`gkeys_top` contains:
`DPORT_RAM_512x16 -> gkeys_dbuff -> gkeys_fsm -> gkeys_assembly -> DPORT_RAM_256x36`

- `DPORT_RAM_512x16` — input stream RAM (port A write, external interface);
- `gkeys_dbuff` — key count header and 8-bit bitstream window;
- `gkeys_fsm` — parses key types/fields, checks v1 limits, reports errors;
- `gkeys_assembly` — accumulates key bytes, masks unused bytes, generates table address;
- `DPORT_RAM_256x36` — global key table (port A write, port B external read);
- status outputs: `busy`, `done`, `error`, `err_code`.

## Supported v1 subset

- key types: `single`, `mono`, `multi`, `upstairs`;
- `key_count` 1..64, `len` 1..4, `reso` 1..8;
- errors: `ERR_KEY_COUNT` (`err_code=1`), `ERR_KEY_LEN` (`err_code=2`);
- bitstream format: [docs/format/gkeys_stream_format_v1.md](docs/format/gkeys_stream_format_v1.md).

## Repository layout

- `src/` — Verilog-2005 DUT sources (`gkeys/`, `bram/`);
- `tests/` — SystemVerilog-2012 testbenches;
- `scripts/` — build, lint, simulation, synthesis statistics, reference tools;
- `docs/` — format, key table, FSM and synthesis statistics;
- `examples/vectors/` — reference `GKeys.bin` streams and decompositions;
- `visual/` — saved GTKWave sessions.

## Requirements

- Icarus Verilog (`iverilog`, `vvp`);
- Python 3 (reference tools and Yosys statistics);
- optional: `yosys` (synthesis statistics), `gtkwave` (`wave` mode).

## Quick start

```bash
./scripts/run_all.sh lint   # DUT as Verilog-2005, TBs as SystemVerilog-2012
./scripts/run_all.sh sim    # build and run all testbenches
./scripts/run_all.sh wave   # simulate and open GTKWave
./scripts/run_all.sh clean  # remove build/log artifacts
```

Individual testbenches live in `scripts/gkeys/` and `scripts/dport_ram_*/`
(e.g. `./scripts/gkeys/run_test_gkeys_top.sh sim`); a failing testbench
terminates with `$fatal`.

## Examples data

`examples/vectors/` contains four real PUSHK GKeys v1 streams derived from
Qwen3.5 BF16 weight slices: `qwen3.5-0.8b-vec-1024`,
`qwen3.5-2b-vec-2048`, `qwen3.5-4b-vec-2560`, `qwen3.5-9b-vec-4096`.
Each directory contains `GKeys.bin`, the PUSHK log
`<vector>.bf16_log_gkeys.txt`, and `GKeys_decompose.md`.

The derived data files remain under the upstream Qwen3.5 license (Apache-2.0);
the project source code is licensed under MIT.

## Documentation

> Internal docs in `docs/*.md` are written in Russian.

- [docs/format/gkeys_stream_format_v1.md](docs/format/gkeys_stream_format_v1.md) — GKeys v1 bitstream format
- [docs/GKeys/GKeys.md](docs/GKeys/GKeys.md) — global key table model and hardware implementation
- [docs/fsm/fsm.md](docs/fsm/fsm.md) — `gkeys_fsm` states
- [docs/stat/final_stat.md](docs/stat/final_stat.md) — multi-chip synthesis statistics (10 FPGAs)
- `docs/stat/<chip>/` — per-chip synthesis reports for `gkeys_assembly`, `gkeys_dbuff`, `gkeys_fsm`, `gkeys_top`
- [docs/format/gkeys_stream_format_v2.md](docs/format/gkeys_stream_format_v2.md) — v2 fast-lookup draft (planned, not implemented)

## Reference tools

```bash
python3 scripts/tools/gkeys_ref.py --check-vectors
python3 scripts/tools/gen_gkeys.py --self-test
```

## License

The project source code is licensed under MIT — see [LICENSE](LICENSE).
Reference data in `examples/vectors/` is derived from Qwen3.5 BF16 weight
slices and remains under the upstream Qwen3.5 license (Apache-2.0); those
derived files are not covered by the project MIT license. Any use or
redistribution of `examples/vectors/` must comply with the terms of the
Apache License 2.0.
