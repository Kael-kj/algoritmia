# Auditoria do Módulo 5b — Lacunas, ordenar linhas, achar o bug

> Auditor: Agente 3 (QA) · Data: 2026-12-23 · Escopo: `git diff 70357d8..bd5d524` (commit `bd5d524`), plano `PLAN_MODULE_5B.md` (aprovado, com as 3 decisões), `RESULTS_MODULE_5B.md`, ROADMAP §Módulo 5b, RF-22/23/24/27/28, RNF-05/06/12, TESTING §2.
> Método:
> - leitura integral dos validadores, do `ChallengeService`, da base e dos 4 widgets, da `ChallengeScreen`, do conteúdo, dos testes e da documentação;
> - `tools/build-game.ps1 -SkipAndroid -SkipWeb`: verificador OK, **GUT 123/123 (933 asserts)**, `BUILD_GAME_OK`;
> - numa **cópia** no scratchpad (já apagada):
>   - capturas com `shot_challenge` (os 5 desafios e `limite_<tipo>`) em 1280×720;
>   - rolagem manual da `Row` com eventos sintéticos;
>   - contagem de nós órfãos e de nós da árvore ao trocar de desafio;
>   - **6 mutações** rodadas contra o GUT inteiro.
>
> Somente leitura; só este arquivo foi criado. `git status` limpo, exceto por este relatório.

## Veredito

**APROVADO COM RESSALVAS.**

O módulo está bem feito:
- **Validadores puros e estritos.** Exigem exatamente as chaves do formato (chave a mais = errado), tipos `String`, permutação completa em ordenar e `fix` obrigatório quando há `fixes`. Não lançam erro.
- **51 vetores de paridade.**
- **Tela genérica com widgets por tipo.** "Verificar" só se libera com a resposta completa e **diferente da última errada**. O banco de fichas sai da árvore junto com o widget: depois de 5 trocas lacunas↔ordenar, nenhum nó órfão, e o dock fica com 1 filho.
- **Layout no limite OK em 480×270.** Verificar, Dica e Sair sempre à vista e corpo rolável.
- **Ícone e cor** em lacunas, linhas e consertos.
- **Textos novos em `ui.json`.**
- **Ícone da alça registrado** (SHA-256 confere: `a8a77846…26b4a318`).

Não há CRÍTICO nem ALTO. Os dois MÉDIOS estão no ponto que o próprio plano marcou como o mais delicado, **o gesto sobre as linhas**:
- a rolagem manual da `Row` descarta movimentos menores que 1 px lógico, então um arrasto lento não rola a lista (M5B-01);
- a lógica tocar/rolar/arrastar e a guarda "soltar do arrasto não vira toque" não têm nenhum teste: duas mutações passam com 123/123 (M5B-02).

**Publicar: liberado** (depois do CI verde). Nada bloqueia o jogo atual: a ordenação do tutorial tem 4 linhas, e tocar → tocar sempre funciona.

**Tag `m-5b`: bloqueada** por:
1. **M5B-01** (corrigir e conferir no tablet com uma lista que role);
2. **teste no iPhone** (critérios 2 e 4, pendente do usuário);
3. CI verde.

O M5B-02 deve vir junto com a correção do M5B-01, porque é o teste que a provaria.

## Critérios (ROADMAP + plano)

