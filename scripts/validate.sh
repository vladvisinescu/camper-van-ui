#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
while IFS= read -r -d '' file; do /opt/homebrew/bin/luac -p "$file"; done < <(find common 42 tests examples tools packages addons -name '*.lua' -type f -print0)
for spec in tests/*_spec.lua; do /opt/homebrew/bin/lua -e 'unpack=table.unpack' "$spec"; done
