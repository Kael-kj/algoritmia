# Auditoria do Módulo 8b — Montar o programa: lógica

> Auditor: Agente 3 (QA) · Data: 2026-12-23
>
> Escopo:
> - `git diff b440ea4 8f5e8ba`;
> - `PLAN_MODULE_8B.md` (aprovado) e `RESULTS_MODULE_8B.md`.
>
> Método:
> - leitura integral de `program_sim.gd` e `program_widget.gd`;
> - leitura dos trechos novos de `program_validator.gd`, `content_linter.gd`, `pseudo_lang.gd`, `program_grid.gd` e `challenge_widget.gd`, do conteúdo e dos testes;
> - numa **cópia** no scratchpad (já apagada):
>   - GUT completo: **310/310**;
>   - 2 experimentos pela tela, com cliques de verdade em 960×540;
>   - **10 mutações próprias**, todas com o **vigia de memória** (`mut2.sh` adaptado: encerra o Godot da mutação acima de 2 GB). Nenhuma delas tira limite de passos nem de laço;
> - um Godot por vez, nunca em paralelo.
>
> Somente leitura; só este arquivo foi criado. `git status` limpo, exceto por este relatório.

## Veredito

**APROVADO COM RESSALVAS.**

**Simulador:**
- está correto e **sempre termina**: cada teste de condição conta passo; o `enquanto` vazio para em 500; o `repita` é limitado pela profundidade (4) e pelo tamanho (60 blocos);
- `check_cond` recusa tudo fora da gramática do plano: 3 partes, `não` duplo, `não` em volta de `e`/`ou`, campos a mais, sensor ou variável não liberados;
- o `expect` e os vários cenários fazem o que o plano pede.

**Tela:**
- inserção no corpo, no senão e depois do `fim` funciona;
- o painel de condição tem Voltar que desfaz;
- durante o painel, Apagar, Condição, senão, Mapa e a paleta ficam desativados;
- o sim/não e as variáveis aparecem.

**Testes:** 9 das minhas 10 mutações reprovam, mais as 27 do RESULTS. A décima é equivalente.

Não há CRÍTICO nem ALTO. Há dois MÉDIOS:
- **M8B-01:** o Voltar do Android ou o Esc **com o painel de condição aberto fecha o desafio inteiro**, e o programa montado se perde.
- **M8B-02** (anterior a este módulo, do Módulo 7): a conclusão de um desafio só é salva quando o desafio é **fechado**.

**Publicar: liberado** depois do CI verde. Recomendo corrigir o M8B-02 antes (ver ponto b).

**Tag `m-8b`: bloqueada** por:
1. M8B-01;
2. teste no iPhone (pendente do usuário);
3. reinstalar a **versão final** no tablet: as 3 correções do tablet só foram vistas por captura;
4. CI verde.

## Critérios do plano

| # | Critério | Avaliação | Evidência / comentário |
|---|---|---|---|
| 1 | Testes verdes e mutações reprovando | ✅ | 310/310; 27 do RESULTS + 9 das minhas 10 (a outra é equivalente) |
| 2 | Vetores, 2 soluções por desafio | ✅ | 99 vetores (+21), duas aceitas para cada desafio novo |
| 3 | Laços sem fim, inclusive o vazio, encerrados com aviso | ✅ | `_tick` antes de cada teste; `test_laco_sem_fim_avisa`; mensagem com `%d` de `MAX_STEPS` |
| 4 | Programa que só funciona num cenário é recusado | ✅ | `run_all` devolve o primeiro cenário que falha; a mensagem diz o mapa |
| 5 | Solução verificada em todos os cenários | ✅ | `_check_program` roda `run_all` com `sensors`/`variables` |
| 6 | 48 pt, 60 FPS, painel só com toques | ✅ tablet (versão anterior) · ⏳ iPhone | Botões compactos de 37 px ≈ 48 pt no pior caso medido. 60 FPS no tablet. Painel montado só com toques no tablet |

## Pontos pedidos

### (a) Pior caso de layout rola ~10 px em 270
**Concordo em documentar no guia, sem regra no verificador.**
- Uma regra no verificador teria de estimar o layout (largura do enunciado com a fonte, quebras), o que é frágil.
- O teste `test_pior_caso_cabe_em_480x270` segura a regressão do jeito certo: grade e botões à vista e nada coberto.
- Sugestão (BAIXO, M8B-05): o verificador avisar (sem reprovar) quando o desafio junta grade 8×6, paleta em 2 linhas e enunciado longo. Fica para quando o conteúdo real chegar (Módulos 11–13).