| # | Critério | Avaliação | Evidência / comentário |
|---|---|---|---|
| 1 | Testes verdes, com `alternatives` e `fix` opcional | ✅ | 123/123. Mutações: ignorar `alternatives` → 1 falha; aceitar só a linha quando há `fixes` → 4 falhas; Verificar sem a regra "diferente da última errada" → 1 falha. Os testes de validador e de fluxo **testam de fato**. Lacuna nos vetores: M5B-04 |
| 2 | Arrastar com o dedo (Android e iPhone) sem rolar/zoom da página | ✅ tablet · ⏳ iPhone | `touch-action: none` no canvas (já existia); arrasto de ficha e de linha pela alça no tablet (RESULTS). A rolagem da lista com o dedo lento falha: M5B-01 |
| 3 | Alternativa por toque (origem → destino) | ✅ | Lacunas: tocar a lacuna e depois a ficha. Ordenar: tocar a linha e depois o destino; tocar de novo desfaz. Testado no GUT e no tablet |
| 4 | Extra: ≥ 48 dp/pt, ícone + cor, ≥ 30 FPS, 0.5.1 | ✅ tablet · ⏳ iPhone | Lacunas 49×41, fichas ≥ 41×41, linhas, linhas do bug e consertos com 41 px; ✓/✗ + cor; ordem certa = ✓ em todas as linhas; 59–60 FPS no tablet; `config/version="0.5.1"` |
| RF-27/28 | Feedback, dica, offline | ✅ | Erro → mensagem + Dica; lacunas não dizem qual lacuna errou (decisão 2 do plano); validação local |
| RNF-06 | Textos externalizados | ✅ | `check`, `choose_fix` e `blank_hint` em `ui.json` e em `UI_KEYS`; `EMPTY = "____"` é marca visual; verificador sem `text_in_code` |

## Achados

### CRÍTICO
Nenhum.

### ALTO
Nenhum.

### MÉDIO

#### M5B-01 — A rolagem manual das linhas descarta movimentos lentos: a lista longa não rola com o dedo devagar
- **Onde:** `order_lines_widget.gd:69`, `scroll.scroll_vertical -= int(event.relative.y)`. As `Row` usam `MOUSE_FILTER_STOP` (`:201`) e aceitam o evento, então o `ScrollContainer` não rola sozinho. Essa linha é a **única** rolagem da lista com o dedo.
- **Evidência:** na cópia, ordenar com 12 linhas em 480×270 (corpo de 212 px, conteúdo de 545). Enviei à `Row` um toque e 40 movimentos de `relative.y` constante, depois o soltar:

  | `relative.y` por evento | dedo andou | `scroll_vertical` |
  |---|---|---|
  | 0,5 px | 20 px | **0** |
  | 0,9 px | 36 px | **0** |
  | 1,5 px | 60 px | 36 |
  | 3,0 px | 120 px | 114 |

  O `int()` trunca cada passo. No tablet, 1 px lógico ≈ 4,4 px físicos, e o toque chega a 60–120 eventos/s. Um dedo a menos de ~260–520 px físicos/s gera passos < 1 px lógico, e a lista **não se mexe**. Mais rápido, ela anda menos que o dedo. Também não há inércia. A seleção não é afetada (`selected = -1` depois do gesto), então não há toque falso.
- **Impacto:** com mais de ~4 linhas (o verificador aceita 12), o jogador não consegue rolar a lista devagar para ler ou achar o destino. Restam o gesto rápido, a rolagem automática durante o arrasto e tocar → tocar, que ainda exige ver o destino. O tutorial atual (4 linhas) quase cabe, por isso o teste no tablet não pegou.
- **Correção:** acumular o resto fracionário (`_scroll_acc += event.relative.y`; rolar a parte inteira e guardar o resto), ou usar `scroll.get_v_scroll_bar().value -= event.relative.y`, que aceita `float`. Opcional: inércia simples ao soltar. **Teste:** 40 movimentos de 0,5 px devem rolar cerca de 20 px.

#### M5B-02 — Os gestos (tocar/rolar/arrastar) e a guarda "soltar do arrasto não vira toque" não têm teste
- **Onde:** `Row._gui_input` (`order_lines_widget.gd:47-78`) e `ChallengeWidget.tap_allowed()` (`challenge_widget.gd:104-105`, `AFTER_DRAG_MSEC`).
- **Evidência (mutações na cópia, GUT completo):**
  - `tap_allowed()` → `return not locked`, sem a guarda de arrasto: **123/123 passam**;
  - `if _on_grip or held:` → `if true:` (qualquer movimento vira arrasto e nunca rola): **123/123 passam**.
