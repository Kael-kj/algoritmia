#!/usr/bin/env bash
# Verificador de conteúdo (Módulo 4): regiões, diálogos, mapas e frases em .gd.
# Falha com "CONTENT LINT FAILED" e exit 1. Uso: bash tools/ci-lint-content.sh "$GODOT"
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
bash "$here/ci-godot.sh" "$1" --headless --path "$here/../game" res://tests/tools/lint_content.tscn
