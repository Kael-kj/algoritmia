# Auditoria do Módulo 6 — Movimento em grade + D-pad

> Auditor: Agente 3 (QA) · Data: 2026-12-23
>
> Escopo:
> - `git diff 64d8d04..8eb6d9e` (commit `8eb6d9e`);
> - `PLAN_MODULE_6.md`, `RESULTS_MODULE_6.md`, ROADMAP §Módulo 6;
> - Revisão 3 (`64d8d04`, só documentos), lida por coerência: PLAN_REVISION_3 §5.1 e ROADMAP.
>
> Método:
> - leitura integral de:
>   - `grid_mover.gd`, `dpad_math.gd`, `touch_controls.gd`;
>   - `game_input.gd`, `player.gd`, `world.gd`, `hud.gd/.tscn`;
>   - `npc`/`prop`, `movement_math.gd`, os trechos de `map_data.gd` sobre sólidos e portas;
>   - os testes novos e os alterados;
> - GUT na cópia: **155/155 (1016 asserts)**;
> - numa **cópia** no scratchpad (já apagada):
>   - 7 experimentos com a janela em 960×540 (480×270 lógicos):
>     - toque real pelo `Input` (com o clique emulado);
>     - A de toque abrindo o diálogo;
>     - dedo preso durante o diálogo;
>     - porta com passo emendado;
>     - saída da casa;
>     - fuzz do mundo real com 120 entradas aleatórias, andando e correndo;
>   - **12 mutações** rodadas contra o GUT inteiro.
>
> Somente leitura; só este arquivo foi criado. `git status` limpo, exceto por este relatório.

## Veredito

**APROVADO COM RESSALVAS.**

O movimento está correto e bem separado:
- **`GridMover` é lógica pura.** Tem 4 estados e trata tempo residual. Na curva, o passo termina no centro do tile.
- **O fuzz do mundo real (seed 42, 120 trocas, com corrida) nunca parou fora do centro.** Também nunca pisou num tile sólido.
- **A só age no tile da frente.** As portas trancadas são sólidas. NPCs e objetos ocupam o próprio tile (`_npc_cells`).
- **O D-pad funciona pelo caminho real de entrada.** Foi conferido com o stretch `canvas_items`/`expand`, sem dobra pelo clique emulado:
  - o toque no braço direito dá `RIGHT`;
  - deslizar para baixo dá `DOWN`;
  - soltar dá `ZERO`;
  - o A de toque abre o diálogo e o soltar não avança a fala.
- **10 das 12 mutações reprovam.**

Não há CRÍTICO nem ALTO. O único MÉDIO é **latente**:
- ao terminar o passo em cima de uma porta segurando a direção, o herói já começa o passo seguinte;
- se o tile depois da porta estiver livre, ele atravessa a porta durante o fade (M6-01);
- o conteúdo atual não tem porta assim: a da casa tem parede atrás e a de saída fica na borda do mapa;
- os mapas da jornada (saídas de rota) vão ter.

**Publicar: liberado** depois do CI verde. Nada do conteúdo atual é afetado.

**Tag `m-6`: bloqueada** por:
1. **M6-01**: correção barata, com teste, antes de qualquer mapa com porta "em campo aberto";
2. **teste no iPhone** (pendente do usuário):
   - dois dedos, D-pad + A e D-pad + B;
   - tamanho dos alvos no Safari com as barras;
   - FPS;
3. CI verde.

## Critérios (plano + ROADMAP)

| # | Critério | Avaliação | Evidência / comentário |
|---|---|---|---|
| 1 | Testes verdes e mutações reprovando | ✅ (com ressalva) | 155/155. 10 de 12 mutações reprovam. Sobrevivem: "A durante o passo" e "esbarrão não termina ao soltar" (M6-03) |
| 2 | Fuzz nunca para fora do centro | ✅ | `test_fuzz_…` (unitário, seed 6). Fuzz do mundo real na auditoria: 0 tiles sólidos, termina no centro de (1,7) |
| 3 | Perímetro sem atravessar parede; ida e volta pela porta | ✅ | `test_andar_ate_a_parede…`, `test_borda_arvores_e_npc…`, `test_ida_e_volta_pela_porta`. Ver M6-01 para porta com tile livre atrás |
| 4 | A só no tile da frente | ✅ | `test_a_so_age_no_tile_da_frente`, `test_a_de_costas_para_a_pedra_nao_examina`; A virando (estado TURNING) age no tile novo, como esperado |
| 5 | Alvos ≥ 48 pt/dp, medidos | ✅ calculado · ⏳ iPhone | Braço 42 px e botões 48 px lógicos. Com a altura útil do pior caso do M5A-04 (Safari com barras, ×1,30): braço ≈ 55 pt e botões ≈ 62 pt. O teste correspondente não mede nada (M6-02) |
| 6 | ≥ 30 FPS (meta 60) | ✅ tablet · ⏳ iPhone | 59–60 FPS no tablet (RESULTS) |
| 7 | Roteiro da Pedra do Selo de ponta a ponta | ✅ | `test_pedra_segue_a_sequencia`, `test_erro_dica_e_acerto` verdes; A pelo toque abre o diálogo (experimento) |
| extra | Versão | ✅ | `config/version="0.6.0"` |