- **Por que importa:** é a lição do M3-01 (um gesto = um efeito) e o risco nº 1 do plano (§6). Os testes de `test_challenge_types` chamam `tap()`, `move()` e `_drop_data` direto, sem passar pelo `_gui_input`. O RESULTS diz que o tablet funcionou, mas nada impede uma regressão silenciosa.
- **Correção:** testes que mandam `InputEventMouseButton`/`InputEventMouseMotion` sintéticos à `Row`, como no experimento do M5B-01:
  - toque parado → seleciona;
  - movimento rápido fora da alça → rola sem selecionar;
  - movimento na alça (x ≤ 28) → chama `begin_drag`;
  - segurar 300 ms e mover → arrasta;
  - toque logo depois de `NOTIFICATION_DRAG_END` → ignorado.

### BAIXO

- **M5B-03 — Rolagem do corpo sobre botões (lacunas, linhas do bug, opções), a confirmar no aparelho.** No achar o bug com 12 linhas, o corpo é quase todo coberto de `Button` (`MOUSE_FILTER_STOP`). A rolagem com o dedo depende do `ScrollContainer` receber o arrasto que começa num botão. No 5a, o tablet confirmou que arrastar sobre as opções **não marca** nenhuma; falta confirmar que o corpo **rola**. Conferir no tablet e no iPhone com `limite_find_bug` (12 linhas). Se não rolar, aplicar a mesma rolagem manual (já corrigida pelo M5B-01).
- **M5B-04 — Vetores de paridade não cobrem `alternatives` nem achar o bug sem `fixes`.** Os vetores só usam o conteúdo real: `lg.tutorial.ordem.001` não tem `alternatives`, e o único `find_bug` tem `fixes`. Esses dois ramos, exigidos pelo critério 1 e pelo TESTING §2 para os **dois** lados, só estão em testes unitários do cliente, e o pgTAP do 8b não vai vê-los. Resolver junto com o M5A-07 (vetores com o desafio embutido), no 8b, ou acrescentar já desafios de fixture aos vetores.
- **M5B-05 — Ordenar sem saída quando todas as ordens são certas.** Com 2 linhas e `alternatives` = a ordem inversa, as duas ordens são certas. O embaralhamento desiste depois de 30 tentativas (documentado), e o desafio já começa resolvido. O verificador aceita esse conteúdo. Sugestão: o verificador reprova `order_lines` em que `1 + len(alternatives)` = n! (ou, mais simples, n = 2 com uma alternativa).
- **M5B-06 — `blank_hint` só existe como `tooltip_text`.** No toque não há tooltip, e o Godot 4.8 não lê `tooltip_text` para leitor de tela por padrão. O texto não aparece para ninguém no celular. Não é erro: a lacuna selecionada já tem borda dourada e "Lacuna: toque nela e depois numa ficha" é instrução útil. Sugestão: mostrar o texto uma vez na barra de mensagem quando o desafio abre, ou ligá-lo à acessibilidade no Módulo 13.
- **M5B-07 — Órfãos transitórios no GUT.** O GUT mostra "16 Orphans" (as `Row`) em `test_ordenar_*` e "5 Orphans" (o widget de escolha) em `test_barra_volta_ao_minimo...`. São nós com `queue_free` ainda pendente quando o teste termina. Medi na cópia: depois de 10 `move()` + 3 quadros, `OBJECT_ORPHAN_NODE_COUNT = 0`; depois de 5 trocas de tipo, a árvore **diminuiu** (93 → 58 nós) e o dock fica com 1 filho. Não é vazamento. Para o relatório ficar limpo, esperar 1 quadro no fim desses testes (ou `autoqfree`).
- **M5B-08 — Fichas e consertos longos.** O verificador permite fichas de até 80 caracteres (o mesmo limite das opções). Ficha é um token de código; 80 caracteres num botão do banco (2 fileiras) quebra o layout do banco, e o layout no limite do `shot_challenge` usa fichas de 10. Sugestão: limite próprio para `tokens` (ex.: 20) no verificador.
- **M5B-09 — Pequenos:**
  - ao acertar a linha com `fixes`, a mensagem some (`message_panel.visible = false`), mas a barra mantém a altura da mensagem anterior até a próxima;
  - `ChoiceWidget._on_pressed` não usa `tap_allowed()`. Hoje está correto, porque a escolha não tem arrasto, mas o comportamento fica diferente dos outros widgets;
  - o destaque do destino (`drop_target`) não diz se a linha cai **antes** ou **depois**: para baixo ela vai depois, para cima, antes. Funciona, mas pode confundir.
