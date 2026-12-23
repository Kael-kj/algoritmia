# Auditoria do Módulo 3 — Interação, NPCs, diálogo e flags

> Auditor: Agente 3 (QA) · Data: 2026-12-22 · Escopo: `git diff 7c040e9..HEAD` (commit `ccc13fb`), plano `PLAN_MODULE_3.md` e resultados `RESULTS_MODULE_3.md`.
> Método:
> - leitura integral do código, do conteúdo, das cenas e dos testes;
> - `tools/build-game.ps1 -SkipAndroid -SkipWeb`: importação OK, checagem de sintaxe OK, **GUT 61/61 (539 asserts)**, `BUILD_GAME_OK`;
> - busca por literais de texto em `.gd`;
> - 3 experimentos de entrada por toque numa cópia do projeto no scratchpad (já apagada). Foram **inconclusivos**: no modo headless do GUT, eventos injetados não chegam à GUI. Por isso o M3-01 fica como "a confirmar no aparelho".
>
> Somente leitura; só este arquivo foi criado. `git status` limpo.

## Veredito

**APROVADO COM RESSALVAS.**

A arquitetura do módulo é boa:
- `DialogueRunner` puro e bem validado, com erros claros;
- `GameState` com sinal só na mudança;
- flags internas de porta (`door_open.<id>`) que o conteúdo não consegue forjar, porque `is_valid_id` recusa o `.`;
- NPC sólido validado para nunca bloquear porta nem spawn;
- controles que nunca ficam presos nos caminhos de falha que analisei.

Os 4 critérios do ROADMAP têm testes, mas o critério 4 tem um teste com falsos negativos importantes (M3-02). Não há CRÍTICO nem ALTO.

**Módulo 4: pode começar.** Nada bloqueia o início. Recomendo que o M3-03 (limite de texto × tamanho da caixa) e a regra do M3-02 entrem no linter de conteúdo do próprio M4, que é o lugar natural para isso. Antes da tag `m-3`, confirmar o M3-01 no tablet e no iPhone (2 minutos de teste).

## Critérios do ROADMAP (Módulo 3)

| # | Critério | Avaliação | Evidência / comentário |
|---|---|---|---|
| 1 | Testes verdes | ✅ | 61/61 local. O CI vai rodar no push (2 commits à frente) |
| 2 | Fala muda depois da flag | ✅ | Unitário `test_escolhe_variante_pela_flag` + integração `test_conversa_entrega_a_chave_e_a_fala_muda` (cena real, conteúdo real) |
| 3 | Porta abre por ação | ✅ | `test_conversa_...` (ação `open_door` → `is_door_locked("house") == false`) e `test_casa_abre_depois_da_chave` (entra de fato na casa); log do tablet |
| 4 | Nenhum texto de diálogo em `.gd` | ✅ hoje, com teste **fraco** | A busca manual por literais não encontrou falas em `.gd` (só textos de UI do spike e mensagens de log). O teste automatizado, porém, só detecta **cópias** das falas do JSON (M3-02) |

## Achados

### CRÍTICO
Nenhum.

### ALTO
Nenhum.

### MÉDIO

#### M3-01 — Um único toque pode gerar dois avanços e reabrir o diálogo (a confirmar no aparelho)
- **Onde:** `game/scenes/ui/dialogue/dialogue_box.gd:57-62` (`_on_catcher_input` aceita `InputEventMouseButton` **e** `InputEventScreenTouch`); `project.godot` não desativa `input_devices/pointing/emulate_mouse_from_touch`, que por padrão vem `true`.
- **Análise:** no celular, o Godot entrega ao Control o `InputEventScreenTouch` **e** um `InputEventMouseButton` emulado para o mesmo toque. O `TouchJoystick` (um Control) já recebe `ScreenTouch` em `_gui_input` no tablet, o que confirma que os dois tipos chegam. O `set_input_as_handled()` da linha 61 não cancela o evento emulado, que é um evento separado. Consequências prováveis:
  1. um toque no meio da digitação **completa a fala e já passa para a próxima**, e o jogador perde a fala;
  2. no último toque, o 1º evento fecha a caixa (o Catcher fica invisível), o botão "Falar" reaparece (`world.gd:357`), e o 2º evento pode cair nele. Se o dedo estiver no canto inferior direito, onde fica o botão, a soltura do toque **reabre o diálogo**.
  
  A guarda `_open_frame` (`:68`) só protege o quadro de abertura. Os experimentos headless não conseguiram injetar toque na GUI.
