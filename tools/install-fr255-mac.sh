#!/usr/bin/env bash
# Copy an already signed FR255 watch face over MTP. Never overwrite an existing app.
set -euo pipefail
cd "$(dirname "$0")/.."
file="${1:-build/BENI.PRG}"
[[ -f "$file" ]] || { echo "Missing watch face: $file" >&2; exit 1; }
lib="$(brew --prefix libmtp)"
temp="$(mktemp -d)"
trap 'rm -f "$temp/beni_mtp" "$temp/returned.prg"; rmdir "$temp"' EXIT
clang -I"$lib/include" -L"$lib/lib" tools/beni_mtp.c -lmtp -o "$temp/beni_mtp"
"$temp/beni_mtp" --install "$file"
"$temp/beni_mtp" --readback "$temp/returned.prg"
cmp "$file" "$temp/returned.prg"
echo 'BENI.PRG 已写入 Forerunner 255，回读校验一致。'