### (b) Conclusão salva só no Continuar (achado do Módulo 7)
**Deve entrar já, como correção pequena e separada, antes da próxima publicação.** É o M8B-02.
- É perda de progresso real, vista no tablet. No celular, fechar o app na tela de acerto é comum.
- Este módulo acrescenta 3 desafios.
- O `World` **não ouve** `ChallengeService.challenge_completed`, apesar do comentário em `challenge_service.gd:3` dizer que ouve.
- O `save_now()` recusa salvar com a tela de desafio aberta (guarda do M7-01). Por isso não basta ligar o sinal ao `save_now`: falta uma variante que aceite a tela de desafio aberta quando o herói está parado. Os testes N3b do M7 precisam ser ajustados de acordo.
- Vale também salvar em `NOTIFICATION_APPLICATION_PAUSED`/`FOCUS_OUT` quando for seguro.
- Eu deixei passar isso na auditoria do Módulo 7.

### (c) As 3 mudanças de layout
**Aceitas. As três são melhores que o plano em 480 px.**
- **senão na barra:** age na linha escolhida, como o Condição, e não cobre o texto de condições longas. Fica marcado ("selected") quando o `se` escolhido tem senão, e é desativado nas outras linhas.
- **Paleta blocos em cima, ações embaixo:** com Mapa, Condição e senão, as ações já enchem uma linha. Separar "o que entra no programa" de "o que age nele" é mais claro para a criança.
- **sim/não embaixo da grade, com a linha verde ou vermelha:** a cor da linha diz o resultado no lugar certo; o texto embaixo é o reforço sem cor (RNF-12). A linha de estado reservada evita o pulo visto no tablet.

### (d) Os testes de toque cobrem M8A-R1 e M8A-R2?
**Sim.**
- **M8A-R1:** `test_arrasto_com_dois_dedos_nao_comeca` usa dedos de verdade (`Input.parse_input_event`): o dedo 1 na tela e o dedo 0 arrastando da paleta. Confere que nenhum arrasto começa e que nada entra. Minha mutação V13 (tirar `_multi_touch` do `_drag_block`) **reprova**.
- **M8A-R2:** `test_perder_o_foco_zera_os_dedos` deixa um dedo "perdido" com toques reais e manda as 3 notificações. O toque seguinte de um dedo vale. Minha V14 (não zerar) **reprova**.
  - A notificação é chamada direto no widget, não por uma perda de foco real. Isso é aceitável, porque `APPLICATION_FOCUS_OUT` e `APPLICATION_PAUSED` são propagadas pela árvore toda.

## Achados

### CRÍTICO
Nenhum.

### ALTO
Nenhum.

### MÉDIO

#### M8B-01 — Voltar do Android ou Esc com o painel de condição aberto fecha o desafio e perde o programa
- **Experimento X2:** abrir o desafio das moedas, tocar `enquanto` (o painel abre) e mandar `ui_cancel`. Resultado: **a tela de desafio fecha**, com o painel ainda "editando".
- O `ChallengeScreen._input` e o `back()` fecham o desafio sem perguntar ao widget.
- O painel tem um botão **Voltar** que desfaz e fecha só o painel. No Android, o Voltar do sistema é o gesto natural para isso, e o aluno perde todo o programa montado.
- **Correção:** um método no widget, por exemplo `handle_back() -> bool`, consultado pela tela antes de fechar. No `ProgramWidget`, com o painel aberto, chama `cancel_condition()` e devolve `true`.
- **Teste:** `ui_cancel` e `GameInput.handle_back()` com o painel aberto. O painel fecha com a condição desfeita e a tela continua aberta.

#### M8B-02 — A conclusão do desafio só é salva ao fechar o desafio (anterior: Módulo 7)
Ver o ponto (b). É perda de progresso se o app for fechado na tela de acerto.

### BAIXO
- **M8B-03 — A tela deixa aninhar além do limite e a mensagem não explica.**
  - Experimento X1: 5 `enquanto` um dentro do outro, pela tela. O Rodar fica ativo, o `check_program` diz "blocos aninhados demais" e o aluno vê só "Esse programa não dá para rodar."
  - O mesmo vale para mais de 60 blocos.
  - Sugestão: não inserir além de `MAX_DEPTH`/`MAX_NODES` (o botão da paleta desativado na linha escolhida), ou uma mensagem própria (`prog_too_deep`).
  - Fica mais provável com os procedimentos do 8c.