- **Impacto:** no canal principal (toque), falas puladas e diálogo reabrindo, justamente nas falas do mentor.
- **Correção:**
  - tratar **um** tipo só, por exemplo apenas `InputEventMouseButton` (o toque já é emulado como mouse) ou apenas `ScreenTouch` quando `DisplayServer.is_touchscreen_available()`;
  - ou ignorar um segundo avanço no mesmo quadro ou em menos de ~120 ms;
  - ao fechar, esconder o botão "Falar" até a soltura do toque (ou por 1 quadro).
- **Teste manual obrigatório:** tocar uma vez no meio da 1ª fala e verificar que ela só se completa; tocar na última fala bem em cima do botão "Falar" e verificar que o diálogo não reabre.

#### M3-02 — O teste do critério 4 tem falsos negativos importantes
- **Onde:** `game/tests/unit/test_dialogue_content.gd:40-55`.
- **Problema:** o teste procura os primeiros 24 caracteres **de cada fala que já está no JSON** dentro dos `.gd`/`.tscn`. Ele não pega:
  - o risco real, que é uma fala nova escrita direto no código e que nunca foi para o JSON (ex.: `text_label.text = "Bem-vindo, aprendiz!"`);
  - uma fala do JSON reescrita com outra pontuação ou maiúscula, ou concatenada em pedaços;
  - mapas novos fora de `MAPS` (constante fixa em `:5`; o mesmo vale para `test_mapas_citam_dialogos_e_sprites_existentes`).
- **Impacto:** o critério 4 passaria com fala no código. Hoje está limpo (busca manual), mas o teste não protege contra regressão.
- **Correção:** complementar com uma regra positiva. Por exemplo, falhar se um `.gd` fora de `addons/`, `tests/` e `scenes/spike/` tiver um literal de string com 2 ou mais palavras e mais de N caracteres, exceto em `push_error`, `_log`, `print`, `_fail`/`invalid` e numa lista permitida de rótulos de UI. Ou mover os textos de UI para chaves de tradução (`tr()`), que é a direção prevista no RNF-06, e proibir literais acentuados em `.gd`. Descobrir os mapas listando `res://scenes/world/`.

#### M3-03 — O limite de 280 caracteres por fala não cabe na caixa
- **Onde:** `game/scripts/logic/dialogue_runner.gd:22` (`MAX_TEXT := 280`); `game/scenes/ui/dialogue/dialogue_box.tscn:68-82`: área de texto de ~392×54 px lógicos, fonte 11, `autowrap_mode = 3`, **sem** recorte nem limite de linhas.
- **Problema:** com ~60–65 caracteres por linha e ~3–4 linhas visíveis, cabem por volta de 200–230 caracteres. Uma fala de 280 caracteres, que o validador aceita, transborda o painel e é cortada na borda da tela. A maior fala atual tem ~105 caracteres, então hoje não há problema. Na escrita do conteúdo do MVP (M12) vai haver.
- **Correção:** medir no próprio teste de conteúdo com `ThemeDB.fallback_font.get_multiline_string_size(texto, …, largura, tamanho)` e exigir altura ≤ área da caixa; ou reduzir `MAX_TEXT` para ~180; ou paginar automaticamente as falas longas. Levar a regra para o linter do M4. Considerar também o RF-61 (texto grande), que reduz ainda mais o que cabe.

### BAIXO

