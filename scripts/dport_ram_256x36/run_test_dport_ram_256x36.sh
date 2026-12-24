#!/usr/bin/env bash
# Тестбенч dport_ram_256x36_tb (Dual Port RAM 256 x 36).
# См. scripts/tb_lib.sh
SRC=(src/bram/dport_ram_256x36.v)
TB=tests/dport_ram_256x36/dport_ram_256x36_tb.sv
RESULT_MODE=passed

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tb_lib.sh"
tb_main "$@"
