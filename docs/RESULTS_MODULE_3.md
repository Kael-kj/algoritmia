# Resultados do Módulo 3 — Interação, NPCs, diálogo e flags

Data: 2026-12-22. Versão 0.3.0. Plano: `PLAN_MODULE_3.md` (aprovado).

## Critérios (ROADMAP + plano)
| # | Critério | Resultado | Evidência |
|---|---|---|---|
| 1 | Testes verdes | ✅ | GUT 61/61: `DialogueRunner` (12), `GameState` (3), conteúdo (3), `MapData` (+3), integração do mundo (+4) |
| 2 | Fala muda após a flag | ✅ | `test_conversa_entrega_a_chave_e_a_fala_muda`; navegador: 2ª conversa mostra "Já foi ver a casa?..." |
| 3 | Porta abre por ação | ✅ | `test_conversa_...` e `test_casa_abre_depois_da_chave`; tablet (log): `diálogo gabriel_intro` → `porta house destrancada` → `porta → house:entry` |
| 4 | Nenhum texto de diálogo em `.gd` | ✅ | `test_nenhuma_fala_no_codigo` (procura os primeiros 24 caracteres de cada fala em todo `.gd`/`.tscn`, fora `addons/`) |
| extra | Botão de interagir ≥ 48 dp, contraste | ✅ | Botão "Falar" 72×34 px lógicos (≈ 288×136 px no tablet); texto claro sobre fundo escuro |
| extra | ≥ 30 FPS | Android ✅ · iPhone ✅ | Tablet: 60 FPS com a caixa de diálogo aberta. iPhone (site v0.3.0): mesma média de FPS do Módulo 2 (~59), relato do usuário |
| extra | Um toque = um avanço (M3-01) | Android ✅ · iPhone ✅ | Tablet: 10 toques para 5 falas, sem reabrir. iPhone: roteiro completo sem erros (porta trancada, conversa, toque no meio da fala, porta aberta, 2ª fala), relato do usuário |

## Observações
- Porta trancada: parede no lugar da porta + área 4 px maior que mostra "Está trancada..." (narrador).
- Flags só em memória: fechar o jogo tranca a porta de novo (save no módulo do SaveManager).
- O NPC é desenhado sempre atrás do jogador (sem ordenação por Y); aceitável com NPC parado.
- O símbolo ▶ não existe na fonte padrão (aparecia um quadrado); trocado por "»".
