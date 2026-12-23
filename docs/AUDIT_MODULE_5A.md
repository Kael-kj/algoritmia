# Auditoria do Módulo 5a — Tela de desafio, múltipla escolha e prever a saída

> Auditor: Agente 3 (QA) · Data: 2026-12-22 · Escopo: `git diff 2f232e6..c945610` (commit `c945610`), plano `PLAN_MODULE_5A.md`, resultados `RESULTS_MODULE_5A.md`, ROADMAP §Módulo 5a, REQUIREMENTS RF-20/21/26/27/28 e RNF-05/06/12/13.
> Método:
> - leitura integral do validador, do `ChallengeService`, da tela, do widget, do `Prop` e das mudanças em `world.gd`, `hud.gd`, `game_state.gd`, `dialogue_runner.gd`, `map_data.gd`, `tile_catalog.gd`, `content_linter.gd` e `content_db.gd`; também do conteúdo, dos assets, dos testes e da documentação;
> - `tools/build-game.ps1 -SkipAndroid -SkipWeb`: importação, sintaxe e verificador OK, **GUT 98/98 (663 asserts)**, `BUILD_GAME_OK`;
> - numa **cópia** do projeto no scratchpad (já apagada):
>   - capturas com `tests/tools/shot_challenge.tscn` em 1280×720 e 844×390, com o conteúdo real e com conteúdo **no limite do verificador**;
>   - verificador com `start_challenge` para um tipo sem tela;
>   - validador e widget com entradas malformadas;
> - SHA-256 da fonte e dos ícones; leitura dos metadados de licença do `.ttf`.
>
> Somente leitura; só este arquivo foi criado. `git status` limpo, exceto por este relatório.

## Veredito

**APROVADO COM RESSALVAS.**

A base é boa:
- **`ChoiceValidator` puro e à prova de erro.** `null`, número, texto, lista, `{}`, `{"option": null|1.0|{...}}` e chave a mais dão `false`, sem `SCRIPT ERROR`.
- **`ChallengeService` emite o sinal uma vez só**, com cópia da resposta.
- **Fluxo do `World` sem estados presos nos caminhos normais:**
  - porta, `LockZone` e "Falar/Examinar" são bloqueados por `_in_overlay()`;
  - a raiz da tela consome o toque (`MOUSE_FILTER_STOP`);
  - há um quadro de espera entre o fim do diálogo e a abertura da tela, e outro entre o fechamento e a volta dos controles;
  - os botões só disparam se o toque começar e terminar neles, então o toque que fecha o diálogo não acerta uma opção;
  - se o desafio não abrir, os controles voltam.
- **Ícone e cor** em certo/errado, com bom contraste: branco sobre verde-escuro e sobre vermelho-escuro, ≈ 8–9:1.
- **Textos da interface** em `ui.json`, conferido pelo verificador.
- **Fonte** com SHA-256 conferido e registrada.
- **M4-B7 fechado:** `missing_challenge` sem erro extra e com caso positivo.

Ficam porém **um ALTO** e dois MÉDIOS:
- **ALTO (M5A-01):** com textos que o verificador aceita, a tela **transborda**. "Continuar" fica fora da tela depois do acerto, e "Sair" já está escondido, então o jogador **fica preso**.
- **MÉDIO (M5A-02):** o verificador aceita `start_challenge` para um tipo que ainda não tem tela.
- **MÉDIO (M5A-03):** o texto da OFL não vai junto com o jogo exportado.

**Tag `m-5a`: bloqueada** pelo M5A-01 e pelo teste no iPhone, que o usuário ainda vai fazer (critérios 2 e 3; ver M5A-04). O Módulo 5b pode começar o planejamento. Recomendo resolver o M5A-01 antes, porque os widgets do 5b ocupam ainda mais espaço.

## Critérios (ROADMAP + plano)

| # | Critério | Avaliação | Evidência / comentário |
|---|---|---|---|
| 1 | Testes verdes | ✅ | 98/98 local. Validador, vetores, serviço, diálogo, props e integração na casa. Os testes testam o que dizem: a integração aperta os botões de verdade e confere ícone, estado, `disabled`, sinal, `is_done` e controles. Falta um teste de layout com conteúdo no limite (M5A-01) |
| 2 | Alvos ≥ 48 dp medidos no aparelho | ✅ tablet · ⏳ iPhone | 34 px lógicos. No tablet ≈ 90 dp (RESULTS). No iPhone o cálculo do RESULTS (×1,44) supõe 390 pt de altura útil. No Safari em paisagem, com as barras, a altura útil de um 5,5" pode ficar abaixo de ~355 pt, e então 34 px dão < 48 pt (M5A-04) |
| 3 | Texto legível sem zoom em 5,5" | ✅ simulado · ⏳ iPhone | Capturas em 844×390 legíveis com o conteúdo real (enunciado ≈ 17 pt) |
| 4 | Certo/errado por ícone **e** cor | ✅ | ✗ vermelho / ✓ verde, ícones 10×10 ampliados para 15 px; o ícone continua nítido com o botão desativado; `test_erro_dica_e_acerto` confere o ícone |
| extra | ≥ 30 FPS; versão 0.5.0 | ✅ tablet · ⏳ iPhone | 60 FPS no tablet (RESULTS); `project.godot` 0.5.0 |
| RF-27 | Feedback, explicação, dica após erro | ✅ | Dica só aparece depois do 1º erro; dicas na voz do mentor, com retrato; mensagem de fim das dicas |
| RF-28 | Offline | ✅ | Validação 100% local |
| RNF-06 | Textos externalizados | ✅ | `ui.json` com chaves obrigatórias no verificador; nenhuma frase nova em `.gd` |
| RNF-13 | Licenças registradas | ✅ com ressalva | `LICENSES.md` com origem, versão e SHA-256 corretos; OFL não exportada (M5A-03) |

