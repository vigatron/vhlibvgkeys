#!/usr/bin/env bash
# Тестбенч gkeys_assembly_tb (сборка GKeys для записи в таблицу).
# См. scripts/tb_lib.sh
SRC_FILE=scripts/gkeys/gkeys_assembly.src
TB=tests/gkeys_assembly/gkeys_assembly_tb.sv
RESULT_MODE=passed

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tb_lib.sh"
tb_main "$@"
