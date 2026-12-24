#!/usr/bin/env bash
# Тестбенч gkeys_fsm_tb (автономная проверка FSM разбора GKeys).
# См. scripts/tb_lib.sh
SRC_FILE=scripts/gkeys/gkeys_fsm.src
TB=tests/gkeys_fsm/gkeys_fsm_tb.sv

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tb_lib.sh"
tb_main "$@"