## Achados

### CRÍTICO
Nenhum.

### ALTO

#### M5A-01 — Com textos aceitos pelo verificador, a tela transborda e o jogador fica preso
- **Onde:** `challenge_screen.gd:143-241`. É uma coluna sem rolagem: enunciado, opções e barra de baixo. Só o código rola. `exit_button.visible = false` depois do acerto (`:98`). Limites em `content_linter.gd`: `prompt` 240, opção 80, `explanation` 300, dica 180.
- **Evidência:** na cópia, deixei os 2 desafios do tutorial no limite. O verificador passou: `0 erro(s)`, `ContentDB: 5 desafios`. Depois rodei o `shot_challenge`:
  - **1280×720 (480×270 lógicos), múltipla escolha:** o enunciado ocupa 4 linhas e as 4 opções de 80 caracteres ocupam 2 linhas cada. A caixa da dica e a da explicação ficam **cortadas na borda de baixo**, e os botões **"Dica" e "Continuar" ficam fora da tela**.
  - **844×390 (proporção do iPhone):** a explicação também é cortada, e "Continuar" fica fora da tela.
  - **Prever a saída** com código de 12 linhas e opções de 80 caracteres em fonte mono: a coluna das opções passa da altura da tela, e a 3ª e a 4ª opção e a barra de baixo somem.
- **Impacto:** depois do acerto, "Sair" é escondido e "Continuar" não está visível. **Não há como voltar ao mundo** (não existe tecla Voltar/Esc). Antes do acerto, as opções de baixo ficam inalcançáveis. Hoje o tutorial cabe, porque os textos são curtos, mas o verificador, que é a barreira do conteúdo, aprova textos que quebram a tela. O plano (§7) previa revisar os limites neste módulo, e eles continuam marcados "revistos no Módulo 5a".
- **Correção** (qualquer combinação):
  1. pôr enunciado, opções e mensagem dentro de um `ScrollContainer`, deixando **Sair/Continuar sempre visíveis** numa faixa fixa;
  2. manter o "Sair" (ou o "Continuar") num lugar fixo da faixa de cima;
  3. rever os limites no verificador, por exemplo `prompt` ~160, opção ~50 em `predict_output` e explicação ~200. Melhor ainda: medir com `Font.get_multiline_string_size`, como sugerido no M3-03;
  4. **teste:** fixture com todos os textos no máximo, abrir a tela em 480×270 e exigir que `continue_button`, `hint_button` e cada opção fiquem dentro de `get_viewport().get_visible_rect()`.

### MÉDIO

#### M5A-02 — O verificador aceita `start_challenge` para tipo sem tela, e a pedra repete para sempre
- **Onde:** `content_linter.gd`, `_check_dialogue_file`, que só confere se o id existe. `ChallengeService.SUPPORTED` só tem `multiple_choice` e `predict_output`.
- **Evidência:** na cópia, troquei `py.tutorial.print.001` por `py.tutorial.variavel.001` (lacunas) em `house.json` → `conteúdo: ... 0 erro(s)`. No jogo, `open_challenge` falha com `push_error` e os controles voltam, mas a variante `not_done` nunca muda. O jogador vê a mesma fala a cada "Examinar" e nunca recebe o desafio. O CI não pega, porque o erro só aparece quando a tela tenta abrir.
- **Correção:** o verificador reprova `start_challenge` para tipos fora de `ChallengeService.SUPPORTED`, com uma constante compartilhada, já que o linter é lógica pura. No 5b a lista cresce, e o `command_sequence` só no 6.

#### M5A-03 — O texto da licença OFL não vai no jogo exportado
- **Onde:** `export_presets.cfg:7`, `:27` (`include_filter="*.json"`). O `OFL.txt` não é recurso do Godot e fica fora do `.pck`/APK. Não existe tela de créditos.
- **Análise:** a OFL 1.1 (condição 2) pede que **cada cópia** distribuída da fonte venha com o aviso de copyright **e a licença**. Podem ir em arquivo à parte ou em metadados "que o usuário consiga ver". Li os metadados do `.ttf`: eles trazem o copyright e uma frase com o link para a OFL, não o texto. O site público (Web) e o APK distribuem a fonte embutida, então isso fica no limite da conformidade. O repositório está correto (`OFL.txt` ao lado do `.ttf`; nenhum "Reserved Font Name"; a fonte não é modificada, e `liga`/`calt` são desligados só em tempo de execução, o que não cria uma "Modified Version"). Também não há uso da marca "JetBrains Mono" no produto.
- **Correção:** acrescentar `assets/fonts/jetbrains_mono/OFL.txt` ao `include_filter` dos dois presets e conferir no `.pck`. Ou, melhor, mostrar o texto numa tela de créditos (Módulo 13), mantendo o arquivo no pacote até lá. Fazer antes do próximo deploy público.

