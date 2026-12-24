#!/usr/bin/env bash
# Тестбенч gkeys_dbuff_tb (буфер входных данных GKeys).
# См. scripts/tb_lib.sh
SRC_FILE=scripts/gkeys/gkeys_dbuff.src
TB=tests/gkeys_dbuff/gkeys_dbuff_tb.sv
RESULT_MODE=passed

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tb_lib.sh"
tb_main "$@"
