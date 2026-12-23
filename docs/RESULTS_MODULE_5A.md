# Resultados do Módulo 5a — Tela de desafio + múltipla escolha + prever saída

Data: 2026-12-22. Versão 0.5.0. Plano: `PLAN_MODULE_5A.md` (aprovado).

## Critérios (ROADMAP + plano)
| # | Critério | Resultado | Evidência |
|---|---|---|---|
| 1 | Testes verdes | ✅ | GUT 98/98: validador + vetores de paridade (`tests/vectors/answers.json`, 17 vetores), `ChallengeService` (4), diálogo `start_challenge`/`done`/`not_done` (2), props do mapa (2), integração do fluxo na casa (5) |
| 2 | Alvos de toque ≥ 48 dp | ✅ Android · iPhone ⏳ | Tablet (densidade 240 = 1,5 px/dp): opções e botões com ~136–148 px de altura ≈ **90–99 dp**. iPhone (cálculo): 34 px lógicos × 1,44 = **49 pt**; falta conferir no aparelho |
| 3 | Texto legível sem zoom em 5,5" | ✅ simulado · iPhone ⏳ | Captura em 844×390 (proporção do iPhone): enunciado 12 px lógicos ≈ 17 pt. Falta o iPhone real |
| 4 | Certo/errado por ícone **e** cor | ✅ | ✗ + vermelho / ✓ + verde (`test_erro_dica_e_acerto` confere o ícone); ícone nítido também com o botão desativado |
| extra | ≥ 30 FPS com a tela aberta | ✅ Android · iPhone ⏳ | Tablet: 60 FPS com o desafio aberto |
| extra | Um toque = um efeito | ✅ Android | Tablet: um toque numa opção errada marca só ela; Dica, acerto e Continuar com um toque cada |

## Fluxo verificado no tablet (APK)
Gabriel → chave → casa → "Examinar" na Pedra do Selo → 2 falas → desafio de lógica (opções embaralhadas) → erro (✗, "Não é essa. Tente outra!", botão Dica) → dica com retrato e nome do Conselheiro Gabriel → acerto (✓, som, explicação, Continuar) → examinar de novo → desafio de Python com o código em JetBrains Mono. Log: `diálogo seal_stone` → `desafio lg.tutorial.sequencia.001` → `fechado (resolvido)` → `desafio py.tutorial.print.001`.

## Observações
- O contador de FPS passou para uma camada acima de tudo (para medir com o desafio aberto); ele encosta no enunciado. Desligar o FPS no build de produção fica para o Módulo 13.
- Os textos da interface ("Examinar", "Dica", "Não é essa...") vêm de `content/pt_BR/ui.json` (RNF-06), conferido pelo linter.
- Ferramenta nova `tests/tools/shot_challenge.tscn` (fora do export): capturas da tela de desafio em qualquer tamanho de janela.
- Progresso dos desafios só em memória (save no Módulo 7); pontos não aparecem (servidor, ADR-016).
