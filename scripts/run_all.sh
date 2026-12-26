#!/usr/bin/env bash
# =============================================================
# run_all.sh - Запуск всех тестбенчей проекта vhlibvgkeys
# =============================================================
# Использование:
#   ./scripts/run_all.sh [sim|wave|lint|clean|help]
#   sim   (по умолчанию) - собрать и прогнать все тестбенчи
#   wave  - прогнать и открыть gtkwave для каждого
#   lint  - проверить DUT как Verilog-2005 и тестбенчи как SystemVerilog
#   clean - удалить все артефакты сборки и логов
#   help  - показать эту справку
# =============================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Список скриптов тестбенчей (без tb_lib.sh) - через GLOB, включая подпапки
# компонентов (например, scripts/gkeys/).
shopt -s nullglob globstar
TEST_SCRIPTS=( "$SCRIPT_DIR"/**/run_test_*.sh )

CMD="${1:-sim}"

case "$CMD" in
    sim|all)
        echo "============================================================"
        echo "Запуск всех тестбенчей (sim)..."
        echo "============================================================"
        ;;
    wave)
        echo "============================================================"
        echo "Запуск всех тестбенчей с визуализацией (wave)..."
        echo "============================================================"
        ;;
    lint)
        echo "============================================================"
        echo "Проверка стандартов (lint)..."
        echo "============================================================"
        exec "$SCRIPT_DIR/lint.sh"
        ;;
    clean)
        echo "============================================================"
        echo "Очистка всех артефактов..."
        echo "============================================================"
        for script in "${TEST_SCRIPTS[@]}"; do
            "$script" clean || true
        done
        # Заметаем осиротевшие артефакты от прежних имён тестов.
        # build/ и logs/ в .gitignore; visual/ (gtkw) не трогаем.
        rm -f "$ROOT"/build/* "$ROOT"/logs/*
        echo "============================================================"
        exit 0
        ;;
    -h|--help|help)
        cat <<EOF
Использование: $0 [команда]

Команды:
  sim   (по умолчанию, он же all) - собрать и прогнать все тестбенчи
  wave  - прогнать тестбенчи и открыть gtkwave для каждого
  lint  - проверить DUT как Verilog-2005, тестбенчи как SystemVerilog-2012
  clean - удалить все артефакты сборки и логов
  help  - показать эту справку

Список тестбенчей:
EOF
        for s in "${TEST_SCRIPTS[@]}"; do
            echo "  $(basename "$s")"
        done
        exit 0
        ;;
    *)
        echo "ERROR: неизвестная команда: $CMD" >&2
        echo "Использование: $0 [sim|wave|lint|clean|help]" >&2
        exit 2
        ;;
esac

if [ ${#TEST_SCRIPTS[@]} -eq 0 ]; then
    echo "ERROR: не найдено ни одного scripts/**/run_test_*.sh" >&2
    exit 1
fi

# Каждый tests/**/*.sv должен иметь свой run_test_*.sh (TB=...),
# иначе новый тестбенч молча не попадёт в прогон.
check_tb_coverage() {
    local -a tb_files=()
    mapfile -t tb_files < <(find "$ROOT/tests" -type f -name '*.sv' | sort)

    if [ ${#tb_files[@]} -eq 0 ]; then
        echo "ERROR: не найдено тестбенчей tests/**/*.sv" >&2
        exit 1
    fi

    local -A covered=()
    local script line tb
    for script in "${TEST_SCRIPTS[@]}"; do
        tb=""
        while IFS= read -r line; do
            if [[ "$line" =~ ^[[:space:]]*TB=([^[:space:]#]+) ]]; then
                tb="${BASH_REMATCH[1]}"
            fi
        done < "$script"
        if [ -z "$tb" ]; then
            echo "ERROR: в $script не задан TB=" >&2
            exit 1
        fi
        covered["$tb"]=1
    done

    local missing=0 f rel
    for f in "${tb_files[@]}"; do
        rel="${f#"$ROOT"/}"
        if [ -z "${covered[$rel]:-}" ]; then
            echo "ERROR: тестбенч не запускается ни одним run_test_*.sh: $rel" >&2
            missing=1
        fi
    done

    if [ "$missing" -ne 0 ]; then
        echo "ERROR: добавьте run_test_*.sh с TB=<путь к .sv>" >&2
        exit 1
    fi

    echo "Покрытие тестбенчей: ${#tb_files[@]} .sv, все покрыты run_test_*.sh"
}

check_tb_coverage

# Запуск каждого тестбенча
TOTAL=${#TEST_SCRIPTS[@]}
PASSED=0
FAILED=0
FAILED_LIST=()

for script in "${TEST_SCRIPTS[@]}"; do
    script_name="$(basename "$script")"

    if [ ! -f "$script" ]; then
        echo "ERROR: $script_name не найден" >&2
        FAILED=$((FAILED + 1))
        FAILED_LIST+=("$script_name")
        continue
    fi

    echo ""
    echo ">>> Запуск: $script_name $CMD"
    echo "------------------------------------------------------------"

    if "$script" "$CMD"; then
        echo "------------------------------------------------------------"
        echo "<<< $script_name: PASSED"
        PASSED=$((PASSED + 1))
    else
        echo "------------------------------------------------------------"
        echo "<<< $script_name: FAILED"
        FAILED=$((FAILED + 1))
        FAILED_LIST+=("$script_name")
    fi
done

echo ""
echo "============================================================"
echo "ИТОГО: PASSED=$PASSED, FAILED=$FAILED, TOTAL=$TOTAL"
if [ "$FAILED" -ne 0 ] || [ "$PASSED" -ne "$TOTAL" ]; then
    if [ ${#FAILED_LIST[@]} -gt 0 ]; then
        echo "Проваленные:"
        for f in "${FAILED_LIST[@]}"; do
            echo "  $f"
        done
    fi
    echo "============================================================"
    exit 1
fi
echo "ALL PASSED: $PASSED/$TOTAL тестбенчей"
echo "============================================================"
exit 0