## Achados

### CRÍTICO
Nenhum.

### ALTO
Nenhum.

### MÉDIO

#### M6-01 — Na porta, o passo seguinte já começa antes do mundo desligar os controles
**Onde:**
- `grid_mover.gd:91-99`: ao chegar, se há direção, `_try_step` no mesmo `update`;
- `player.gd:32-36`: `arrived` só é emitido **depois** do `update`.

**O que acontece:**
- o `update` devolve `["arrived", "step"]`;
- o `World` recebe `arrived`, vê a porta e desliga os controles;
- mas o `GridMover` já está em `WALKING` para o tile além da porta;
- com direção ZERO ele termina esse passo, durante o fade.

**Evidência:**
- experimento E1c: porta da casa destrancada e tile (14,3) liberado só no teste;
- segurando ↑ a partir de (14,5), no `door_entered` o estado era `cell=(14,4) target=(14,3) state=WALKING`;
- nos quadros seguintes a posição foi de 72 → 57 px: o herói atravessou a porta até o mapa trocar.

Com o conteúdo atual isso **não aparece**:
- E1: na porta da casa, atrás dela há parede. O herói "esbarra" 1 quadro e fica `IDLE` em (14,4);
- E1b: na saída da casa, abaixo da porta é fora do mapa.

O `MapData` não proíbe porta com tile livre atrás. Saídas de rota e entradas de caverna, na jornada, vão ter.

**Efeito secundário:** o comentário de `_load_map` no ramo de mapa inválido ("o jogador está em cima da porta") deixa de valer.

**Correção sugerida** (qualquer uma):
1. o `GridMover` recebe um `stops_at: Callable` (o mundo passa "é porta") e não emenda o passo quando ele é verdadeiro;
2. o `Player` checa a porta antes de emendar.

Teste: porta com tile livre atrás (mapa de fixture), segurando a direção; no `door_entered`, `mover.state != WALKING` e posição = centro da porta.

### BAIXO

- **M6-02 — O "teste de 48 pt" não mede nada.**
  - `test_botoes_tem_pelo_menos_48_pt` só confere `ARM >= 42` e `diâmetro >= 42`, ou seja, as próprias constantes.
  - O comentário "42 px ≈ 48 pt" é conservador e confuso: 42 px dá 48 pt só com escala 1,14, e o pior caso medido no 5a é 1,30.
  - Sugestão: calcular no teste com a escala mínima registrada (×1,30), `ARM * 1.30 >= 48` e `BUTTON_RADIUS * 2 * 1.30 >= 48`, e corrigir o comentário.
  - A medida real fica para o iPhone.
- **M6-03 — Duas mutações sobrevivem.**
  - (a) Tirar `player.is_moving()` de `try_interact` → 155/155. A guarda é quase inobservável: no meio do passo, `front_cell()` é o tile de destino, que por definição está livre. Ou o teste prova que nada acontece, ou a guarda sai com um comentário.
  - (b) Esbarrão que não termina ao soltar/trocar a direção (`dir != facing or` removido) → 155/155. Hoje, soltar durante o esbarrão devolve o controle na hora; sem teste, isso pode regredir. Teste sugerido: esbarrar, trocar a direção no quadro seguinte e conferir que vira antes de `BUMP_TIME`.
- **M6-04 — Os testes de toque chamam `tc._input` direto.**
  - `test_touch_controls.gd` não passa pela janela nem pelo stretch nem pela emulação de mouse.
  - A auditoria conferiu esse caminho com `Input.parse_input_event` em 960×540 (E2/E3: direção, deslizar, soltar, A abrindo o diálogo sem avançar a fala). Funciona.
  - Vale manter um teste assim, para pegar regressão de coordenadas, como a do M5A-03 com 480×480.