- **M3-B1 — NPC com diálogo inexistente falha em silêncio.** Em `world.gd:457-458` o NPC é criado mesmo sem diálogo. Ao interagir, `open()` falha (`dialogue_box.gd:33-35`), e o botão "Falar" aparece mas não faz nada. Os controles **não** ficam presos (`start_dialogue` retorna antes de desativá-los, `world.gd:340-343`). O teste de conteúdo pega o caso nos mapas listados. Sugestão: tratar no `_load_map` como mapa inválido, como já é feito com o arquivo de diálogos inválido.
- **M3-B2 — Validações cruzadas ausentes no `DialogueRunner`.** Faltam avisos para:
  - variante inalcançável (uma variante sem condição antes da última);
  - flag usada em `if` que nenhuma ação liga em lugar nenhum;
  - `sprite` do falante sem arquivo (hoje só no teste de conteúdo).
  
  Bom material para o linter do M4.
- **M3-B3 — Tom do ADR-015.** As falas seguem a personalidade definida: acolhimento, "não existe dúvida burra", "errar faz parte", "a gente resolve junto". A variante depois da chave (`village.json`, `if house_key`) termina em "Errar faz parte..." sem um **próximo passo concreto**, como o ADR pede ("sempre terminar com um próximo passo concreto"). Sugestão: fechar com algo como "Quando estiver pronto, a porta da casa está aberta."
- **M3-B4 — Aviso de "trancada" repete a cada encostada.** A `LockZone` (`world.gd:480-486`) dispara de novo toda vez que o jogador sai e volta a encostar. **Não há loop**: com o jogador dentro da zona, o `body_entered` não se repete e, durante o diálogo, os controles ficam desligados. Pode incomodar quem esbarra várias vezes. Opcional: intervalo mínimo ou mostrar só na 1ª vez por visita ao mapa.
- **M3-B5 — Exportação de `content/` depende do suporte a JSON como recurso.** Os presets não excluem `content/` e excluem `tests/*` (`export_presets.cfg:8`, `:28`). Os `.json` entram no export porque o Godot 4 os reconhece como recurso (`all_resources`), como comprova o log do tablet com o diálogo carregado no APK. Para não depender disso, acrescentar `include_filter="*.json"` nos dois presets e um passo de CI que liste o `.pck` e exija `content/pt_BR/dialogues/village.json` e a ausência de `tests/`. Não reexportei, por causa da regra desta auditoria.
- **M3-B6 — Acessibilidade.** O botão "Falar" tem 72×34 px lógicos, o que dá ~8–9 mm na tela (≥ 48 dp, RNF-12 ✅). O contraste está bom: texto `#F9F5EF` sobre `#21162A` (≈ 16:1) e nome dourado (≈ 10:1). Ressalvas:
  - a fonte 11 px lógica fica pequena em telas de 720p (~2,5 mm de altura de maiúscula). O RF-61 (texto grande) deve cobrir isso;
  - o indicador "»" usa só cor/forma, mas não carrega informação essencial (tocar avança mesmo sem ele).
- **M3-B7 — NPC sempre atrás do jogador (sem ordenação por Y).** Já registrado no RESULTS. Aceitável com NPC parado; ativar `y_sort_enabled` quando houver NPC andando.
- **M3-B8 — Uso de `is_valid_id`.** Está **consistente** em todos os ids novos: falante, sprite, diálogo, condições, valores de ação, id de porta, `locked.dialogue`, arquivo de diálogos, id/sprite/diálogo de NPC. O `facing` é validado contra `FACING_NAMES`. O nome do falante é texto livre, exibido em `Label` (sem BBCode), então é seguro.

## Verificações específicas pedidas

