#!/usr/bin/env bash
# Тестбенч dport_ram_1024x8_tb (Dual Port RAM 1024 x 8).
# См. scripts/tb_lib.sh
SRC=(src/bram/dport_ram_1024x8.v)
TB=tests/dport_ram_1024x8/dport_ram_1024x8_tb.sv
RESULT_MODE=passed

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tb_lib.sh"
tb_main "$@"
