# Resultados do Módulo 5b — Lacunas, ordenar linhas, achar o bug

Data: 2026-12-23. Versão 0.5.1. Plano: `PLAN_MODULE_5B.md` (aprovado, com as 3 decisões propostas).

## Critérios (ROADMAP + plano)
| # | Critério | Resultado | Evidência |
|---|---|---|---|
| 1 | Testes verdes, com `alternatives` e `fix` opcional | ✅ | GUT 123/123. Validadores (`test_answer_validators.gd`: certo, cada erro, `alternatives`, find_bug com e sem `fixes`, malformados, conteúdo real); 51 vetores de paridade; widgets e fluxo (`test_challenge_types.gd`, 10 testes); sequência da pedra com 5 desafios |
| 2 | Arrastar com o dedo no Android e no iPhone, sem rolar/zoom da página | ✅ Android · iPhone ⏳ | Tablet: ficha arrastada até a lacuna; linha arrastada pela alça até o topo. Site: `touch-action: none` no canvas (já existia). Falta o iPhone |
| 3 | Alternativa por toque (origem → destino) | ✅ | Lacunas: toca a lacuna e a ficha. Ordenar: toca a linha e o destino (tocar de novo desfaz). Testado no tablet e no GUT |
| 4 | Extra: ≥ 48 dp/pt, ícone + cor, ≥ 30 FPS, versão 0.5.1 | ✅ Android · iPhone ⏳ | Lacunas, fichas, linhas e consertos com 41 px lógicos (≈ 121 dp no tablet). ✓/✗ com cor nas lacunas, linhas e consertos. Tablet: 59–60 FPS em todas as telas |

## Fluxo verificado no tablet (APK)
Pedra do Selo, 5 desafios em sequência:
1. escolha;
2. prever a saída;
3. **lacunas:** ficha "3" arrastada com o dedo até a 1ª lacuna, "-" tocado para a 2ª, Verificar → ✓;
4. **ordenar:** "pegar(chave)" arrastada pela alça até o topo, "abrir(porta)" movida com tocar → tocar, Verificar → ✓;
5. **achar o bug:** linha errada → ✗; linha certa → ✓, a tela rola até "Achou! Agora, qual é o conserto?" e as 3 opções; conserto certo → ✓ e explicação.

Depois, a pedra diz que está em silêncio. Log: cada desafio `fechado (resolvido)`, nenhum erro.

## Verificações de teste (lição do M5A-R2)
Mutações conferidas: tirar a rolagem até o conserto → `test_achar_o_bug_rola_ate_o_conserto` reprova; corpo sem rolagem → `test_tipos_novos_no_limite_cabem_na_tela` reprova.

## Auditoria
Ver `AUDIT_MODULE_5B.md`: 2 MÉDIOS e BAIXOS corrigidos (rolagem com dedo lento, testes de gesto, rolar sobre botões em qualquer tipo, regras novas do verificador, instrução das lacunas visível). GUT 131/131.

## Observações
- A tela de desafio ficou genérica: `ChallengeWidget` (base), `ChallengeService.widget_of` escolhe o widget, Verificar e o espaço fixo do banco de fichas ficam na tela, `ChallengeService.check_step` confere a 1ª etapa do achar o bug.
- `AnswerValidator` escolhe o validador pelo tipo (o servidor do 8b terá a mesma tabela).
- Ícone da alça gerado por `tools/art/make-icons.ps1` (✓/✗ saíram idênticos: o script é reproduzível).
- O linter agora aceita `start_challenge` para lacunas, ordenar e achar o bug; comandos (Módulo 6) continuam sem tela.
- `tests/tools/shot_challenge.tscn` captura os 5 desafios e os 3 tipos novos com conteúdo no limite.