- **M5B-10 — Segurança, licença e LGPD:** **sem problemas.** Ícone da alça gerado por script (CC BY 4.0, reproduzível, SHA-256 confere); nada baixado; nenhum segredo nem dado pessoal; `shot_challenge` fica em `tests/` (fora do export).

## Verificações específicas pedidas

| Tema | Resultado |
|---|---|
| Validadores nunca lançam erro, sem parcial/chave a mais/tipo trocado | ✅ `size()` exato das chaves; `String` em todos os ids; ordem com repetida, faltando, sobrando ou números → `false`; lacunas a menos/a mais → `false`; `fix` sobrando sem `fixes` → `false`; com `fixes`, só a linha → `false` |
| Paridade dos vetores | ✅ 51 vetores (17 de escolha + 34 dos tipos novos); lacuna de cobertura: M5B-04 |
| Toque duplo / soltar de arrasto virando toque | Código correto: `BaseButton` cancela o toque no início do arrasto, há a guarda de 150 ms e a guarda do quadro de abertura (`test_toque_logo_ao_abrir_e_ignorado`). **Sem teste da guarda de arrasto** (M5B-02) |
| Arrasto × `ScrollContainer` | Alça/segurar → arrasto; gesto rápido → rolagem manual (M5B-01); rolagem automática nas bordas durante o arrasto ✅; rolagem do corpo sobre botões: M5B-03 |
| Vida do banco de fichas | ✅ Sai com o widget (`tree_exiting`) e é limpo de novo pelo `_make_widget`; sem órfãos persistentes (M5B-07) |
| Estados presos | ✅ Verificar: desativado até completar, desativado com a mesma resposta errada, volta ao mudar, some no acerto. Achar o bug com e sem `fixes`: linhas erradas desativadas, linha certa trava as outras e mostra os consertos (a tela rola até eles); Sair e Dica sempre à vista |
| Layout 480×270 no limite | ✅ `limite_fill_blanks` (12 fichas, 2 fileiras + rolagem, Verificar/Sair visíveis), `limite_order_lines`, `limite_find_bug`: corpo rola e os botões da barra ficam à vista. `test_tipos_novos_no_limite_cabem_na_tela` reprova com o corpo sem rolagem (RESULTS) |
| Acessibilidade | ✅ 41 px; ícone + cor; tocar → tocar nos dois tipos com arrasto. Ver M5B-06 |
| Textos fora do código | ✅ |
| Testes que testam de fato | Validadores, Verificar e fluxo: ✅ (mutações pegas). Gestos: ❌ (M5B-02) |
| Documentação | Coerente: CONTENT_GUIDE, TESTING §2, ROADMAP e RESULTS. O RESULTS não cita a rolagem lenta da lista nem os gestos sem teste |

## O que bloqueia o quê

| Pendência | Bloqueia publicar? | Bloqueia a tag `m-5b`? |
|---|---|---|
| M5B-01 rolagem lenta da lista | Não (o tutorial tem 4 linhas) | **Sim** |
| M5B-02 gestos sem teste | Não | Junto com o M5B-01 (o teste que prova a correção) |
| Teste no iPhone (arrastar sem rolar/zoom da página, tocar → tocar, 48 pt, FPS; e o M5B-03) | Não (é feito no site publicado) | **Sim** (usuário) |
| CI verde depois do push | **Sim** | **Sim** |
| M5B-03 a M5B-10 | Não | Não (M5B-03: observar no teste do aparelho; M5B-04: no 8b) |

