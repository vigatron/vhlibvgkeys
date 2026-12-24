#!/usr/bin/env bash
# Тестбенч gkeys_top_tb (поток GKeys из DPORT_RAM_512x16 -> таблица 256 x 36).
# См. scripts/tb_lib.sh
SRC_FILE=scripts/gkeys/gkeys_top.src
TB=tests/gkeys_top/gkeys_top_tb.sv

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tb_lib.sh"
tb_main "$@"
