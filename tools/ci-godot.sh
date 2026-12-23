#!/usr/bin/env bash
# Roda o Godot e falha se a saída tiver erro de script, mesmo com exit 0
# FAIL_PATTERN (opcional) troca o padrão; o passo do GUT usa um sem "ERROR:" porque
# push_error esperado por teste imprime isso e o GUT já reprova erros inesperados.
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
pattern="${FAIL_PATTERN:-SCRIPT ERROR|Parse Error|^[[:space:]]*ERROR:|Failed to load script|SCRIPT CHECK FAILED|CONTENT LINT FAILED}"
if grep -En "$pattern" "$log"; then
  echo "::error::Godot imprimiu erros (acima)"
  exit 1
fi
# REQUIRE_PATTERN (opcional): a saída precisa ter esta linha (ex.: o resumo do GUT;
# um quit() no meio dos testes sai com 0 sem resumo, auditoria M5A-S1).
if [ -n "${REQUIRE_PATTERN:-}" ] && ! grep -Eq "$REQUIRE_PATTERN" "$log"; then
  echo "::error::saída sem a linha esperada ($REQUIRE_PATTERN): a execução terminou antes do fim"
  exit 1
fi