| Tema | Resultado |
|---|---|
| Mesmo toque/tecla abre e avança | Tecla: **seguro**. O `DialogueBox._input` roda antes do `_unhandled_input` do mundo e ainda está fechado quando o evento passa; a guarda `_open_frame` também cobre. Toque: risco de duplo evento (M3-01) |
| Diálogo reabrindo ao fechar | Tecla: **não reabre**, porque o evento é consumido em `dialogue_box.gd:53`. Toque: possível pelo M3-01 |
| Interação durante a transição de porta | **Bloqueada**: `start_dialogue` checa `_busy` (`world.gd:338`), `_on_door_entered` checa diálogo aberto (`:315`), e `_nearby` é limpo na transição (`:321`, `:395`) |
| "Trancada" em loop | **Não há loop** (M3-B4) |
| Controles presos se algo falhar | **Não ficam presos**: diálogo inexistente → `start_dialogue` retorna antes de desativar; sprite inexistente → NPC pulado (`:454-456`); retrato inexistente → escondido (`dialogue_box.gd:87`); arquivo de diálogos inválido → mapa inválido, controles devolvidos (`world.gd:380-388`) |
| Corrida entre o `queue_free` da parede e a área da porta | **Sem problema**: com a parede, os pés do jogador não alcançam a área da porta (área até y=77, pés a partir de y=80). Ao destrancar, a parede e a zona somem no fim do quadro e a área da porta passa a disparar normalmente. `_locks` é limpo a cada mapa (`:396`) |
| Jogador preso dentro da parede | **Não acontece**: a tranca só é criada na montagem do mapa, e nenhum spawn fica na porta (validado). Também não existe ação que tranque em tempo de execução, já que `door_open.*` não é editável pelo conteúdo |
| Acessibilidade e tom | M3-B6 e M3-B3 |
| `content/` no export e `tests/` fora | ✅ com ressalva de robustez (M3-B5) |
| Uso de `is_valid_id` | ✅ consistente (M3-B8) |

## O que bloqueia o quê

| Pendência | Bloqueia o início do M4? | Bloqueia a tag `m-3`? |
|---|---|---|
| M3-01 Duplo evento de toque | Não | **Sim**: confirmar no tablet e no iPhone; se reproduzir, corrigir antes da tag |
| M3-02 Teste do critério 4 | Não | Não; incluir a regra positiva no linter do M4 |
| M3-03 `MAX_TEXT` × caixa | Não | Não; resolver no linter do M4, antes do conteúdo do M12 |
| CI verde depois do push | — | **Sim** |
| M3-B1 a M3-B8 | Não | Não |

## Correções do Desenvolvedor (2026-12-22)

| Achado | Correção | Evidência |
|---|---|---|
| M3-01 (MÉDIO) toque avança duas vezes / reabre | `dialogue_box.gd`: só o clique (o toque chega como clique emulado) avança; `InputEventScreenTouch` é só consumido; no máximo um avanço por quadro. `world.gd`: o botão "Falar" só reaparece um quadro depois do fim do diálogo | Tablet: toque no meio da digitação só completou a fala; 10 toques para 5 falas; o último toque, no lugar do botão, não reabriu (log com um único `diálogo gabriel_intro`). iPhone: confirmado pelo usuário (site v0.3.0) |
| M3-02 (MÉDIO) critério 4 com falsos negativos | **Adiado para o Módulo 4**: regra do `content_linter` que proíbe literais de frase de diálogo em `.gd` (anotado no ROADMAP). O teste atual continua pegando cópias das falas existentes | ROADMAP §Módulo 4 |
| M3-03 (MÉDIO) `MAX_TEXT` maior que a caixa | `MAX_TEXT` = 180 (a caixa comporta ~200) | GUT |
| BAIXO — NPC com diálogo inexistente | NPC não é criado (erro no log), sem botão morto | — |
| BAIXO — fala pós-chave sem próximo passo | nova fala: entrar pela porta da frente e voltar se tiver dúvida (ADR-015) | — |
| BAIXO — `include_filter` | `*.json` nos dois presets | export OK |
| Demais BAIXOS | aviso de "trancada" a cada encostada (aceito), fonte 11 px (revisar no Módulo 13 de acessibilidade), ordenação por Y (quando houver NPC que anda), verificação do pacote exportado no CI (Módulo 13) | — |

## Fechamento (2026-12-22)

Condições para a tag `m-3` cumpridas:
- M3-01 confirmado no tablet (APK) e no iPhone (site v0.3.0, relato do usuário: roteiro completo sem erros, FPS igual ao do Módulo 2);
- CI 51162846140 e deploy 51163006626 verdes depois do push de `07ef881`.

**Módulo 3 encerrado: APROVADO COM RESSALVAS.** O M3-02 segue registrado no ROADMAP para o linter do Módulo 4; os BAIXOS aceitos continuam anotados acima.