- **M6-05 — O dedo no D-pad não é solto na perda de foco.**
  - `Input.release_pressed_events()` (perda de foco) solta teclas e ações, mas **não** toques.
  - Se a plataforma não mandar o cancelamento do toque (gesto do sistema no iOS, troca de aba), `_touches` mantém `"dpad"` e o herói anda sozinho.
  - Não reproduzido: iOS, Android e Web normalmente mandam `touchcancel`, que chega como soltar e é tratado.
  - Proteção barata: `release_all()` em `NOTIFICATION_APPLICATION_FOCUS_OUT` / `NOTIFICATION_WM_WINDOW_FOCUS_OUT`.
  - O teclado já está coberto: `_sync_keys` relê `Input.is_action_pressed`.
- **M6-06 — NPC/objeto descartado ainda bloqueia o tile.**
  - Em `_build_map`, um NPC com sprite inexistente ou diálogo inexistente é pulado (`push_error`), mas o `MapData` já marcou a célula em `_npc_cells`.
  - Resultado: parede invisível sem ninguém para conversar.
  - O verificador de conteúdo e o CI pegam o caso antes de publicar. Fica como robustez.
- **M6-07 — Documentação divergente.**
  - ROADMAP §Módulo 6 e PLAN_REVISION_3 §5.1 dizem "B (voltar; segurar = correr)" e "X/Esc".
  - Na implementação, B só corre, com as teclas X/Backspace. Esc continua fechando os overlays como `ui_cancel`, e o B de toque fica escondido nos overlays (desvio 2).
  - O PLAN_MODULE_6 previa:
    - `MapData.is_walkable`, que virou `World.is_free`;
    - `touch_dpad.gd`, que virou `touch_controls.gd`;
    - a remoção do joystick, que ficou por causa do spike.
  - Atualizar o ROADMAP e registrar essas trocas no RESULTS.
- **M6-08 (informativo) — Dedo segurando a cruz atravessa um diálogo.**
  - Ao esconder, `release_all()` zera tudo. Ao voltar, o mesmo dedo arrastando não anda (E4): é preciso levantar e tocar de novo.
  - É coerente com o desvio 2, aceitável.
  - Também foi conferido: o toque que fecha o diálogo não aperta A nem a cruz, graças à espera de 1 quadro e porque o dedo não está em `_touches`.

## Verificações específicas pedidas

| Tema | Resultado |
|---|---|
| Coordenadas do `ScreenTouch` em `_input` de Control numa CanvasLayer com stretch | ✅ O evento chega em coordenadas lógicas e `get_global_transform_with_canvas()` é a identidade aqui. Com a janela em 960×540, o toque em (2×) cai no braço certo (E2). No Web/iOS: mesmo caminho do `Viewport.push_input`, confirmar no iPhone |
| Mouse emulado + `ScreenTouch` (efeito duplo) | ✅ Os controles têm `mouse_filter = IGNORE` e só tratam o toque. Nada do mundo reage a clique. O `DialogueBox` ignora `ScreenTouch` e só avança com o clique **pressionado**, que acontece antes de ele abrir. E3: depois de soltar o A, a fala continua digitando (2 caracteres), sem avanço |
| A como `InputEventAction` via `Input.parse_input_event` | ✅ Chega ao `_unhandled_input` do mundo e ao `_input` do diálogo como o Z. Press+release no mesmo instante não deixa `interact` preso |
| Teclas presas na perda de foco | ✅ Teclado (o Godot solta ações no foco perdido e `_sync_keys` relê). Toque: M6-05 |
| `_key_order` só sincronizado quando consultado | ✅ Aceitável. Durante o overlay não há consulta. Ao voltar, a ordem das teclas apertadas no meio do diálogo segue a ordem do dicionário, não a cronológica. Efeito desprezível |
| Passo em andamento quando abre overlay | ✅ `try_interact` exige parado. `controls_enabled = false` faz o passo terminar no centro. TURNING volta a IDLE |
| Passo em andamento no `door_entered` / mapa inválido / herói na porta | ⚠️ M6-01 (passo emendado além da porta). Mapa inválido: controles voltam e `_busy` é liberado (`test_destino_invalido_mantem_o_mapa`). Porta ignorada durante a transição ✅ |
| Desvio 1: esbarrar na porta trancada não mostra o aviso, só A | Aceito: é o comportamento dos RPGs de referência e evita diálogo a cada esbarrão |
| Desvio 2: controles de toque escondidos em diálogo/desafio | Aceito: o "Sair" e o toque na caixa cobrem tudo, e evita o toque duplo. Atualizar o ROADMAP (M6-07) |
| Braço 42 px × requisito 48 | ✅ Com a escala mínima registrada (×1,30): 55 pt. Ver M6-02 |
| Câmera em pixel inteiro | ✅ `pixel_position().round()` + `snap_2d_transforms_to_pixel`. A mutação "sem arredondar" reprova |
| Revisão 3 (coerência) | Coerente com o pedido: 4 direções, D-pad A/B, duelos de lógica, Python depois da lógica, sem ranking, limite de originalidade. Só a divergência do B (M6-07) |

