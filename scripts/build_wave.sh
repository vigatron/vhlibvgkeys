#!/usr/bin/env bash
# =============================================================
# build_wave.sh — сборка всего необходимого для просмотра GTKWave:
#   * lint DUT/TB;
#   * сборка и прогон всех тестбенчей (build/*.vvp, build/*.vcd);
#   * проверка наличия сохранённых сессий visual/**/*.gtkw и их VCD;
#   * генерация только отсутствующих стандартных сессий.
# Использование:
#   ./scripts/build_wave.sh
#   ./scripts/gtkwave.sh <name>
# =============================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$ROOT"

echo "============================================================"
echo "1/3 Проверка стандартов (lint)..."
echo "============================================================"
./scripts/run_all.sh lint

echo ""
echo "============================================================"
echo "2/3 Сборка и прогон всех тестбенчей (sim)..."
echo "============================================================"
./scripts/run_all.sh sim

echo ""
echo "============================================================"
echo "3/3 Проверка сессий GTKWave и VCD..."
echo "============================================================"

# Стандартные сессии (генерируются scripts/gen_visual.sh):
#   visual/<dut>/<name>.gtkw; gkeys* (+4 real-stream каждый),
#   dport_ram_256x36, dport_ram_1024x8.
KNOWN_SESSIONS=(
    gkeys_top/gkeys_top
    gkeys_top/gkeys_top_qwen3.5-0.8b-vec-1024
    gkeys_top/gkeys_top_qwen3.5-2b-vec-2048
    gkeys_top/gkeys_top_qwen3.5-4b-vec-2560
    gkeys_top/gkeys_top_qwen3.5-9b-vec-4096
    gkeys_fsm/gkeys_fsm
    gkeys_dbuff/gkeys_dbuff
    gkeys_dbuff/gkeys_dbuff_qwen3.5-0.8b-vec-1024
    gkeys_dbuff/gkeys_dbuff_qwen3.5-2b-vec-2048
    gkeys_dbuff/gkeys_dbuff_qwen3.5-4b-vec-2560
    gkeys_dbuff/gkeys_dbuff_qwen3.5-9b-vec-4096
    gkeys_assembly/gkeys_assembly
    dport_ram_256x36/dport_ram_256x36
    dport_ram_1024x8/dport_ram_1024x8
    dport_ram_512x16/dport_ram_512x16
)

# Генерируем только отсутствующие сессии, существующие не перезаписываем.
for name in "${KNOWN_SESSIONS[@]}"; do
    if [ ! -f "$ROOT/visual/$name.gtkw" ]; then
        ./scripts/gen_visual.sh "$(basename "$name")"
    fi
done

shopt -s nullglob globstar

# Проверяем, что для каждой существующей сессии есть VCD.
missing=0
for gtkw in "$ROOT"/visual/**/*.gtkw; do
    [ -f "$gtkw" ] || continue
    rel="${gtkw#"$ROOT/visual/"}"
    gtkw_dir="$(dirname "$gtkw")"
    dump_rel="$(sed -n 's/^\[dumpfile\] "\(.*\)"/\1/p' "$gtkw" | head -n 1 || true)"
    if [ -z "$dump_rel" ]; then
        echo "ERROR: в visual/$rel не задан [dumpfile]" >&2
        missing=1
        continue
    fi
    case "$dump_rel" in
        /*) vcd="$dump_rel" ;;
        *)  vcd="$gtkw_dir/$dump_rel" ;;
    esac
    if [ ! -f "$vcd" ]; then
        echo "ERROR: нет VCD для visual/$rel: $dump_rel" >&2
        missing=1
    fi
done

if [ "$missing" -ne 0 ]; then
    echo "ERROR: не все сессии обеспечены VCD." >&2
    exit 1
fi

echo ""
echo "============================================================"
echo "Готово. Доступные сессии GTKWave:"
echo "============================================================"
for gtkw in "$ROOT"/visual/**/*.gtkw; do
    [ -f "$gtkw" ] || continue
    rel="${gtkw#"$ROOT/visual/"}"
    echo "  ./scripts/gtkwave.sh ${rel%.gtkw}"
done
echo "============================================================"