## Correções (Agente 2, 2026-12-23)
| Achado | Correção | Verificação |
|---|---|---|
| M5B-01 (MÉDIO) | A rolagem manual da linha do ordenar acumula a fração do movimento (`_scroll_rest`) | `test_gesto_lento_rola_com_fracao` (40 passos de 0,5 px = 20 px); mutação "sem acumular" **reprova**. Tablet, APK de teste com 10 linhas: gesto lento (400 px em 3 s) rolou ~2 linhas sem selecionar nem arrastar |
| M5B-02 (MÉDIO) | Testes com eventos de mouse sintéticos na `Row`: toque seleciona; gesto rápido rola e não toca; segurar arrasta; alça arrasta; toque logo depois do arrasto é ignorado; toque no banco logo depois de arrasto é ignorado | Mutações "sem guarda pós-arrasto" e "todo gesto arrasta" **reprovam** |
| M5B-03 (BAIXO → corrigido) | **Confirmado no tablet:** passar o dedo sobre os botões (linhas do achar o bug, opções, lacunas) não rolava a área. A `ChallengeScreen` agora rola a área com um gesto vertical (≥ 6 px) que começa nela, acumulando a fração; o soltar não vale como toque (`begin/end_scroll_gesture` nos widgets, inclusive nos consertos). Ordenar continua tratando o próprio gesto (`handles_own_scroll`) | `test_rolar_sobre_botoes_e_soltar_nao_toca`; mutação "sem o gesto" **reprova**. Tablet, achar o bug com 10 linhas: rolou sem marcar linha; toque depois marcou ✗ normalmente |
| M5B-05 (BAIXO) | Linter reprova ordenar em que todas as ordens possíveis estão entre as certas (`bad_answer`) | `test_regras_novas_do_5b`; o teste antigo de alternativas passou a usar 3 linhas |
| M5B-06 (BAIXO) | A instrução `blank_hint` aparece visível acima do banco de fichas | `test_toque_no_banco_logo_depois_de_arrasto_e_ignorado` confere a instrução |
| M5B-08 (BAIXO) | `MAX_TOKEN` = 24 caracteres para fichas (`text_too_long`) | `test_regras_novas_do_5b` |
| M5B-09 (BAIXO) | Barra volta ao mínimo depois do passo certo do achar o bug; `ChoiceWidget` usa `tap_allowed()`. O destaque do destino no arrasto fica como está (a linha cai no lugar da destacada) | — |
| M5B-04, M5B-07 | Aceitos: vetores de `alternatives`/sem `fixes` junto com o M5A-07 (8b); órfãos transitórios, sem vazamento | — |

O conteúdo temporário do teste no aparelho (listas de 10 linhas) não foi commitado. GUT 131/131; build completo OK.

## Re-auditoria (2026-12-23)

> Auditor: Agente 3 (QA) · Escopo: `git diff bd5d524..dc78a56` (commit `dc78a56`).
> Método:
> - leitura integral do diff;
> - `tools/build-game.ps1 -SkipAndroid -SkipWeb`: verificador OK, **GUT 131/131 (954 asserts)**, `BUILD_GAME_OK`;
> - numa **cópia** no scratchpad (já apagada), cena de experimento com achar o bug de 12 linhas em 960×540 (480×270 lógicos). Os eventos foram injetados por `get_viewport().push_input`, ou seja, pelo caminho real do `_input` com o stretch `canvas_items`, e não chamando `_input` direto como fazem os testes:
>   - gesto lento sobre uma linha;
>   - toque logo depois e 300 ms depois;
>   - arrasto da **barra de rolagem** do corpo.
>
> Somente leitura; só esta seção foi acrescentada.

### Veredito final

**APROVADO COM RESSALVAS.**

M5B-01, 02, 03, 05, 06, 08 e 09 estão corrigidos. Os testes de gesto são reais: chamam `_gui_input`/`_input` com eventos sintéticos, e os que dependem de layout usam `_with_window` (960×540), então não dependem da janela headless.

A correção do M5B-03 trouxe **uma regressão** (M5B-R1, MÉDIO): **arrastar a barra de rolagem do corpo move o conteúdo ao contrário**. O gesto da tela também age sobre a barra, que fica dentro do retângulo do `body`.

- **Publicar: liberado** depois do CI verde. No toque, a barra é fina e pouco usada, e a roda do mouse funciona.
- **Tag `m-5b`: bloqueada por:**
  1. **M5B-R1** (correção de uma linha);
  2. **teste no iPhone** (pendente do usuário; incluir rolar começando no enunciado, ver M5B-R2);
  3. CI verde.

