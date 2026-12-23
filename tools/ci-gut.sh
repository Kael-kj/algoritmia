#!/usr/bin/env bash
# Roda os testes GUT no CI. Um push_error esperado por um teste imprime "ERROR:",
# e o próprio GUT já reprova erros inesperados (exit 1); por isso aqui só se
# procuram falhas de compilação na saída. Uso: bash tools/ci-gut.sh "$GODOT"
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
FAIL_PATTERN='SCRIPT ERROR|Parse Error|Failed to load script' REQUIRE_PATTERN='^[[:space:]]*Passing Tests[[:space:]]+[0-9]+' \
  bash "$here/ci-godot.sh" "$1" --headless --path "$here/../game" -s res://addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json
