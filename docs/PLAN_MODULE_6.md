# Plano do Módulo 6 — Movimento em grade + D-pad

> Agente 1 (Arquiteto), 2026-12-23. Roadmap Revisão 3. **Aguarda aprovação do usuário.**

## 1. Objetivo
Dar ao jogo a sensação de um RPG de Game Boy:
- o herói anda **tile a tile, só nas 4 direções**;
- um toque rápido o faz virar sem sair do lugar;
- o botão **A** age sobre o que está **na frente** dele.

O joystick livre sai e entra um **D-pad** com botões **A** e **B**.

## 2. Comportamento

### 2.1 Andar
- **Grade:** tiles de 16 px. O herói sempre termina o passo no centro de um tile e nunca anda na diagonal.
- **Passo:** 0,25 s andando (64 px/s) e 0,125 s correndo, com **B** segurado.
- **Virar sem andar:** apertar uma direção diferente de onde o herói olha faz ele **virar**. Ele só começa a andar se a direção continuar apertada por mais de **90 ms**. Na direção em que já olha, anda na hora.
- **Segurar:** o herói anda sem parar, emendando um passo no outro, sem pausa entre tiles.
- **Duas direções apertadas:** vale **a última** que foi apertada. Ao soltá-la, volta a valer a anterior.
- **Soltar no meio do passo:** o passo termina; ninguém para entre dois tiles.
- **Bloqueado** (parede, objeto, NPC, porta trancada, borda do mapa): o herói vira para o lado e faz a animação de "esbarrar" sem sair do tile.
- **Câmera:** segue o herói com a posição arredondada para pixels inteiros, para a imagem não tremer, e respeita os limites do mapa como hoje.

### 2.2 Interagir (A)
- **A** age sobre o **tile da frente**:
  - NPC: conversa, e o NPC vira para o herói;
  - objeto (a Pedra do Selo): examina;
  - porta trancada: fala da tranca.
- Com nada na frente, o A não faz nada.
- A área de "perto" (Area2D) sai. Também sai o botão que mudava de texto entre "Falar" e "Examinar": o **A fica sempre visível**, como num Game Boy.
- **Portas:** o herói entra ao **pisar** no tile da porta, ao terminar o passo, em vez de por colisão de área.

### 2.3 Controles
- **D-pad na tela:** uma cruz de 4 botões no canto esquerdo, com cada braço de pelo menos 48 pt.
  - Dá para **deslizar o dedo** de uma seta para outra sem levantar.
  - Funciona ao mesmo tempo que A e B com o outro polegar (multitoque).
- **A e B na tela:** no canto direito, com pelo menos 48 pt.
  - No mundo, segurar **B** faz correr.
  - Nos diálogos e desafios, o **B** fecha, igual ao Voltar do Android e ao Esc.
- **Teclado:** setas ou WASD para andar; **A** = Z, Enter, Espaço ou E; **B** = X, Esc ou Backspace; segurar X faz correr.
- **Onde aparecem:** o D-pad e os botões só aparecem em tela de toque, como o joystick hoje.
- Durante diálogo, desafio ou transição de mapa, o herói não anda, como hoje.

## 3. Como fica no código

| Arquivo | Mudança |
|---|---|
| `scripts/logic/grid_mover.gd` (novo) | Lógica pura, sem nós e testável: fila de direções (vale a última), estados parado → virando → andando, tempo do passo, correr, pergunta "esse tile é livre?" passada como função |
| `scripts/logic/dpad_math.gd` (novo) | Toque → direção (que braço da cruz), com zona morta no centro |
| `scenes/ui/hud/touch_dpad.gd` (novo) | D-pad que acompanha o dedo pelo índice do toque (multitoque), no lugar de `TouchJoystick` |
| `scenes/ui/hud/hud.tscn/.gd` | D-pad + botões A e B; o A fica sempre visível |
| `scripts/autoload/game_input.gd` | Ações `move_*`, `a`, `b`; direções apertadas em ordem (teclado + D-pad); `interact` vira `a` |
| `scenes/actors/player/player.gd` | Usa o `GridMover`; deixa de ser corpo físico que desliza; anima por estado (andar, correr, esbarrar, parado) |
| `scripts/logic/map_data.gd` | `is_walkable(cell)`: chão sólido, objetos, NPCs, portas trancadas e borda |
| `scenes/world/world.gd` | Interação pelo tile da frente; portas por chegada no tile; sai o `_nearby` |
| `scenes/actors/npc/npc.gd`, props | Saem as áreas de "perto" |
| `scripts/logic/joystick_math.gd`, `touch_joystick` | **Removidos**, com seus testes |
| `project.godot` | Versão 0.6.0 |

Os mapas (`village.json`, `house.json`) e o conteúdo não mudam.

## 4. Testes

**Unitários `test_grid_mover`:**
- toque curto vira sem andar; segurar anda;
- na direção em que já olha, anda na hora;
- vale a última direção, e soltar volta à anterior;
- soltar no meio termina o passo;
- bloqueado não sai do tile;
- correr leva metade do tempo;
- emendar passos não tem pausa;
- **fuzz:** 2.000 quadros de entradas aleatórias. Sempre que o herói está parado, ele está no centro de um tile, e nunca há movimento diagonal.

**Unitários `test_dpad_math`:**
- cada braço dá sua direção e o centro dá nenhuma;
- deslizar de um braço para outro troca a direção;
- dois toques (D-pad + A) não se misturam.

**Integração `test_world`:**
- percorrer o perímetro sem atravessar parede;
- NPC bloqueia o tile;
- A de frente para o Gabriel abre a conversa, e A de costas não faz nada;
- A na porta trancada mostra a fala da tranca;
- entrar e sair pela porta preserva o ponto de entrada;
- A de frente para a Pedra do Selo abre o desafio.

**Mutações** (cada teste novo tem que reprovar):
- tirar a espera de virar;
- trocar "a última direção" por "a primeira";
- deixar parar fora do centro do tile.

**Aparelhos (tablet e iPhone):**
- nunca anda na diagonal;
- toque rápido vira;
- deslizar o dedo no D-pad troca a direção;
- D-pad + A ao mesmo tempo;
- segurar B corre;
- a página não rola nem dá zoom;
- 60 FPS.

## 5. Critérios de aprovação
1. Testes verdes e mutações reprovando.
2. Nenhum estado parado fora do centro de um tile (fuzz).
3. Perímetro sem atravessar parede; ida e volta pela porta no mesmo ponto.
4. A interage só com o tile da frente.
5. Botões do D-pad, A e B com pelo menos 48 pt/dp, medidos.
6. ≥ 30 FPS no tablet e no iPhone; meta de 60.
7. O roteiro da Pedra do Selo (5 desafios) continua funcionando de ponta a ponta.

## 6. Fora deste módulo
- Menu de pausa, botão Start e save: Módulo 7.
- NPCs andando e eventos de história: Módulo 10.
- Sons de passo e de esbarrar: Módulo 15.
- Animação própria de correr: usa a de andar, mais rápida.

## 7. Riscos
| Risco | Mitigação |
|---|---|
| Movimento por passo "travar" na Web lenta | Tempo do passo medido em segundos, não em quadros; o teste com delta variável cobre |
| D-pad pequeno demais no celular | Medida mínima de 48 pt verificada no iPhone, como no 5a |
| Testes antigos que dependem do movimento livre | Reescritos junto; o roteiro do tablet muda (swipes viram toques no D-pad) |