- **M8B-04 — Desafio com um só sensor permite "frente livre ou frente livre"** (declarado). Inofensivo. Sugestão: com uma só opção de parte, o botão e/ou fica sem efeito.
- **M8B-05 — Pior caso de layout** (ponto a): aviso opcional no verificador no futuro.
- **M8B-06 — A versão final não foi instalada no tablet.** As 3 correções vistas no tablet (pulo da tela, senão com aparência de ativo, senão ligado escolhido) foram conferidas por captura e por teste, não no aparelho. Reinstalar antes da tag. Lembrete da preferência do usuário: avisar antes de instalar o APK.
- **M8B-07 — Comentário desatualizado** em `challenge_service.gd:3` ("O mundo ouve `challenge_completed` e salva o jogo"). Corrigir junto com o M8B-02.

## Mutações (auditoria, com o vigia de memória)

| # | Mutação | Resultado |
|---|---|---|
| V6 | `count_blocks` ignora o senão | reprova |
| V11 | Atribuição sem a opção −1 | reprova |
| V12 | `ha_chave` olha as chaves do cenário (não as que sobraram) | reprova |
| V13 | Arrasto da paleta sem a guarda de 2 dedos (M8A-R1) | reprova |
| V14 | Foco perdido não zera os dedos (M8A-R2) | reprova |
| V15 | `expect` sem o limite de 99 | reprova |
| V16 | `ou` avaliado como `e` | reprova |
| V17 | Painel não esconde a grade | reprova (7) |
| V18 | Linha de estado vazia sem o espaço reservado | sobrevive: **mutação equivalente** (um `Label` vazio já tem a altura de uma linha); não é falha de teste |

O incidente da S9 foi tratado com o cuidado certo: há vigia de memória e o TESTING.md está atualizado. Nenhuma das minhas mutações mexe em limites de passos ou de laço.

## O que bloqueia o quê

| Pendência | Bloqueia publicar? | Bloqueia a tag `m-8b`? |
|---|---|---|
| M8B-01 Voltar com o painel aberto | Não | **Sim** |
| M8B-02 conclusão salva só no Continuar (M7) | Não, mas recomendo corrigir antes | **Sim** (recomendado; correção pequena e separada) |
| Reinstalar a versão final no tablet (M8B-06) | Não | **Sim** |
| Teste no iPhone | Não (é feito no site publicado) | **Sim** (usuário) |
| CI verde depois do push | **Sim** | **Sim** |
| M8B-03 a M8B-05, M8B-07 | Não | Não |

---

## Re-auditoria — 2026-12-23

> Escopo:
> - `git diff 8f5e8ba 3f0b653`, com os commits 50fc7c8 (M8B-01, M8B-03, M8B-07) e 3f0b653 (M8B-02);
> - `RESULTS_MODULE_8B.md` §5.
>
> Método:
> - leitura do diff inteiro e dos pontos ligados: `GameInput.handle_back`/`just_closed`, `ChallengeService.complete`, `SaveManager.save_game`, `check_program`;
> - numa cópia (já apagada):
>   - GUT completo: **318/318**;
>   - **8 mutações próprias**, todas com o vigia de memória e um Godot por vez. Nenhuma mexe em limite de passos ou de laço.

### Veredito da re-auditoria

**APROVADO.**
- M8B-01, M8B-02, M8B-03 e M8B-07 estão corrigidos e testados.
- Não sobra MÉDIO nem acima.
- Há um BAIXO novo (M8B-08), que não bloqueia.

| Achado | Situação | Evidência |
|---|---|---|
| M8B-01 Voltar com o painel aberto | ✅ Corrigido | `handle_back()` no widget; `_on_back()` é usado pela tecla e pelo `back()`. O debounce de `BACK_DEBOUNCE_MSEC` engole o par tecla + aviso do sistema. O teste cobre as duas ordens e depois um Voltar novo, que fecha. R4 (sem debounce) e R5 (fecha o painel sem desfazer) reprovam |
| M8B-02 Conclusão salva só no Continuar | ✅ Corrigido | Conectado ao `challenge_completed` (emitido depois de `mark_done`, então o save já leva `done.<id>`). Também em `PAUSED`/`FOCUS_OUT`/`WM_CLOSE_REQUEST`. A trava do M7-01 continua sem `allow_challenge`. R1, R2, R3 e R8 reprovam |
| M8B-03 Grande demais com mensagem genérica | ✅ Corrigido | `too_big` usa as mesmas regras do `check_program` (profundidade começa em 1, limite > 4; tamanho conta corpo, então e senão); programa malformado continua genérico. R7 (`>=`) reprova |
| M8B-07 Comentário do ChallengeService | ✅ Corrigido | — |
| M8B-04, M8B-05 | Abertos (BAIXO) | Sem mudança, conforme combinado |
| M8B-06 Reinstalar no tablet | ⏳ Pendente | O coordenador faz depois do veredito, avisando o usuário antes do `adb install` |

