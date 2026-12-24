#!/usr/bin/env bash
# Открыть сохранённую сессию visual/**/*.gtkw из любого каталога.
#
#   ./scripts/gtkwave.sh gkeys_top/gkeys_top
#   ./scripts/gtkwave.sh gkeys_fsm/gkeys_fsm
#   ./scripts/gtkwave.sh visual/dport_ram_256x36/dport_ram_256x36.gtkw
#
# Путь в [dumpfile] внутри .gtkw относительный к каталогу savefile
# (../../build/<name>_tb.vcd для visual/<dut>/), поэтому gtkwave
# находит VCD из любого каталога.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

shopt -s globstar nullglob

if [ $# -lt 1 ]; then
    echo "Использование: $(basename "$0") <name|path.gtkw> [опции gtkwave]" >&2
    echo "Доступные сессии:" >&2
    for f in "$ROOT"/visual/**/*.gtkw; do
        [ -f "$f" ] && echo "  ${f#"$ROOT/visual/"} " >&2
    done
    exit 2
fi

ARG="$1"
shift

GTKW=""
if [ -f "$ARG" ]; then
    GTKW="$(cd "$(dirname "$ARG")" && pwd)/$(basename "$ARG")"
elif [ -f "$ROOT/$ARG" ]; then
    GTKW="$ROOT/$ARG"
elif [ -f "$ROOT/visual/$ARG" ]; then
    GTKW="$ROOT/visual/$ARG"
elif [ -f "$ROOT/visual/${ARG}.gtkw" ]; then
    GTKW="$ROOT/visual/${ARG}.gtkw"
else
    # Поиск по короткому имени (или <dut>/<имя>) в visual/**.
    for f in "$ROOT"/visual/**/"${ARG%.gtkw}.gtkw"; do
        GTKW="$f"
        break
    done
fi

if [ -z "$GTKW" ] || [ ! -f "$GTKW" ]; then
    echo "ERROR: нет сессии $ARG" >&2
    exit 1
fi

NAME="$(basename "${GTKW%.gtkw}")"
GTKW_DIR="$(dirname "$GTKW")"

# Путь к VCD берём из [dumpfile] сессии (он относительный к каталогу savefile),
# с fallback на build/<name>_tb.vcd и build/<name>.vcd.
DUMP_REL="$(sed -n 's/^\[dumpfile\] "\(.*\)"/\1/p' "$GTKW" | head -n 1 || true)"
VCD=""
if [ -n "$DUMP_REL" ]; then
    case "$DUMP_REL" in
        /*) VCD="$DUMP_REL" ;;
        *)  VCD="$GTKW_DIR/$DUMP_REL" ;;
    esac
fi
if [ -z "$VCD" ] || [ ! -f "$VCD" ]; then
    if [ -f "$ROOT/build/${NAME}_tb.vcd" ]; then
        VCD="$ROOT/build/${NAME}_tb.vcd"
    elif [ -f "$ROOT/build/${NAME}.vcd" ]; then
        VCD="$ROOT/build/${NAME}.vcd"
    fi
fi
if [ -z "$VCD" ] || [ ! -f "$VCD" ]; then
    echo "ERROR: нет VCD (ожидается $ROOT/build/${NAME}_tb.vcd)" >&2
    echo "Сначала прогони: ./scripts/run_all.sh sim" >&2
    exit 1
fi
VCD="$(cd "$(dirname "$VCD")" && pwd)/$(basename "$VCD")"

cd "$ROOT"

ARGS=()
if [ -f "$SCRIPT_DIR/gtkw_fit.tcl" ]; then
    ARGS+=( -S "$SCRIPT_DIR/gtkw_fit.tcl" )
fi
exec gtkwave "${ARGS[@]}" "$VCD" "$GTKW" "$@"
