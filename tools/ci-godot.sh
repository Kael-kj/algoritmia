#!/usr/bin/env bash
# Roda o Godot e falha se a saída tiver erro de script, mesmo com exit 0
# (o Godot 4.8 sai com 0 quando um script não compila). Uso no CI:
#   bash tools/ci-godot.sh "$GODOT" <argumentos do Godot...>
set -uo pipefail
godot="$1"; shift
log="$(mktemp)"
"$godot" "$@" 2>&1 | tee "$log"
code=${PIPESTATUS[0]}
if [ "$code" -ne 0 ]; then
  echo "::error::Godot saiu com código $code"
  exit "$code"
fi
if grep -En 'SCRIPT ERROR|Parse Error|^[[:space:]]*ERROR:|Failed to load script|SCRIPT CHECK FAILED' "$log"; then
  echo "::error::Godot imprimiu erros (acima)"
  exit 1
fi