### Status

| Achado | Status | Evidência |
|---|---|---|
| M5B-01 (MÉDIO) | ✅ **Corrigido** | `_scroll_rest` acumula a fração na `Row`; `test_gesto_lento_rola_com_fracao`; tablet (relato) |
| M5B-02 (MÉDIO) | ✅ **Corrigido** | `test_gesto_toque_seleciona`, `_rapido_rola_e_nao_toca`, `_lento_rola_com_fracao`, `_pela_alca_arrasta_e_soltar_nao_toca`, `_segurar_arrasta_fora_da_alca`, `test_toque_no_banco_logo_depois_de_arrasto_e_ignorado`. As mutações relatadas batem com o que os testes conferem |
| M5B-03 (BAIXO→corrigido) | ✅ **Corrigido**, com regressão (M5B-R1) | Experimento pelo caminho real (`push_input`, stretch ativo): dedo a 0,25 px lógico por evento → nada até 6 px; depois a área segue o dedo 1:1 (14 px rolados em 20 px de dedo, descontado o limiar). As coordenadas do `_input` já chegam em px lógicos e batem com `body.get_global_rect()`. O soltar não marca a linha (0 respostas) |
| M5B-05 | ✅ | O verificador reprova quando `1 + alternatives` cobre todas as n! ordens; `int` comporta 12! |
| M5B-06 | ✅ | Instrução visível no `BankDock` (`HowTo`), texto em `ui.json` |
| M5B-08 | ✅ no código · doc ⏳ | `MAX_TOKEN = 24`. O CONTENT_GUIDE não cita esse limite nem a regra do M5B-05 (M5B-R4) |
| M5B-09 | ✅ | Barra volta ao mínimo no passo certo; `ChoiceWidget` usa `tap_allowed()` |
| M5B-04, M5B-07, M5B-10 | ⏸ / ✅ | M5B-04 no 8b (com o M5A-07); M5B-07 transitório; M5B-10 informativo |
| Pontos de atenção | ✅ | Conflito com o arrasto de fichas: as fichas ficam fora do `body` (o toque começa fora → sem gesto) e há `gui_is_dragging()`. Conflito com a `Row`: o ordenar tem `handles_own_scroll()`, então a tela não age. Tipos do 5a: o gesto vale também nas opções; GUT do 5a verde |

### Achados novos

#### M5B-R1 (MÉDIO) — Arrastar a barra de rolagem do corpo move o conteúdo ao contrário
- **Onde:** `challenge_screen.gd`, `_scroll_gesture`: o gesto começa se o toque cair em `body.get_global_rect()`, e isso inclui a `VScrollBar` do próprio `body`.
- **Evidência:** corpo em `scroll_vertical = 200`; toque no puxador da barra e arrasto de 20 px lógicos **para baixo** → `scroll_vertical = 185`. A barra sozinha levaria para ~250. O gesto (conteúdo segue o dedo, para cima) vence a barra e a anula. Começando em 0, o mesmo arrasto deixa 0.
- **Impacto:** no PC e no site com mouse, arrastar a barra, que é o jeito óbvio de rolar sem roda, anda ao contrário ou trava. No toque, a barra é fina e pouco usada, mas também pode ser pega.
- **Correção:** ignorar o toque que começa na barra, por exemplo `and not body.get_v_scroll_bar().get_global_rect().has_point(event.position)` ao definir `_touch_start`. **Teste:** `push_input` no puxador, arrasto para baixo → `scroll_vertical` aumenta.

#### M5B-R2 (BAIXO, a confirmar no aparelho) — Rolagem em dobro ao começar fora dos botões
- Em aparelhos de toque, o próprio `ScrollContainer` do Godot rola com o dedo quando o toque o alcança: enunciado (`Label`), espaços entre botões e a área de código das lacunas. O `_scroll_gesture` também rola nesses casos, então a área pode andar **2×** a distância do dedo ao começar no enunciado.
- O headless não tem tela de toque (`is_touchscreen_available() = false`) e não reproduz isso. Sobre os botões, que foi o testado no tablet, só o gesto age.
- Conferir no tablet e no iPhone com um enunciado longo. Se dobrar, desligar o arrasto nativo (`body.scroll_deadzone` alto) ou só iniciar o gesto quando o toque começar num `BaseButton`.