### BAIXO

- **M5A-04 — Altura útil no Safari em paisagem.** O 34 px × 1,44 do RESULTS supõe 390 pt de altura útil. Num 5,5" (414 pt) com a barra de endereços e de abas do Safari em paisagem, a altura útil pode cair para ~350–370 pt. Isso dá 34 × 1,30–1,37 ≈ **44–47 pt**, abaixo de 48. Ao medir no iPhone, medir **no Safari com as barras** (e também como app na tela de início). Se der < 48, subir `BUTTON_HEIGHT` para 37–38 (o que piora o M5A-01: resolver os dois juntos).
- **M5A-05 — `ChoiceWidget.mark_wrong` quebra com id desconhecido.** `choice_widget.gd:54`, `buttons[id].disabled = true` sem checar. `choose({"option": "zz"})` (API pública) dá `SCRIPT ERROR: Invalid access to property or key 'zz'`. Os botões nunca mandam ids assim, mas a tela foi feita para "nunca lançar erro". Correção: `if buttons.has(id)`.
- **M5A-06 — Contador de FPS por cima do enunciado em produção.** `hud.gd` põe o FPS na camada 20, e `show_fps` vem `true`. Nas capturas, "FPS" cobre a 1ª letra do enunciado. O RESULTS adia para o Módulo 13. Sugestão imediata: `fps.visible = show_fps and OS.is_debug_build()`.
- **M5A-07 — Vetores de paridade dependem do conteúdo atual.** `tests/vectors/answers.json` cita ids reais sem fixar a resposta, as opções nem o `rev`. Se alguém mudar a ordem das opções de um desafio publicado, o vetor quebra no GUT e no pgTAP, sem que o validador tenha mudado. Sugestões:
  - guardar no vetor um retrato do desafio (`answer` + ids das opções) ou o `rev`;
  - documentar o contrato exato da resposta: exatamente uma chave `option`, `String`, comparação sensível a maiúsculas, chave a mais = errado. Hoje o contrato só existe nos vetores, e o servidor (8b) precisa repeti-lo.
- **M5A-08 — `challenge_completed` não leva `rev` nem `content_version`.** O outbox do Módulo 7 vai precisar disso para o servidor validar contra a versão certa. Registrar no plano do 7, ou incluir já no sinal.
- **M5A-09 — Pequenas robustezes:**
  - `DialogueRunner._valid_value` recompila a `RegEx` a cada chamada (o mesmo do M4-B11);
  - `ChoiceWidget.setup` usa `queue_free` nos botões antigos, que continuam filhos até o fim do quadro, e os novos ganham nomes como `Option_a2`. Usar `remove_child` + `queue_free`;
  - não há tecla Esc/Voltar (Android) para sair do desafio. Útil no teclado e como saída de emergência do M5A-01.
- **M5A-10 — Segurança, LGPD e licença dos assets próprios:** **sem problemas.**
  - nenhum segredo nem dado pessoal;
  - a flag `done.<id>` não pode ser forjada pelo conteúdo, porque `set_flag` exige id sem ponto (testado em `test_valores_de_desafio_invalidos`);
  - ícones gerados por script, reproduzíveis, com SHA-256 conferido (`87e95d70…43be6cba`, `53267024…af0edd6`);
  - pedra do Kenney Tiny Dungeon (CC0, já registrado);
  - `shot_challenge` em `tests/`, fora do export;
  - o nome "Conselheiro Gabriel" e o sprite `mentor` aparecem só em `ui.json` (conteúdo do jogo) e no retrato da dica, uso autorizado no jogo (ADR-015).

## Verificações específicas pedidas

| Tema | Resultado |
|---|---|
| Validador nunca lança erro | ✅ 9 respostas malformadas e 6 desafios malformados → `false`; vetores com ids reais |
| Fluxo diálogo → `start_challenge` → tela → fechar | ✅ Quadro de espera nos dois sentidos; se a abertura falhar, os controles voltam; vários `start_challenge` numa fala: vale o último |
| Estados presos | Controles, botão "Examinar", portas e troca de mapa: ✅ bloqueados com a tela aberta. **Preso por layout:** M5A-01 |
| Toque duplo / emulação de mouse (M3-01) | ✅ Os botões disparam ao soltar, e só se o toque começou neles; a tela ignora a escolha no quadro de abertura; o "Continuar" fecha uma vez (`visible`); Dica avança uma por toque. Tablet confirmado (RESULTS) |
| Acessibilidade | Alvos: M5A-04. Ícone + cor ✅. Contraste ✅ (opções desativadas ficam cinza, permitido para controle inativo). Legibilidade ✅ com o conteúdo real |
| Textos fora do código | ✅ `ui.json` + `text_in_code` sem isenções novas |
| OFL e registro | Registro ✅; distribuição da licença: M5A-03 |
| Paridade cliente/servidor | ✅ 17 vetores verdes; fragilidade: M5A-07 |
| Documentação | Coerente: CONTENT_GUIDE (`done`/`not_done`, `start_challenge`, props, `ui.json`), TESTING §2, DialogueRunner e MapData. Os comentários "revistos no Módulo 5a" no verificador continuam (M5A-01) |