## Mutações

| # | Mutação | Resultado |
|---|---|---|
| 1 | Curva sem zerar o tempo residual (corta a quina) | ❌ reprova (`test_fuzz_…`) |
| 2 | Dedo do A muda a direção do D-pad | ❌ reprova (`test_dois_dedos_…`) |
| 3 | A permitido no meio do passo | ✅ **sobrevive** (M6-03a) |
| 4 | Vale a primeira tecla, não a última | ❌ reprova (`test_duas_teclas_vale_a_ultima`) |
| 5 | Esconder não solta os toques | ❌ reprova (`test_esconder_solta_tudo`) |
| 6 | Esbarrão não termina ao soltar/trocar | ✅ **sobrevive** (M6-03b) |
| 7 | Porta trancada pisável | ❌ reprova (`test_porta_trancada_…`) |
| 8 | TURNING não volta a IDLE ao soltar | ❌ reprova (2 testes de toque rápido) |
| 9 | Sem zona morta no centro da cruz | ❌ reprova (`test_centro_nao_da_direcao`) |
| 10 | Posição sem arredondar | ❌ reprova (`test_posicao_arredondada_no_passo`) |
| 11 | Toque no A não manda `interact` | ❌ reprova (`test_dois_dedos_…`) |
| 12 | Deslizar para fora da cruz perde a direção | ❌ reprova (2 testes) |

## O que bloqueia o quê

| Pendência | Bloqueia publicar? | Bloqueia a tag `m-6`? |
|---|---|---|
| M6-01 passo emendado além da porta | Não (conteúdo atual não tem porta com tile livre atrás) | **Sim** (corrigir com teste antes dos mapas da jornada) |
| Teste no iPhone (dois dedos, 48 pt no Safari com barras, FPS) | Não (é feito no site publicado) | **Sim** (usuário) |
| CI verde depois do push | **Sim** | **Sim** |
| M6-02 a M6-08 | Não | Não (M6-02/03 recomendados junto com o M6-01) |

## Correções (Agente 2, 2026-12-23)
| Achado | Correção | Verificação |
|---|---|---|
| M6-01 (MÉDIO) | O `GridMover` ganhou `stops_at`: ao chegar num tile de parada (o mundo marca as portas), não emenda o passo seguinte e só volta a andar depois de soltar a direção (`_wait_release`; o `reset()` da troca de mapa zera). Assim, com o mapa inválido, o herói fica parado na porta sem disparar de novo | `test_para_no_tile_de_parada_mesmo_segurando` (para na porta segurando; continua parado 1 s; soltou e apertou: anda) e `test_porta_para_o_passo` (o mundo liga as portas). Mutações "sem parar na porta" e "sem esperar soltar" **reprovam** |
| M6-02 (BAIXO) | `PT_PER_PX_WORST` = 1,30. O teste faz a conta em pontos (braço ≈ 55 pt; A e B ≈ 62 pt) | `test_botoes_tem_pelo_menos_48_pt` |
| M6-03 (BAIXO) | Testes para as duas mutações que sobreviveram | `test_andando_o_a_nao_age` e `test_esbarrao_termina_ao_soltar`; as mutações "A andando" e "esbarrão não termina ao soltar" agora **reprovam** |
| M6-04 (BAIXO) | Teste de toque pelo caminho real: `Input.parse_input_event`, janela 960×540, stretch | `test_toque_pela_janela_de_verdade` (tocar, deslizar, soltar) |
| M6-05 (BAIXO) | `release_all()` em `APPLICATION_FOCUS_OUT`, `WM_WINDOW_FOCUS_OUT` e `APPLICATION_PAUSED` | `test_perder_o_foco_solta_a_cruz`; a mutação **reprova** |
| M6-06 (BAIXO) | Aceito. O verificador de conteúdo reprova sprite ou diálogo inexistente antes de publicar | — |
| M6-07 (BAIXO) | ROADMAP, REQUIREMENTS (RF-02) e PLAN_REVISION_3 descrevem o B só como correr: X/Backspace, com Esc e Voltar fechando. Comentário do `_load_map` atualizado. As trocas de nome em relação ao plano estão nos RESULTS | — |
| M6-08 | Aceito (informativo) | — |

