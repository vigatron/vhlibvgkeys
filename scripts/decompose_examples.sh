#!/usr/bin/env bash
# Генерация Markdown-декомпозиции для всех examples/**/GKeys.bin.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

if ! command -v python3 >/dev/null 2>&1; then
    echo "ERROR: не найден python3" >&2
    exit 1
fi

if [ ! -d "$ROOT/examples" ]; then
    echo "ERROR: нет каталога examples" >&2
    exit 1
fi

cd "$ROOT"
mapfile -t BINS < <(find examples -type f -name 'GKeys.bin' | sort)

if [ ${#BINS[@]} -eq 0 ]; then
    echo "ERROR: в examples не найдены GKeys.bin" >&2
    exit 1
fi

for bin in "${BINS[@]}"; do
    echo "Декомпозиция: $bin"
    python3 "$SCRIPT_DIR/decompose_example.py" "$bin"
done

echo "Готово: ${#BINS[@]} файл(ов) GKeys.bin"