## O que bloqueia o quê

| Pendência | Bloqueia o início do 5b? | Bloqueia a tag `m-5a`? |
|---|---|---|
| M5A-01 Tela transborda / jogador preso | Não o planejamento; resolver antes dos widgets do 5b | **Sim** |
| Teste no iPhone (critérios 2, 3, FPS; medir com as barras do Safari, M5A-04) | Não | **Sim** (pendente do usuário) |
| M5A-02 `start_challenge` para tipo sem tela | Não | Não; corrigir no 5b (a lista de tipos muda ali) |
| M5A-03 OFL fora do pacote | Não | Não, mas corrigir **antes do próximo deploy público** |
| CI verde depois do push | — | **Sim** |
| M5A-05 a M5A-10 | Não | Não |

## Correções (Agente 2, 2026-12-22)
| Achado | Correção | Teste |
|---|---|---|
| M5A-01 (ALTO) | Enunciado, código e opções numa área com rolagem; barra fixa embaixo (mensagem rolável + Dica/Sair/Continuar sempre à vista); código lado a lado só se couber (≤ 32 colunas e ≤ 7 linhas), senão em cima; Esc e Voltar do Android fecham (`quit_on_go_back=false`) | `test_conteudo_no_limite_cabe_na_tela` (todo texto no limite do linter), `test_esc_fecha_o_desafio` |
| M5A-02 (MÉDIO) | O linter reprova `start_challenge` de tipo sem tela (`ChallengeService.SUPPORTED`, via preload) com `missing_challenge` | `test_start_challenge_so_para_tipo_com_tela` |
| M5A-03 (MÉDIO) | `include_filter` do export com `*.txt`: `OFL.txt` vai junto com a fonte no `.pck`/APK | conferido no pacote exportado |
| M5A-04 (BAIXO) | Botões com 40 px lógicos (≈ 58 pt sem barras; ≈ 47–49 pt com as barras do Safari) | medir no iPhone |
| M5A-05 (BAIXO) | `mark_wrong`/`mark_right` ignoram id desconhecido | `test_marcar_opcao_desconhecida_nao_quebra` |
| M5A-06 (BAIXO) | FPS só no build de debug ou no site com `?fps=1` | — |
| M5A-09 (BAIXO) | RegEx em cache (`static var`); botões antigos saem da árvore na hora (`remove_child`); Esc/Voltar (ver M5A-01) | — |
| M5A-07, M5A-08 | Adiados: contrato da resposta + `rev`/`content_version` no evento vão junto com o outbox (Módulo 7) e o servidor (8b) | — |

## Re-auditoria (2026-12-22)

> Auditor: Agente 3 (QA) · Escopo: `git diff c945610..55a6ecd` (commit `55a6ecd`).
> Método:
> - leitura integral do diff;
> - `tools/build-game.ps1 -SkipAndroid -SkipWeb`: verificador OK, **GUT 102/102 (680 asserts)**, `BUILD_GAME_OK`;
> - `index.pck` de 22:56 conferido: contém `assets/fonts/jetbrains_mono/OFL.txt` e os `License.txt` do Kenney, e nenhum `.txt` do GUT;
> - numa **cópia** no scratchpad (já apagada):
>   - capturas com `shot_challenge` em 1280×720 e 844×390, com o conteúdo real e com conteúdo no limite do verificador;
>   - os testes novos rodados contra versões com a correção **desfeita**, para ver se eles reprovam;
>   - verificador com `start_challenge` para lacunas.
>
> Somente leitura; só esta seção foi acrescentada.

### Veredito final

**APROVADO COM RESSALVAS.**

O ALTO (M5A-01) está **resolvido de fato**. Com todo o conteúdo no limite (enunciado 240, 4 opções de 80, código 12×60, dica 180, explicação 300), em 1280×720 e em 844×390:
- "Sair", "Dica" e "Continuar" ficam sempre à vista;
- o corpo rola, com barra de rolagem visível;
- o código grande vai para cima das opções.

O M5A-02 e o M5A-03 também estão corrigidos.

A re-auditoria encontrou três pontos novos, dois deles MÉDIOS:
- a barra de baixo, de altura fixa, **corta a dica real** do 2º desafio em telas 16:9 (M5A-R1);
- o teste de layout **não reprova o código antigo**, porque no modo headless a tela é quadrada (M5A-R2);
- o teste do M5A-02 passa mesmo sem a regra nova (M5A-R3, BAIXO).