### Mutações da re-auditoria

| # | Mutação | Resultado |
|---|---|---|
| R1 | Tirar `FOCUS_OUT` da lista de notificações | reprova |
| R2 | Conclusão chama `save_now()` sem `allow_challenge` | reprova |
| R3 | `save_now` deixa de recusar com o diálogo aberto | reprova (2) |
| R4 | `_on_back` sem o debounce | reprova |
| R5 | `handle_back` chama `close_condition` (não desfaz) | reprova |
| R6 | `_depth` ignora o `else` | **sobrevive** → M8B-08 |
| R7 | `too_big` com `>=` em vez de `>` | reprova |
| R8 | Desafio aberto nunca recusa (sem `allow_challenge`) | reprova |

### Achado novo

- **M8B-08 (BAIXO) — Nenhum teste cobre a profundidade pelo `senão`.**
  - `test_grande_demais` testa a profundidade só com `enquanto` aninhado; o `senão` só aparece no teste de tamanho.
  - Se `_depth` deixar de olhar o `else`, nenhum teste reprova, e um `se` aninhado 5 níveis pelo senão volta a mostrar a mensagem genérica. O código atual está certo.
  - Sugestão: uma linha a mais no teste, com `_se(FREE, [], deep)` passando o limite.

### Pontos pedidos

**(1) Salvar em `APPLICATION_FOCUS_OUT`: aceitável. Recomendo manter.**
- O teste do iPhone é feito **no site** (Web/Safari). No Web, a perda de foco é o aviso mais confiável de que o aluno trocou de aba ou de app. `PAUSED` no Web não é garantido em todas as versões, e o Safari no iOS pode descartar a aba sem aviso depois disso.
- O custo é pequeno: um JSON de poucos KB, escrito em temp, conferido e renomeado (`SaveManager.save_game`). Um alt-tab no desktop é raro e barato.
- As travas de `save_now` continuam valendo: passo, diálogo, transição e somente leitura.
- Efeito colateral aceitável: cada save gira o `.bak`, então ele fica quase igual ao principal. Ele continua servindo para recuperar um principal corrompido, porque cada escrita é conferida antes do rename. Vale saber disso caso um dia o backup sirva para "voltar no tempo", o que ele não faz.

**(2) `save_now(true)` com a tela de acerto aberta: não achei risco de estado inconsistente.**
- `ChallengeService.complete` chama `GameState.mark_done` **antes** de emitir o sinal, então a flag já está no save.
- O `_on_challenge_closed` não muda estado do mundo depois do acerto: só reativa controles e salva de novo. Por isso o save do acerto e o do fechamento são equivalentes. Nada fica "meio aplicado" ao recarregar: o aluno volta parado diante da pedra, com o desafio feito.
- O save só guarda mapa, célula, direção, flags e tempo. Nenhum estado do widget vai para o arquivo, então o programa a meio, no `FOCUS_OUT` com o desafio aberto e sem acerto, só se perde, como antes.
- O sinal está ligado a um nó (`World`), e o Godot desconecta sozinho quando o nó é liberado. Ao voltar ao título e começar de novo, não sobra conexão velha.
- Um ponto de atenção para o futuro, não é achado: se algum módulo der um efeito **no fechamento** do desafio (abrir uma porta, entregar um item, mover o herói), esse efeito precisa ser derivado da flag `done.<id>` ou acontecer no sinal de conclusão. Senão, o save do acerto fica sem ele. Vale anotar no ARCHITECTURE.

### O que bloqueia o quê (atualizado)

| Pendência | Bloqueia publicar? | Bloqueia a tag `m-8b`? |
|---|---|---|
| CI verde depois do push | **Sim** | **Sim** |
| Reinstalar a versão final no tablet (M8B-06), avisando antes | Não | **Sim** |
| Teste no iPhone | Não (é feito no site publicado) | **Sim** (usuário) |
| M8B-04, M8B-05, M8B-08 | Não | Não |
