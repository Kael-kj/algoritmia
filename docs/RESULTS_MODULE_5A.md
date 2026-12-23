# Resultados do Módulo 5a — Tela de desafio + múltipla escolha + prever saída

Data: 2026-12-22. Versão 0.5.0. Plano: `PLAN_MODULE_5A.md` (aprovado).

## Critérios (ROADMAP + plano)
| # | Critério | Resultado | Evidência |
|---|---|---|---|
| 1 | Testes verdes | ✅ | GUT 98/98: validador + vetores de paridade (`tests/vectors/answers.json`, 17 vetores), `ChallengeService` (4), diálogo `start_challenge`/`done`/`not_done` (2), props do mapa (2), integração do fluxo na casa (5) |
| 2 | Alvos de toque ≥ 48 dp | ✅ | Tablet (densidade 240 = 1,5 px/dp): botões de 41 px lógicos × 4,44 ≈ 182 px ≈ **121 dp**. iPhone (cálculo): 41 × 1,44 ≈ **59 pt** sem barras, ≈ 48,6 pt com as barras do Safari; **iPhone (site v0.5.0): toque OK**, relato do usuário em 2026-12-23 |
| 3 | Texto legível sem zoom em 5,5" | ✅ | Captura em 844×390: enunciado 12 px lógicos ≈ 17 pt. **iPhone: leitura sem zoom OK** (relato do usuário) |
| 4 | Certo/errado por ícone **e** cor | ✅ | ✗ + vermelho / ✓ + verde (`test_erro_dica_e_acerto` confere o ícone); ícone nítido também com o botão desativado |
| extra | ≥ 30 FPS com a tela aberta | ✅ | Tablet: 60 FPS; **iPhone: 60 FPS** com o desafio aberto (`?fps=1`) |
| extra | Um toque = um efeito | ✅ Android | Tablet: um toque numa opção errada marca só ela; Dica, acerto e Continuar com um toque cada; Voltar do Android fecha o desafio sem fechar o app |

## Fluxo verificado no tablet (APK)
Gabriel → chave → casa → "Examinar" na Pedra do Selo → 2 falas → desafio de lógica (opções embaralhadas) → erro (✗, "Não é essa. Tente outra!", botão Dica) → dica com retrato e nome do Conselheiro Gabriel → acerto (✓, som, explicação, Continuar) → examinar de novo → desafio de Python com o código em JetBrains Mono. Log: `diálogo seal_stone` → `desafio lg.tutorial.sequencia.001` → `fechado (resolvido)` → `desafio py.tutorial.print.001`.

## Auditoria
Ver `AUDIT_MODULE_5A.md`: 1 ALTO, 2 MÉDIOS e BAIXOS corrigidos (rolagem com botões sempre visíveis, barra que cresce com a mensagem, Esc/Voltar, linter barra start_challenge sem tela, OFL no pacote, botões de 41 px); re-auditoria com 2 MÉDIOS e BAIXOS corrigidos. GUT 105/105.

## Observações
- O contador de FPS fica numa camada acima de tudo; aparece só no build de debug ou no site com `?fps=1` (teste no iPhone: `https://kael-kj.github.io/algoritmia/?fps=1`).
- Os textos da interface ("Examinar", "Dica", "Não é essa...") vêm de `content/pt_BR/ui.json` (RNF-06), conferido pelo linter.
- Ferramenta nova `tests/tools/shot_challenge.tscn` (fora do export): capturas da tela de desafio em qualquer tamanho de janela.
- Progresso dos desafios só em memória (save no Módulo 7); pontos não aparecem (servidor, ADR-016).

## Teste no iPhone (site v0.5.0, 2026-12-23)
Relato do usuário: tudo funcionando, 60 FPS. Roteiro: Gabriel → casa → Pedra do Selo → leitura sem zoom, toque nos botões com as barras do Safari, arrastar sem marcar, erro → Dica inteira → acerto → Continuar.

## Publicação
Commits `c945610`, `55a6ecd`, `f9a663a`, `add9e94`; CI 51227744686 verde (GUT 107/107); deploy 51227899858 verde; site v0.5.0 (Last-Modified 23/12/2026 02:26:36 GMT). Tag `m-5a`.