GUT 161/161; build completo OK.

## Re-auditoria (2026-12-23)

> Escopo: `git diff 8eb6d9e..9de0d32`, com o código em `ec7e738` (os commits seguintes só mexem em `docs/`).
>
> Método:
> - leitura de `grid_mover.gd`, `world.gd`, `touch_controls.gd`, dos testes novos e da tabela "Correções";
> - GUT numa cópia no scratchpad (já apagada): **161/161 (1036 asserts)**;
> - 2 experimentos no mundo real, com a janela em 960×540;
> - 2 mutações próprias.
>
> Somente leitura; só esta seção foi acrescentada.

| Achado | Situação | Evidência |
|---|---|---|
| M6-01 | ✅ Corrigido | Ver o detalhamento abaixo da tabela |
| M6-02 | ✅ | A conta é feita em pontos com `PT_PER_PX_WORST = 1,30`: 54,6 e 62,4 pt. O comentário está corrigido |
| M6-03 | ✅ | `test_andando_o_a_nao_age` e `test_esbarrao_termina_ao_soltar` |
| M6-04 | ✅ | `test_toque_pela_janela_de_verdade`: `Input.parse_input_event` com a janela em 960×540, nas fases tocar, deslizar e soltar |
| M6-05 | ✅ | `release_all()` em `APPLICATION_FOCUS_OUT`, `WM_WINDOW_FOCUS_OUT` e `APPLICATION_PAUSED`. Testado com a notificação |
| M6-06, M6-08 | Aceitos | — |
| M6-07 | ✅ | O B aparece só como correr no ROADMAP, no REQUIREMENTS e no PLAN_REVISION_3. O comentário de `_load_map` está atualizado |

**Detalhamento do M6-01:**
- **Experimento R1.** Repeti o E1c, com o tile atrás da porta liberado só no teste.
  - No `door_entered`: `cell=(14,4)`, `target=(14,4)`, estado `IDLE`, posição no centro da porta.
  - Nos 10 quadros seguintes do fade, o herói não sai do lugar.
- **Experimento R2, mapa inválido.** A porta aponta para `nao_existe` e o tile de trás está livre.
  - O herói para na porta e o mapa falha uma única vez (1 disparo); os controles voltam e `_busy` fica falso.
  - Ficar em cima da porta **não** a dispara de novo.
  - Com a direção ainda segurada, ele segue andando depois que os controles voltam. Isso acontece porque `_wait_release` é zerado nos quadros em que os controles estão desligados. É coerente: o herói não fica preso.
  - Sair e voltar a pisar dispara de novo, como o comentário promete.
- **Mutações próprias:**
  - "o mundo não liga o `stops_at`" → reprova em `test_porta_para_o_passo`;
  - "ignorar `_wait_release`" → reprova em `test_para_no_tile_de_parada_mesmo_segurando`.

### Observações (BAIXO, sem bloquear)
- **M6-R1 — O teste de integração da porta só confere o `Callable`.**
  - `test_porta_para_o_passo` não anda de fato até a porta com a direção segurada. O R1 da auditoria fez isso e confirmou o comportamento.
  - Se alguém trocar a ordem `arrived`/`stops_at` no `Player`, só o teste unitário segura.
  - Sugestão: quando houver um mapa de fixture com porta em campo aberto (Módulo 7), acrescentar o R1 como teste.
- **M6-R2 — Parado numa porta com a direção segurada, o herói também não vira.**
  - `_wait_release` devolve sem eventos para qualquer direção diferente de ZERO.
  - Na prática não aparece: a transição desliga os controles e zera a espera.

### Veredito final
**APROVADO.**
- Todos os achados que bloqueavam estão corrigidos e verificados.
- O CI está verde (run 51379442623), segundo o coordenador.
- Publicar: já feito com a autorização do usuário (deploy 51379761103).

### Status

| Pendência | Bloqueia a tag `m-6`? |
|---|---|
| Teste no iPhone: dois dedos (D-pad + A e D-pad + B), alvos no Safari com as barras, FPS | **Sim** (usuário) |
| M6-01 | Não (resolvido) |
| CI | Não (verde) |
| M6-R1, M6-R2 | Não |