**Tag `m-5a`: ainda bloqueada por:**
1. **M5A-R1** (texto da dica cortado no tablet e em 16:9, com o conteúdo real; ligado ao critério 3);
2. **teste no iPhone** (critérios 2 e 3 e FPS, pendente do usuário; medir os botões **no Safari com as barras**: pelo próprio cálculo do código, 40 × 320/270 ≈ 47,4 pt fica no limite);
3. CI verde depois do push.

O M5A-R2 deve ser corrigido junto, para o teste proteger o que diz proteger, mas sozinho não bloqueia.

### Status de cada achado

| Achado | Status | Evidência |
|---|---|---|
| M5A-01 (ALTO) | ✅ **Corrigido** | Capturas no limite: em 1280×720 e 844×390, "Continuar" visível depois do acerto; "Dica" e "Sair" visíveis depois do erro; enunciado, código e opções roláveis. Com o conteúdo real em 844×390, tudo cabe sem rolar. Esc fecha (`test_esc_fecha_o_desafio`). O teste de layout tem uma falha: M5A-R2 |
| M5A-02 (MÉDIO) | ✅ **Corrigido** | Na cópia, `house.json` com `start_challenge` para `py.tutorial.variavel.001` → `CONTENT LINT FAILED: [missing_challenge] ... (tipo fill_blanks), que ainda não tem tela no jogo`. O teste é fraco: M5A-R3 |
| M5A-03 (MÉDIO) | ✅ **Corrigido** | `OFL.txt` dentro do `index.pck`; `include_filter="*.json, *.txt"` não traz `.txt` indesejado (os do GUT ficam de fora pelo `exclude_filter`) |
| M5A-04 (BAIXO) | ⏳ A medir no iPhone | 40 px lógicos. O comentário do código estima 47–49 pt com as barras do Safari, ou seja, pode ficar abaixo de 48. Medir e, se preciso, 42–44 px |
| M5A-05 (BAIXO) | ✅ | `mark_wrong`/`mark_right` com id desconhecido não quebram (teste) |
| M5A-06 (BAIXO) | ✅ | FPS só com `OS.is_debug_build()` ou `?fps=1` no site; o export Web do CI é release |
| M5A-07, M5A-08 | ⏸ Adiados (Módulos 7/8b) | Aceito |
| M5A-09 (BAIXO) | ✅ | `RegEx` em cache; `remove_child` antes do `queue_free`; Esc/Voltar |
| M5A-10 | — | Informativo |

### Achados novos

#### M5A-R1 (MÉDIO) — A barra de altura fixa corta a dica real em telas 16:9 (e no tablet)
- **Onde:** `challenge_screen.gd`, `BAR_HEIGHT := 46`. A mensagem fica num `ScrollContainer` com essa altura fixa, seja qual for a tela.
- **Evidência:** captura em 1280×720 (480×270 lógicos), conteúdo **real**, `py.tutorial.print.001` depois do erro + Dica: com "Dica" e "Sair" na barra, a dica "Variáveis são trocadas pelo seu valor quando o código roda." quebra em 2 linhas. Somadas ao nome "Conselheiro Gabriel", a 2ª linha sai **cortada** na borda de baixo, e o corpo de cima fica com espaço vazio. Em 844×390 cabe, porque a linha é mais larga. O tablet tem 480 px lógicos de largura (480×300), então deve cortar do mesmo jeito. Uma explicação de 300 caracteres ocupa ~6 linhas numa caixa onde cabem ~2.
- **Impacto:** a dica do mentor e a explicação são o coração do RF-27. Dá para rolar a caixinha (há barra de rolagem), mas o texto fica cortado e a caixa é pequena para tocar e rolar. Não há estado preso.
- **Correção:**
  - a barra cresce conforme a mensagem (mínimo 46, máximo ~45% da altura, com rolagem só acima disso), com o corpo de cima rolando no espaço que sobra;
  - ou o nome do mentor vai na mesma linha da dica;
  - **teste:** com dica e explicação reais, a altura do conteúdo da mensagem ≤ a altura visível da caixa em 480×270.

#### M5A-R2 (MÉDIO) — O teste de layout passa com o código antigo: em headless a tela é 480×480
- **Onde:** `test_challenge_flow.gd`, `test_conteudo_no_limite_cabe_na_tela`, que usa `get_viewport().get_visible_rect()`.
- **Evidência:** em headless, a janela tem 64×64, e com `stretch/aspect="expand"` o retângulo visível é **480×480**:
  ```
  VISIBLE_RECT [P: (0.0, 0.0), S: (480.0, 480.0)] win (64, 64)
  ```
  Com o `challenge_screen.gd` **antigo** (`c945610`, acrescido só de um `show_challenge`), "Continuar" fica em y = 434–474, ainda dentro dos 480 px. O teste **passa** (`1/1 passed`), mas na tela real de 270 px o botão estava fora.
