#!/usr/bin/env bash
# Тестбенч gkeys_top_qwen3_5_2b_vec_2048_tb (реальный поток examples/vectors/qwen3.5-2b-vec-2048/GKeys.bin).
# См. scripts/tb_lib.sh
SRC_FILE=scripts/gkeys/gkeys_top.src
TB=tests/gkeys_top/gkeys_top_qwen3.5-2b-vec-2048_tb.sv
RESULT_MODE=passed

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tb_lib.sh"
tb_main "$@"
