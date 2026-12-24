#!/usr/bin/env bash
# Тестбенч dport_ram_512x16_tb (Dual Port RAM 512 x 16).
# См. scripts/tb_lib.sh
SRC=(src/bram/dport_ram_512x16.v)
TB=tests/dport_ram_512x16/dport_ram_512x16_tb.sv
RESULT_MODE=passed

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tb_lib.sh"
tb_main "$@"
