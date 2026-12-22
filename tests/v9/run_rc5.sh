#!/usr/bin/env bash
# Pruebas de Arion Cam RC5 en un entorno SIN Roblox.
set -euo pipefail
cd "$(dirname "$0")/../.."
PYTHON="${PYTHON:-python3}"
LUA="${LUA_BIN:-}"
if [[ -z "$LUA" ]]; then
  for candidate in lua5.4 lua texlua; do
    if command -v "$candidate" >/dev/null 2>&1; then LUA="$candidate"; break; fi
  done
fi
if [[ -z "$LUA" ]]; then
  echo 'ERROR: instala Lua 5.4 o texlua; no hay runtime para ejecutar tests.' >&2
  exit 2
fi
printf '[ARION-QA] Python=%s | Lua=%s\n' "$PYTHON" "$LUA"
"$PYTHON" src/v9/build.py --check
"$LUA" -e "assert(loadfile('Arion_Freecam.lua'))" >/dev/null
for test in mock gmock lmock test_motion rc5_regression; do
  echo "[RUN] tests/v9/$test.lua"
  "$LUA" "tests/v9/$test.lua" Arion_Freecam.lua
  echo "[PASS] $test"
done
printf '[ARION-QA] 5 suites completadas sin errores.\n'