- **Correção:** no teste, fixar a resolução lógica, por exemplo `get_window().content_scale_size`/`size` para 480×270 (e também 480×300 e 427×270), ou comparar com `Rect2(0, 0, 480, 270)`. Conferir que ele reprova a versão `c945610`.

#### M5A-R3 (BAIXO) — O teste do M5A-02 não testa a regra nova
- **Onde:** `test_content_linter.gd`, `test_start_challenge_so_para_tipo_com_tela`. Ele troca só o `type` do desafio da fixture para `fill_blanks`, que continua com `options` e sem `code`/`tokens`. O desafio fica **inválido**, sai do índice, e `missing_challenge` aparece pela regra antiga ("não existe").
- **Evidência:** na cópia, removi o `elif ... _SERVICE.SUPPORTED ...` do linter e o teste **passou** (`1/1 passed`).
- **Correção:** usar um desafio `fill_blanks` **válido** (ex.: o de `test_lacunas_exigem_distrator`) e conferir a mensagem "ainda não tem tela", ou que o desafio continua válido no `lint_bundle`.

#### M5A-R4 (BAIXO) — O Voltar do Android não faz nada fora do desafio
- `config/quit_on_go_back=false` vale para o jogo inteiro, e só a `ChallengeScreen` trata `NOTIFICATION_WM_GO_BACK_REQUEST`. No mundo, ou com o diálogo aberto, o Voltar agora não faz nada. Antes, ele fechava o app.
- Não há estado preso e o Home funciona, mas foge do costume do Android. Sugestão: no mundo, sem tela aberta, `get_tree().quit()` (ou um "Sair do jogo?" no menu do Módulo 13); com o diálogo aberto, ignorar.
- Conferido sem regressão: Esc durante o diálogo, ou com a tela fechada, não faz nada (o `_input` só age com `visible`); o diálogo não usa `ui_cancel`.

#### M5A-R5 (BAIXO) — Comentários com acentuação corrompida em `challenge_screen.gd`
- 21 linhas de comentário com mojibake, por exemplo `## Tela de desafio (MÃ³dulo 5a)` e `# ... atrÃ¡s do texto`. Parece efeito de uma gravação com codificação errada.
- Nenhuma string visível ao jogador foi afetada: as strings do arquivo não têm acento.
- Corrigir a codificação do arquivo (UTF-8) e conferir o fluxo de edição que causou isso, para não atingir conteúdo JSON no futuro.

#### M5A-R6 (BAIXO, a confirmar no aparelho) — Rolagem por arrasto sobre os botões
- Agora o corpo rola, e as opções (botões) ocupam quase toda a área. Com conteúdo longo, conferir no tablet e no iPhone que **arrastar sobre uma opção** rola o corpo sem marcar a opção ao soltar.
- Se não rolar, há a barra de rolagem e o enunciado como área de arrasto. Mesmo assim, vale ajustar `scroll_deadzone` ou arrastar pela margem.
- Os experimentos headless não injetam toque na GUI. Pelo mesmo motivo, o M3-01 ficou "a confirmar no aparelho".

### O que bloqueia o quê (após a re-auditoria)

| Pendência | Bloqueia a tag `m-5a`? |
|---|---|
| M5A-R1 dica/explicação cortadas na barra fixa (16:9 e tablet) | **Sim** |
| Teste no iPhone (critérios 2 e 3, FPS; botões medidos no Safari com as barras) | **Sim** (usuário) |
| CI verde depois do push | **Sim** |
| M5A-R2 teste de layout em 480×480 | Não sozinho; corrigir junto com o M5A-R1 (é o teste que provaria a correção) |
| M5A-R3, M5A-R4, M5A-R5, M5A-R6 | Não (M5A-R6: observar no teste do aparelho) |
| M5A-07, M5A-08 | Não (Módulos 7/8b) |

## Correções da re-auditoria (Agente 2, 2026-12-22)
| Achado | Correção | Verificação |
|---|---|---|
| M5A-R1 (MÉDIO) | A barra de baixo cresce com a mensagem (mín. 46, teto `BAR_MAX_HEIGHT` 110 px; acima disso a mensagem rola) | `test_mensagem_de_duas_linhas_nao_corta` (fluxo real: erro → Dica, dica do 2º desafio em 2 linhas); **reprova** com o teto em 46. Tablet: dica de 2 linhas inteira |
| M5A-R2 (MÉDIO) | O teste de layout fixa a janela em 960×540 (área visível 480×270, conferida no próprio teste) | Mutação "corpo sem rolagem": o teste **reprova** (Sair/Continuar/Dica fora da tela) |
| M5A-R3 (BAIXO) | O teste usa um `fill_blanks` válido (conferido: 0 erros sem o `start_challenge`) e exige exatamente `["missing_challenge"]` | Mutação "sem a regra nova": o teste **reprova** |
| M5A-R4 (BAIXO) | `GameInput.handle_back()`: fecha o overlay aberto (grupo `back_handlers`) ou, sem nenhum, sai do jogo, como antes. O Android manda o Voltar como tecla e como aviso: o aviso que chega até 400 ms depois de um fechamento é ignorado (sem isso, o 1º Voltar fechava a tela **e** o app; visto no tablet) | `test_voltar_fecha_o_desafio`, `test_voltar_duplicado_nao_sai_do_jogo`. Tablet: Voltar no desafio fecha só a tela; no mundo, fecha o app |
| M5A-R5 (BAIXO) | Acentos dos comentários restaurados (UTF-8 sem BOM) | 0 ocorrências de "Ã"/"Â" |
| M5A-R6 (BAIXO) | — | Tablet: arrastar de uma opção para outra não marca nenhuma |
| M5A-04 (BAIXO) | Botões com 41 px (≈ 48,6 pt com as barras do Safari; ≈ 59 pt sem) | medir no iPhone |