#### M5B-R3 (BAIXO) — Toque logo depois de rolar
- `end_scroll_gesture()` bloqueia toques por `AFTER_DRAG_MSEC` (150 ms) a partir do **soltar** da rolagem. O bloqueio é checado no `pressed`, que o botão emite ao soltar o novo toque. Um toque normal leva ~80–150 ms entre encostar e soltar, mais o intervalo entre os dois gestos, então na prática passa.
- No experimento, um toque no mesmo quadro do soltar foi ignorado (correto), e um toque 300 ms depois valeu.
- Só um toque muito rápido logo depois de rolar (< 150 ms do soltar anterior ao soltar do toque) se perde. É aceitável. Se aparecer no aparelho, baixar para ~100 ms.

#### M5B-R4 (BAIXO) — Documentação
- O CONTENT_GUIDE não traz o limite de 24 caracteres por ficha (`MAX_TOKEN`) nem a regra de que um `order_lines` não pode ter todas as ordens certas. Acrescentar em §4.3/§4.4 e na tabela de `text_too_long`/`bad_answer`.

### O que bloqueia o quê (após a re-auditoria)

| Pendência | Bloqueia publicar? | Bloqueia a tag `m-5b`? |
|---|---|---|
| M5B-R1 barra de rolagem ao contrário | Não | **Sim** |
| Teste no iPhone (arrastar sem rolar/zoom da página, tocar → tocar, 48 pt, FPS, rolar sobre botões e a partir do enunciado: M5B-R2) | Não (é feito no site publicado) | **Sim** (usuário) |
| CI verde depois do push | **Sim** | **Sim** |
| M5B-R2, R3, R4, M5B-04 | Não | Não |

### Correções da re-auditoria (Agente 2, 2026-12-23)
| Achado | Correção | Verificação |
|---|---|---|
| M5B-R1 (MÉDIO) | O gesto da tela ignora o toque que começa na `VScrollBar` visível | `test_puxador_da_barra_rola_no_sentido_certo` (via `push_input`, 960×540): com a correção 100 → 100; mutação "sem ignorar a barra" 100 → 84, **reprova**. Em headless o puxador não acompanha o arrasto sintético, então o teste confere "não inverte" |
| M5B-R2 (BAIXO) | Enquanto o gesto rola, o movimento é marcado como tratado (`set_input_as_handled`, inclusive `InputEventScreenDrag`): o `ScrollContainer` não soma por cima | Tablet, APK temporário com 10 linhas, gesto começando fora dos botões (borda do quadro): dedo 300 px → linhas 272 px (300 menos o limiar de ~27 px), sem dobrar |
| M5B-R3 (BAIXO) | Mantido em 150 ms; rever se aparecer no aparelho | — |
| M5B-R4 (BAIXO) | CONTENT_GUIDE cita as fichas de até 24 caracteres e a regra de pelo menos uma ordem errada | — |

GUT 132/132; build completo OK. Conteúdo temporário não commitado.

## Segunda re-auditoria (2026-12-23)

> Auditor: Agente 3 (QA) · Escopo: `git diff dc78a56..9d75d00` (commit `9d75d00`).
> Método:
> - leitura do diff;
> - `tools/build-game.ps1 -SkipAndroid -SkipWeb`: verificador OK, **GUT 132/132 (957 asserts)**, `BUILD_GAME_OK`;
> - numa **cópia** no scratchpad (já apagada): arrasto do puxador da barra por `push_input` e por `Input.parse_input_event`, com e sem a correção, e gesto de dedo sobre botões depois da mudança.
>
> Somente leitura; só esta seção foi acrescentada.

### Veredito final

**APROVADO COM RESSALVAS.** M5B-R1 e M5B-R4 estão corrigidos. A correção do M5B-R2 não quebra o arrasto de fichas, a `Row` nem os botões. Resta só uma melhoria no teste do M5B-R1 (BAIXO), que não bloqueia.

