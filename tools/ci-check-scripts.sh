#!/usr/bin/env bash
# Carrega todo .gd do jogo (fora de addons/) com os autoloads ativos.
# A importação do projeto só compila scripts usados por cenas, então um
# script solto quebrado passaria. Uso: bash tools/ci-check-scripts.sh "$GODOT"
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
bash "$here/ci-godot.sh" "$1" --headless --path "$here/../game" res://tests/tools/check_scripts.tscn
