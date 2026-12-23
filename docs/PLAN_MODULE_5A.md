# Plano do Módulo 5a — Tela de desafio + múltipla escolha + prever saída

Autor: AGENTE 1 (Arquiteto). Data: 2026-12-22. Status: **aprovado pelo usuário em 2026-12-22** (com o download da JetBrains Mono); implementado (ver `RESULTS_MODULE_5A.md`).
Base: ROADMAP §Módulo 5a, RF-20, RF-21, RF-26 (só a fonte; o realce é o 5c), RF-27, RF-28, RNF-05, RNF-12, RNF-13, ADR-015, ADR-016, pendência M4-B7.

## 1. O que o jogador vai ver
1. Dentro da **Casa do Aprendiz** há uma **Pedra do Selo**. Perto dela surge o botão **"Examinar"**.
2. O narrador descreve a pedra ("Letras antigas brilham na pedra...") e a **tela de desafio** abre por cima do mundo.
3. A tela mostra o **enunciado**, o **código** em fonte monoespaçada (quando houver) e **2 a 4 opções** em botões grandes. A ordem das opções é **embaralhada** a cada vez.
4. **Errou:** a opção fica marcada com **✗ e vermelho** e é desativada. O jogador tenta de novo, **sem penalidade**. Aparece o botão **"Dica"** com o retrato do **Conselheiro Gabriel**. Cada toque mostra a próxima dica (até 3), na voz dele.
5. **Acertou:** a opção fica com **✓ e verde**, toca o som de confirmação e aparece a **explicação** e o botão **"Continuar"**.
6. Ao continuar, volta ao mundo. Na próxima vez que examinar a pedra, vem o **próximo desafio**. Depois de todos, a pedra diz que está em silêncio.
7. Um botão **"Sair"** fecha o desafio sem terminar (sem penalidade).

Neste módulo, a pedra usa só os 2 desafios de múltipla escolha e prever a saída do tutorial. Os outros 3 (lacunas, ordenar linhas, achar o bug) entram no Módulo 5b, com os widgets deles.

## 2. Arquitetura
| Peça | Arquivo | Papel |
|---|---|---|
| `ChoiceValidator` | `scripts/logic/validators/choice_validator.gd` | Lógica pura: `is_correct(challenge, answer) -> bool`. Resposta malformada (nula, tipo errado, id inexistente) devolve `false`, sem erro. Serve para `multiple_choice` e `predict_output`. |
| `ChallengeService` (autoload) | `scripts/autoload/challenge_service.gd` | `can_open(id)`, `validate(id, answer)`, `complete(id, answer)`; sinal **`challenge_completed(id, answer)`** (o outbox do Módulo 7 vai ouvir este sinal). Escolhe o validador pelo tipo. |
| `GameState` | `scripts/autoload/game_state.gd` | `mark_done(id)` / `is_done(id)` (flag interna `done.<id>`, como `door_open.<id>`). Em memória; o save é o Módulo 7. |
| `ChallengeScreen` | `scenes/challenges/challenge_screen/` | Tela: enunciado, código, área do widget, feedback, explicação, Dica, Continuar, Sair. Não sabe validar: pergunta ao `ChallengeService`. |
| `ChoiceWidget` | `scenes/challenges/widgets/choice/` | Os botões de opção, com os estados normal / errado (✗ vermelho) / certo (✓ verde). |
| Diálogo | `dialogue_runner.gd` | **Libera a ação `start_challenge`** (M4-B7) e ganha as condições **`done` / `not_done`** (desafio concluído ou não). O linter confere que os ids existem. |
| Objetos de mapa | `map_data.gd`, `world.gd` | Novo campo **`props`**: objeto sólido com tile e diálogo (`{"id", "tile", "cell", "dialogue"}`); o HUD mostra "Examinar". A Pedra do Selo é o primeiro. |
| Conteúdo | `content/pt_BR/dialogues/house.json` (novo), `house.json` do mapa | Falas da pedra, em sequência por `not_done`, cada uma terminando em `start_challenge`. A fala do Gabriel depois da chave passa a citar a pedra. |

