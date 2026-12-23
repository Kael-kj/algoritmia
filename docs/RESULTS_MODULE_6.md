# Resultados do Módulo 6 — Movimento em grade + D-pad

> Agente 2 (Desenvolvedor), 2026-12-23. Plano aprovado: `docs/PLAN_MODULE_6.md`. Versão 0.6.0.

## O que mudou
- **`GridMover`** (`scripts/logic/grid_mover.gd`): lógica pura do andar em grade.
  - Estados: parado, virando, andando, esbarrando.
  - Tempos: passo de 0,25 s e de 0,125 s correndo; espera de 90 ms para virar.
  - O passo começa já usando o tempo do quadro, e uma folga de 1e-4 evita erro de ponto flutuante.
  - Ao virar andando, o herói passa pelo centro do tile, sem cortar a quina.
- **`DpadMath`** e **`TouchControls`** (`scenes/ui/hud/touch_controls.gd`):
  - D-pad, A e B num controle só, que acompanha cada dedo pelo índice do toque. O `Button` comum só responde ao primeiro dedo.
  - O dedo pode deslizar entre os braços.
  - O A manda a ação `interact`; o B segurado faz correr.
  - Medidas: braço de 42 px lógicos e botões de 48 px de diâmetro.
- **`GameInput`:**
  - `held_direction()`: no teclado vale a última tecla, e o D-pad vence quando está em uso;
  - `is_running()`;
  - A = Z, E, Espaço ou Enter; B = X ou Backspace.
- **Player:** passa a ser `Node2D`, movido pelo `GridMover`. Emite `arrived(cell)` e tem `front_cell()`. Câmera presa ao herói, sem suavização, em pixels inteiros.
- **World:**
  - `is_free(cell)` cobre mapa, objetos, NPCs, portas trancadas e borda;
  - o A age no tile da frente (NPC, objeto ou porta trancada);
  - a porta funciona pela chegada no tile;
  - os controles se escondem em diálogo, desafio e transição.
- **Removido:**
  - áreas de "perto" dos NPCs e objetos;
  - paredes físicas da borda e das trancas;
  - botão "Falar"/"Examinar";
  - joystick no mundo;
  - `MovementMath.combine_input`/`facing_from`.

  O joystick (`TouchJoystick`, `JoystickMath`) continua só no spike do Módulo 1, que ainda o usa.

## Desvios do plano
- **Porta trancada:** esbarrar nela não abre mais o aviso. O aviso vem com **A**, como diz o plano, e o Gabriel já explica a chave. Antes, a área do aviso disparava sozinha.
- **B nos diálogos e desafios:** os controles de toque ficam **escondidos** durante diálogo e desafio, porque lá o toque é da caixa de diálogo e da tela de desafio. O B de toque não fecha nada; Esc/Voltar e o "Sair" continuam fechando. Isso evita o toque duplo: o A na tela e a caixa de diálogo, que avança com um toque em qualquer lugar, receberiam o mesmo toque.

## Testes
- **GUT 155/155** e build completo OK. Testes novos:
  - `test_grid_mover` (11), incluindo o fuzz: 2.000 quadros com delta irregular, sem nenhuma parada fora do centro, nenhuma diagonal e nenhuma entrada em parede;
  - `test_dpad_math` (6);
  - `test_touch_controls` (7), com eventos de toque sintéticos e dois dedos;
  - `test_world` reescrito (13): parede, árvore, toque rápido, duas teclas, A no tile da frente, porta trancada, entrar andando.
- **Mutações** (todas reprovam):
  - sem espera de virar;
  - vale a primeira direção;
  - soltar para fora do tile;
  - A no próprio tile;
  - soltar o A solta a cruz. Esta sobreviveu na 1ª versão do teste, por coincidência de direção; o teste foi corrigido.

## Tablet (APK, 1920×1200 → 480×300 lógicos)
- D-pad, A e B visíveis.
- Andar até o Gabriel, A de frente abre a conversa, e os controles somem no diálogo.
- Entrar na casa andando; A de frente para a Pedra abre o desafio; "Sair" devolve os controles; descer pela porta volta à vila.
- Deslizar o dedo da seta esquerda até a de baixo: 3 tiles para a esquerda e 3 para baixo, sem diagonal.
- 59–60 FPS.
- **Não testado no tablet:** dois dedos ao mesmo tempo, porque o `adb input` só simula um. Fica para o iPhone, junto com a medida de 48 pt e a página sem rolar nem dar zoom.