GUT 105/105; build completo OK; `OFL.txt` no `index.pck`.

## Segunda re-auditoria (2026-12-22)

> Auditor: Agente 3 (QA) · Escopo: `git diff 55a6ecd..f9a663a` (commit `f9a663a`).
> Método:
> - leitura integral do diff;
> - `tools/build-game.ps1 -SkipAndroid -SkipWeb`: verificador OK, **GUT 105/105 (695 asserts)**, `BUILD_GAME_OK`;
> - numa **cópia** no scratchpad (já apagada):
>   - capturas com `shot_challenge` em 1280×720 com o conteúdo real;
>   - medição de `_fit_message`;
>   - tela reaberta depois de uma mensagem longa;
>   - um teste que chama `GameInput.handle_back()` sem nada aberto, rodado pelo `tools/ci-gut.sh`.
>
> Somente leitura; só esta seção foi acrescentada.

### Veredito final

**APROVADO COM RESSALVAS.**

R1, R2, R3 e R5 estão corrigidos. O R4 funciona no jogo, mas o modo como os testes o exercitam criou **um risco novo no CI** (M5A-S1, MÉDIO): se o `quit()` for chamado durante o GUT, a execução termina com **código 0** e a suíte sai **verde, mesmo com teste reprovado e o resto dos testes sem rodar**. Hoje isso não acontece (105/105 rodam), mas basta uma regressão no `_examine()`. Os outros pontos novos são BAIXOS.

- **Publicar (deploy da 0.5.0): liberado.** Nada pendente afeta o jogador. O site pode ir para o teste no iPhone (`?fps=1`).
- **Tag `m-5a`: ainda bloqueada por:**
  1. teste no iPhone: critérios 2 e 3, FPS, botões de 41 px medidos **no Safari com as barras**, arrastar sobre as opções;
  2. **M5A-S1** (integridade do CI; correção pequena);
  3. CI verde depois do push.

### Status

| Achado | Status | Evidência |
|---|---|---|
| M5A-R1 (MÉDIO) | ✅ **Corrigido** | Captura em 1280×720 (480×270), conteúdo real: a dica "Variáveis são trocadas pelo seu valor quando o código roda." aparece **inteira** (2 linhas + nome), com Dica e Sair. A explicação do 1º desafio (2 linhas) também cabe. `test_mensagem_de_duas_linhas_nao_corta` |
| M5A-R2 (MÉDIO) | ✅ **Corrigido** | O teste fixa a janela em 960×540 e **confere** a área visível de 270 px antes de medir. Isso responde ao ponto "testes que dependem do tamanho da janela": o teste falha alto se a premissa não valer. O tamanho anterior é restaurado no fim. As mutações relatadas pelo Desenvolvedor (teto 46, corpo sem rolagem, sem a regra) batem com a lógica dos testes |
| M5A-R3 (BAIXO) | ✅ **Corrigido** | `fill_blanks` válido: sem o `start_challenge` dá `[]`; com ele dá exatamente `["missing_challenge"]`. Sem a regra nova, o 2º assert reprova |
| M5A-R4 (BAIXO) | ✅ no jogo, com ressalvas (M5A-S1, M5A-S3) | `GameInput.handle_back()`: overlay aberto → fecha; fechado há < 400 ms → ignora; nenhum → `quit()`. A ordem tecla→aviso e a ordem aviso→tecla funcionam: no 2º caso, a tecla chega com a tela fechada e o `_input` ignora. **Web/desktop:** o Godot só manda `NOTIFICATION_WM_GO_BACK_REQUEST` no Android. No navegador e no PC, o Esc só fecha a tela (`_input`), e nada chama `quit()`. O debounce não tem efeito colateral ali |
| M5A-R5 (BAIXO) | ✅ | 0 ocorrências de mojibake em `challenge_screen.gd` |
| M5A-R6 | ✅ tablet (relato) · ⏳ iPhone | Arrastar sobre as opções não marca nenhuma (tablet) |
| M5A-04 | ⏳ iPhone | 41 px: 41 × 320/270 ≈ 48,6 pt com as barras. Medir |
| Custo de `_fit_message` | ✅ Desprezível | 10 000 chamadas em 3,1 ms (≈ 0,3 µs cada); só roda com a tela e a mensagem visíveis; só mexe no layout quando a altura muda |