Fluxo: **Examinar** → diálogo (variante do 1º desafio ainda não feito) → no fim, `start_challenge` → `World` abre a `ChallengeScreen` → acerto → `ChallengeService.complete` → `GameState.mark_done` + sinal → **Continuar** → controles de volta.

### Layout (480×270 lógicos; o tablet tem 480×300)
- Faixa de cima: enunciado (até 3 linhas) e **Sair**.
- Com código: coluna da esquerda com o código (rolável se passar da altura) e coluna da direita com as opções, uma embaixo da outra.
- Sem código: opções em largura total.
- Faixa de baixo: feedback ("Não é essa. Tente outra!" / "Isso!"), **Dica** e, depois do acerto, explicação e **Continuar**.
- Tamanhos: enunciado e opções com 12 px, código com 11 px monoespaçado, botões com no mínimo **34 px lógicos de altura** (≈ 136 px no tablet), medidos em dp no aparelho para o critério de 48 dp.

## 3. Assets (decisão sua)
1. **Fonte monoespaçada para o código:** a fonte padrão do Godot não é monoespaçada e o Web não tem fontes do sistema. Proposta: **JetBrains Mono Regular** (licença **SIL OFL 1.1**, gratuita, com acentos do português), baixada do repositório oficial `JetBrains/JetBrainsMono` no GitHub; só o arquivo Regular (~270 KB). Registro em `assets/LICENSES.md` com SHA-256.
2. **Ícones ✓ e ✗:** a fonte padrão não tem esses símbolos (como aconteceu com o ▶). Proposta: gerar dois ícones de 8×8 px por script (`tools/art/make-icons.ps1`), como o sprite do Gabriel. Sem download.
3. **Som:** acerto usa o `confirmation_001.ogg` que já temos (Kenney, CC0). Erro fica **sem som** (só visual), para não soar como punição. Pode virar outro som do mesmo pacote no futuro.

## 4. Testes
- **Validador** (TESTING §2): resposta certa; cada opção errada; malformadas (`null`, número, lista, `{}`, `{"option": "z"}`, `{"option": ["a"]}`) → `false` sem erro.
- **Vetores de paridade:** cria `tests/vectors/answers.json` (desafio + resposta → esperado), usado agora pelo GUT e, no Módulo 8b, pelo pgTAP.
- **ChallengeService:** `validate` e `complete` (sinal emitido uma vez, `is_done` ligado); id inexistente ou tipo ainda sem widget → recusa com erro claro.
- **Diálogo:** `start_challenge` aceito; condições `done` / `not_done`; linter: caso positivo e a fixture `missing_challenge` só com o seu código (fecha o M4-B7).
- **Integração:** no mundo, examinar a pedra → abre o 1º desafio → erro (✗, Dica aparece, dica 1) → acerto (✓, explicação) → Continuar → controles de volta; examinar de novo → 2º desafio; depois dos dois → fala de "silêncio".
- **Aparelhos:** tablet (APK) e iPhone (site): tamanho dos botões em dp, leitura sem zoom, toque único (sem duplo avanço, como no M3-01), FPS com a tela aberta.

## 5. Critérios de aceite (ROADMAP)
1. Testes verdes.
2. Alvos de toque ≥ 48 dp, medidos no aparelho.
3. Texto legível sem zoom numa tela de 5,5" (iPhone do usuário).
4. Certo/errado indicado por **ícone e cor**.
5. Extra: ≥ 30 FPS com a tela de desafio aberta; versão 0.5.0.

## 6. Fora do escopo
- Lacunas, ordenar linhas e achar o bug (5b); realce de sintaxe (5c); save do progresso (7); pontos e ranking (8b/11). A tela não mostra pontos ainda, porque eles são calculados no servidor (ADR-016).

## 7. Riscos
- **Texto apertado em 480×270:** enunciado de 240 caracteres + código de 12 linhas pode não caber. Mitigação: código rolável; se o teste no aparelho mostrar aperto, ajusto os limites do linter (eles estavam marcados para revisão neste módulo).
- **Toque duplo** (M3-01): a tela usa o mesmo cuidado do diálogo (um avanço por toque).