- **Publicar: liberado** depois do CI verde.
- **Tag `m-5b`: bloqueada apenas por:**
  1. **teste no iPhone** (pendente do usuário): arrastar sem rolar nem dar zoom na página, tocar → tocar, 48 pt, FPS, rolar sobre botões e a partir do enunciado;
  2. CI verde depois do push.

### Status

| Achado | Status | Evidência |
|---|---|---|
| M5B-R1 (MÉDIO) | ✅ **Corrigido** | O toque que começa na `VScrollBar` visível não liga o gesto. Na cópia, com `scroll_vertical = 100` e arrasto do puxador de 20 px lógicos para baixo: **100 → 152** com a correção (a barra rola no sentido certo); **100 → 94** sem ela (conteúdo ao contrário). O mesmo resultado sai por `push_input` e por `Input.parse_input_event`, com ou sem quadros entre os eventos |
| M5B-R2 (BAIXO) | ✅ **Corrigido** (tablet: 300 px de dedo → 272 px de rolagem, sem dobrar) | Durante o gesto, `set_input_as_handled()` no `MouseMotion` e no `ScreenDrag` impede o arrasto nativo do `ScrollContainer` de somar. Na cópia, o gesto de dedo sobre os botões continua: 30 px de dedo → 25 px de rolagem (descontado o limiar de 6 px) |
| M5B-R3 | Mantido (aceito) | — |
| M5B-R4 (BAIXO) | ✅ | CONTENT_GUIDE §4.3 (24 caracteres por ficha, `text_too_long`) e §4.4 (pelo menos uma ordem errada, `bad_answer`) |

**Efeitos de marcar o movimento como tratado no `_input`** (pergunta do Desenvolvedor):
- **Fichas (arrastar e soltar):** sem efeito. O banco fica fora do `body`, então o toque que começa nele não arma o gesto (`_touch_start = NO_TOUCH`). Além disso, `gui_is_dragging()` desarma o gesto antes de qualquer `set_input_as_handled`. As lacunas não têm dados de arrasto.
- **`Row` do ordenar:** sem efeito. `handles_own_scroll()` retorna antes de tudo, e os eventos chegam intactos ao `_gui_input` da linha.
- **Botões:** só o movimento **depois** do limiar de 6 px é consumido. O toque e o soltar continuam chegando ao botão. O botão pressionado não vê o dedo sair, então emite `pressed` ao soltar, mas a guarda `tap_allowed()` (fim do gesto há < 150 ms) o descarta, como confere `test_rolar_sobre_botoes_e_soltar_nao_toca`. O único efeito visível é o botão ficar com cara de pressionado durante a rolagem. É estético, e o estado se desfaz ao soltar.
- **Barra de baixo** (Dica, Verificar, Sair, Continuar, mensagem rolável): fica fora do `body`, sem efeito.
- **Roda do mouse:** não passa por esse caminho.

### Achado novo

#### M5B-S1 (BAIXO) — O teste do M5B-R1 pode provar o sentido certo, não só "não inverteu"
- **Onde:** `test_puxador_da_barra_rola_no_sentido_certo` usa `assert_gte(scroll, start)`, porque em headless "o puxador não acompanhou o arrasto sintético".
- **Causa:** o evento de toque (`press`) do teste não tem `button_mask`. Com `press.button_mask = MOUSE_BUTTON_MASK_LEFT`, o puxador acompanha o arrasto também em headless (100 → 152 no experimento).
- **Sugestão:** acrescentar o `button_mask` no `press` e trocar para `assert_gt(scroll, start)`. Assim o teste reprova tanto a inversão (94) quanto uma barra que deixe de funcionar (100).

### O que bloqueia o quê (após a segunda re-auditoria)

| Pendência | Bloqueia publicar? | Bloqueia a tag `m-5b`? |
|---|---|---|
| CI verde depois do push | **Sim** | **Sim** |
| Teste no iPhone | Não (é feito no site publicado) | **Sim** (usuário) |
| M5B-S1, M5B-R3, M5B-04 | Não | Não |