### Achados novos

#### M5A-S1 (MÉDIO) — `quit()` dentro do GUT deixa o CI verde com teste reprovado
- **Onde:** `game_input.gd`, `handle_back()` chama `get_tree().quit()` quando não há overlay aberto. `test_voltar_fecha_o_desafio` e `test_voltar_duplicado_nao_sai_do_jogo` chamam a função real. `tools/ci-gut.sh` só confere o código de saída e os padrões de erro de script.
- **Evidência:** na cópia, criei `tests/unit/test_aa_quit.gd` com `GameInput.handle_back()` seguido de `assert_true(false)`:
  ```
  $ bash tools/ci-gut.sh "$GODOT" ; echo $?
  ... res://tests/unit/test_aa_quit.gd
  ... res://tests/unit/test_challenge_service.gd
  0
  ```
  O GUT para no meio, sem resumo, e o script devolve **0**. O teste reprovado e todos os seguintes não contam.
- **Quando acontece:** se `_examine()` deixar de abrir a tela, por exemplo por uma regressão no diálogo ou no conteúdo, `test_voltar_fecha_o_desafio` chama `quit()` e o CI fica verde em vez de vermelho. Em `test_voltar_duplicado...`, o mesmo vale se passar mais de 400 ms entre `close()` e `handle_back()` (hoje é o mesmo quadro).
- **Correção (as duas):**
  1. tornar a saída injetável, por exemplo `GameInput.quit_action: Callable = func(): get_tree().quit()`, e trocá-la nos testes por uma função que só registra a chamada; acrescentar o caso "nenhum overlay → pede para sair";
  2. defesa em profundidade: `ci-gut.sh` e o passo GUT do `build-game.ps1` passam a exigir a linha de resumo do GUT (ex.: `All tests passed`), para pegar qualquer saída antecipada.

#### M5A-S2 (BAIXO) — A barra não volta ao tamanho mínimo ao abrir o próximo desafio
- **Onde:** `show_challenge` esconde a mensagem, mas não zera `message_scroll.custom_minimum_size.y`, e `_process` só ajusta com a mensagem visível.
- **Evidência:** depois de uma mensagem longa (barra com 79 px), reabrir outro desafio mostra a barra com **79 px vazia**. Na cópia: `BAR ao reabrir (sem mensagem): 79.0`, em vez de 46. O corpo perde ~33 px.
- **Correção:** `message_scroll.custom_minimum_size.y = BAR_HEIGHT` em `show_challenge`.

#### M5A-S3 (BAIXO) — Voltar no mundo ou no diálogo sai do jogo e perde o progresso
- A caixa de diálogo não está no grupo `back_handlers`, então um Voltar no meio da conversa **fecha o app**. O mesmo acontece no mundo, que é o comportamento padrão do Android e da versão `c945610`.
- Até o save do Módulo 7, sair perde tudo o que está em memória: chave, portas e desafios concluídos.
- Sugestão: o diálogo entra no grupo (Voltar = pular/fechar a conversa), e no mundo um "Sair do jogo?" ou dois toques. Pode ficar para o Módulo 7/13, mas vale registrar.

### O que bloqueia o quê (após a segunda re-auditoria)

| Pendência | Bloqueia publicar? | Bloqueia a tag `m-5a`? |
|---|---|---|
| Teste no iPhone (critérios 2 e 3, FPS, 41 px no Safari com as barras, arrastar sobre as opções) | Não (é feito no site publicado) | **Sim** |
| M5A-S1 `quit()` no GUT → CI verde falso | Não | **Sim** (correção pequena; protege o CI) |
| CI verde depois do push | **Sim** | **Sim** |
| M5A-S2, M5A-S3 | Não | Não |
| M5A-07, M5A-08 | Não | Não (Módulos 7/8b) |

## Correções da segunda re-auditoria (Agente 2, 2026-12-22)
| Achado | Correção | Verificação |
|---|---|---|
| M5A-S1 (MÉDIO) | `GameInput.quit_game` (Callable) substituível; os testes de Voltar trocam por um contador. `ci-godot.sh` ganhou `REQUIRE_PATTERN`; `ci-gut.sh` e `build-game.ps1` exigem a linha `Passing Tests N` | `ci-gut.sh` normal: exit 0 (107 testes). Com um teste temporário que chama `get_tree().quit()`: **exit 1** ("saída sem a linha esperada"). `test_voltar_sem_overlay_sai_do_jogo` confere que o quit é chamado uma vez |
| M5A-S2 (BAIXO) | `show_challenge` volta a barra ao mínimo | `test_barra_volta_ao_minimo_ao_abrir_outro` |
| M5A-S3 (BAIXO) | **Aceito**: Voltar no diálogo e no mundo sai do app (padrão do Android e comportamento do M3). A perda do progresso em memória acaba com o save do Módulo 7; um "Sair do jogo?" pode entrar no M13 (pendência registrada) | — |

GUT 107/107; build completo OK.
