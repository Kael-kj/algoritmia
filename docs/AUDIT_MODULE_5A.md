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
