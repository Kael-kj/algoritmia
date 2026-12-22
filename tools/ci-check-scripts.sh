#!/usr/bin/env bash
# Checa a sintaxe de todo .gd do jogo (fora de addons/). A importação do projeto
# só compila scripts usados por cenas, então um script solto quebrado passaria.
# Uso: bash tools/ci-check-scripts.sh "$GODOT"
set -euo pipefail
godot="$1"
here="$(cd "$(dirname "$0")" && pwd)"
cd "$here/../game"
fail=0
while IFS= read -r f; do
  res="res://${f#./}"
  if ! bash "$here/ci-godot.sh" "$godot" --headless --path . --check-only -s "$res" > /dev/null; then
    echo "::error file=game/${f#./}::erro de sintaxe"
    fail=1
  else
    echo "ok  $res"
  fi
done < <(find . -name '*.gd' -not -path './addons/*' -not -path './.godot/*' -not -path './build/*' | sort)
exit "$fail"
