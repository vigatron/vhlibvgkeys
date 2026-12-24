#!/usr/bin/env bash
# Тестбенч gkeys_dbuff_qwen3_5_9b_vec_4096_tb
# (реальный поток examples/vectors/qwen3.5-9b-vec-4096/GKeys.bin).
# См. scripts/tb_lib.sh
SRC_FILE=scripts/gkeys/gkeys_dbuff.src
TB=tests/gkeys_dbuff/gkeys_dbuff_qwen3.5-9b-vec-4096_tb.sv
RESULT_MODE=passed

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tb_lib.sh"
tb_main "$@"
