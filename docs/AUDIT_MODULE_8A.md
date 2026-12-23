# Auditoria do Módulo 8a — Montar o programa (base)

> Auditor: Agente 3 (QA) · Data: 2026-12-23
>
> Escopo:
> - `git show 355a54d`;
> - `PLAN_MODULE_8A.md` (aprovado: virar relativo, 2 desafios de exemplo);
> - `RESULTS_MODULE_8A.md`, com os desvios declarados;
> - `CONTENT_GUIDE` §4.6.
>
> Método:
> - leitura integral de `program_sim.gd`, `program_validator.gd` e `program_widget.gd`;
> - leitura dos trechos novos da `ChallengeScreen`, do verificador (`_check_program` e M5C-R1 em `_code`), do conteúdo e dos testes;
> - GUT na cópia: **274/274**;
> - numa **cópia** no scratchpad (já apagada):
>   - **6 experimentos de toque** pelo caminho real: `Input.parse_input_event` com `InputEventScreenTouch`/`ScreenDrag` e o mouse emulado, janela em 960×540;
>   - **10 mutações próprias** contra o GUT inteiro.
>
> Somente leitura; só este arquivo foi criado. `git status` limpo, exceto por este relatório.

## Veredito

**APROVADO (com ressalvas).**

**Simulador e validador:**
- puros, pequenos e de acordo com o plano e o guia;
- o verificador **roda** a solução, então nunca sai um desafio impossível;
- o limite de 200 passos encerra o laço.

**Tela:**
- inserção por toque e por arrasto da paleta, `repita` com corpo e `fim` e Apagar funcionam e têm testes;
- os testes de clique de verdade são uma prova válida (ponto 2).

**Os 2 blocos fantasmas do tablet (ponto 3) têm uma explicação reproduzível:**
- **um segundo dedo** apoiado ou tocando a paleta insere um bloco;
- isso vale também enquanto o primeiro dedo segura outro bloco ou rola a lista do programa;
- a guarda `tap_allowed()` não olha para outros dedos (M8A-01, **MÉDIO**).

Não há CRÍTICO nem ALTO.

**Publicar: liberado** depois do CI verde. O efeito do M8A-01 se desfaz com Apagar, e o teste no iPhone depende da publicação.

**Tag `m-8a`: bloqueada** por:
1. **M8A-01** (ignorar o toque de um segundo dedo na paleta e nas linhas, com teste);
2. teste no iPhone (critérios 5 e 7), pendente do usuário;
3. CI verde.

## Critérios do plano

| # | Critério | Avaliação | Evidência / comentário |
|---|---|---|---|
| 1 | Testes verdes e mutações reprovando | ✅ com ressalva | 274/274. As 10 mutações do RESULTS e 7 das minhas 10 reprovam. Sobrevivem P3, P7 e P12 (M8A-03) |
| 2 | Vetores certos e errados | ✅ | 27 novos (78 no total), com duas soluções aceitas por desafio e programas malformados |
| 3 | Programa que não termina é encerrado | ✅ | 200 passos exatos valem, 201 não (P10 reprova). Mensagem `prog_too_many` |
| 4 | Duas soluções diferentes aceitas | ✅ | `test_duas_solucoes_diferentes_concluem` e vetores. No corredor, `repita 3 [andar, pegar]` + `repita 2 [andar]` também cabe em 5 blocos |
| 5 | Arrastar no iPhone sem a página rolar nem dar zoom | ⏳ iPhone | Arrastar da paleta existe e está testado pela janela; reordenar ficou de fora (ponto 1) |
| 6 | Todo `build_program` tem solução verificada | ✅ | `_check_program` roda `run_all`; P9 e a mutação 8 do RESULTS reprovam |
| 7 | 48 pt e 60 FPS | ✅ tablet · ⏳ iPhone | `test_cabe_na_tela_e_nada_cobre_os_botoes` em 480×270; 60 FPS no tablet |

## Pontos pedidos

### 1. Reordenar arrastando ficou de fora
**Aceitável.**
- O critério 4 do roteiro (5 do plano) é "arrastar sem a página rolar nem dar zoom". Isso se prova com o arrasto da paleta, que usa o mesmo mecanismo (`set_drag_forwarding`) e o mesmo `touch-action` do 5b.
- Reordenar é conveniência: apagar e inserir de novo resolve.
- O motivo do desvio está certo. A lista que rola com o dedo disputaria o gesto (M5B-03), e a solução conhecida (segurar para arrastar) pode entrar no 8b.
- Recomendo registrar a decisão no `ROADMAP` ou no `PLAN_MODULE_8B` e confirmar com o usuário depois do teste no iPhone.

### 2. Esconder a camada do GUT (layer 128) nos cliques de verdade
**Válido.**
- A camada é do GUT, não do jogo: no app ela não existe. Escondê-la deixa os eventos sintéticos chegarem aos mesmos controles que o dedo atingiria.
- O que poderia invalidar a prova seria algo **do jogo** cobrindo os botões, e isso tem teste próprio (`test_cabe_na_tela_e_nada_cobre_os_botoes`, com o `_blockers` do Módulo 7).
- Os eventos passam pela janela com escala 2× (`push_input`), como no app.
- Ressalva BAIXA (M8A-04): se o GUT renomear a camada, `find_child("GutLayer")` devolve `null` e o teste segue com a camada por cima. O teste provavelmente reprovaria (os cliques não chegariam), mas é melhor um `assert_not_null(_gut_layer)`.

### 3. Os 2 blocos que apareceram no tablet
**Reproduzido: um segundo dedo dispara botões.** No Godot 4.8, o `BaseButton` responde ao toque de qualquer índice. O mouse emulado é só do primeiro dedo. A guarda `tap_allowed()` só conhece o arrasto e o gesto de rolar.

| Experimento (caminho real, eventos de toque com mouse emulado) | Resultado |
|---|---|
| X1: um toque em `virar →` | 1 bloco (sem duplicar pelo mouse emulado) ✅ |
| X2: dedo 0 segura `andar`; dedo 1 toca `virar ←`; solta os dois | **2 blocos**: `virar à esquerda` (ao soltar o dedo 1) e `andar` (ao soltar o dedo 0) |
| X3: arrasta `virar →` e solta em cima de `virar ←` | nada (o arrasto cancela o toque; a paleta não aceita soltar) ✅ |
| X4: toque na paleta logo depois de soltar um arrasto | ignorado até 150 ms; depois, normal ✅ |
| X5: dedo 0 **rolando** a lista do programa; dedo 1 toca `virar ←` | **bloco inserido** no meio do gesto de rolar |
| X6: toque que escorrega ~6 px lógicos | nada: vira um arrasto que é solto na própria paleta. O toque se perde em silêncio |

- **Explicação provável para o tablet:**
  - a mão apoiada na borda de baixo, onde fica a paleta, ou um segundo dedo durante um arrasto ou uma rolagem;
  - `virar ←` e `virar →` são vizinhos na paleta, o que bate com os dois blocos que apareceram.
- **Os outros caminhos que você citou não explicam:**
  - `pressed` depois de um arrasto: o `BaseButton` cancela o toque no `DRAG_BEGIN` (X3);
  - soltar na paleta não insere (X3);
  - o `await` do `_show_selected` só rola a lista.

### 4. Regras do simulador e do verificador × plano e guia §4.6
**Batem.**
- Grade até 8×6, legenda, um herói, no máximo uma bandeira, objetivo tirado da grade.
- `repita` de 2 a 9, até 4 níveis, 60 blocos; `max_blocks` conta 1 + corpo.
- Bater numa árvore ou na borda para; pegar sem chave para; 200 passos.
- Com G, precisa terminar na bandeira; com K, pegar todas.
- Só em `logica`, de 1 a 4 cenários, `solution` rodada.
- Pequenas diferenças: M8A-05.

### 5. Textos, acessibilidade, LGPD e segurança
- **Textos no código:**
  - `virar ←`/`virar →` e `block_text`/`end_text` estão marcados como "texto técnico". São palavras da linguagem (pseudocódigo), e a exceção é razoável.
  - Os 12 `prog_*` estão em `ui.json` e são exigidos pelo verificador.
- **Alvos de toque:** botões de 41 px lógicos, ≈ 53 pt no pior caso medido (×1,30). O teste de layout confere.
- **Linha acesa:** usa o estado `right` do `mark` (fundo `darkened(0.7)`), já coberto pelo teste de contraste AA do 5c para todas as cores do realce. O ✓ é tirado durante a animação.
- **LGPD e segurança:**
  - nenhum dado pessoal;
  - a resposta é só o programa;
  - entrada malformada é recusada por `check_program` (tipos, campos estranhos, profundidade e tamanho limitados), sem recursão sem fim;
  - laços vazios (`repita 9` sem corpo, aninhados) terminam, porque a profundidade é limitada.

## Achados

### CRÍTICO
Nenhum.

### ALTO
Nenhum.

### MÉDIO

#### M8A-01 — Um segundo dedo insere blocos (paleta) e mexe nas linhas mesmo durante arrasto ou rolagem
- **Evidência:** experimentos X2 e X5 acima.
- **Por que é MÉDIO:**
  - no montar o programa, um toque a mais **muda a resposta do aluno** sem ele perceber;
  - no celular, a mão apoiada ou o polegar perto da paleta (fixa embaixo) é comum;
  - foi o que apareceu no tablet;
  - o mesmo vale para as linhas: um 2º dedo escolhe uma linha, e o próximo bloco entra no lugar errado.
- **Correção sugerida:**
  - contar os toques ativos e, com mais de um dedo na tela, fazer `tap_allowed()` devolver `false`;
  - por exemplo, um `_input` no `ChallengeWidget` ou na tela que guarda os índices de `InputEventScreenTouch` pressionados;
  - ou ignorar todo toque que não seja o índice do mouse emulado.
- **Testes:**
  - X2 e X5 como testes de integração (eventos de toque pela janela), esperando nenhum bloco a mais;
  - um 2º dedo numa linha não muda a escolha.

### BAIXO
- **M8A-02 — Toque que escorrega vira arrasto perdido.**
  - Um toque na paleta que escorrega alguns pixels passa do limite de arrasto do Godot. Vira um arrasto que termina na própria paleta, e nada acontece, sem aviso (X6).
  - No celular, um toque "sujo" de criança pode se perder.
  - Sugestão:
    - soltar o arrasto em cima da paleta ou da grade conta como toque no bloco de origem (insere);
    - ou só começar o arrasto da paleta depois de um movimento maior.
- **M8A-03 — Três mutações sobrevivem.**
  - **P3:** tirar `tap_allowed()` da paleta: 274/274. Hoje nada prova que o toque logo depois de um arrasto, ou durante a rolagem, não insere. Entra junto com o teste do M8A-01.
  - **P12:** Rodar durante a animação **não pula** (`grid.skip()` removido): 274/274. O plano promete "um toque em Rodar de novo pula para o fim"; falta o teste.
  - **P7:** inverter a ordem dos motivos "faltou chave" e "não chegou à bandeira": 274/274. Escolha de texto, sem efeito no certo ou errado; vale um teste com os dois faltando.
- **M8A-04 — `assert_not_null(_gut_layer)`** no `before_each` do `test_program_widget` (ponto 2).
- **M8A-05 — Pequenas diferenças de texto e regra.**
  - `prog_bump` diz "bateu numa **árvore**" também quando o herói sai pela borda da grade. Os 2 desafios têm árvores em toda a borda, mas o guia permite grade sem borda.
  - `prog_too_many` traz "200" escrito no texto. Se `MAX_STEPS` mudar, a mensagem mente; melhor `%d` com o valor da constante.
  - O guia diz que `build_program` usa `"ranked": false`, mas o verificador deixou de exigir isso (o `command_sequence` exigia). Hoje não há ranking (ADR-018), então só a frase do guia está mais forte que a regra.

## Mutações (auditoria)

| # | Mutação | Resultado |
|---|---|---|
| P1 | `fim` escolhido insere dentro do corpo | reprova (`test_repita_corpo_fim_e_numero`) |
| P3 | Paleta sem `tap_allowed()` | **sobrevive** (M8A-03) |
| P4 | Virar esquerda ↔ direita trocados | reprova (18 testes) |
| P6 | Só o primeiro cenário conta | reprova (2) |
| P7 | Ordem dos motivos chave × bandeira | **sobrevive** (M8A-03) |
| P8 | Borda da grade livre | reprova (`test_sair_da_grade_e_bater`) |
| P9 | `build_program` aceito fora de lógica | reprova |
| P10 | Limite em 201 passos | reprova (`test_limite_de_passos_encerra_o_programa`) |
| P11 | Apagar o `fim` não apaga o repita | reprova (`test_apagar`) |
| P12 | Rodar durante a animação não pula | **sobrevive** (M8A-03) |

## O que bloqueia o quê

| Pendência | Bloqueia publicar? | Bloqueia a tag `m-8a`? |
|---|---|---|
| M8A-01 segundo dedo | Não (se desfaz com Apagar; o teste no iPhone depende de publicar) | **Sim** |
| Teste no iPhone (arrastar sem rolar/zoom, 48 pt, 60 FPS, observar M8A-01/02) | Não | **Sim** (usuário) |
| CI verde depois do push | **Sim** | **Sim** |
| M8A-02 a M8A-05 | Não | Não (M8A-03 P3 junto com o M8A-01) |

## Re-auditoria (2026-12-23)

> Escopo: `git show ab5912b`.
>
> Método:
> - leitura das correções em `challenge_widget.gd` e `program_widget.gd`, do `ui.json`, do verificador e dos testes novos;
> - GUT numa cópia no scratchpad (já apagada): **280/280**;
> - experimentos com a janela em **1920×1200 (escala 4, como o tablet; 480×300 lógicos)**, com toques reais (`Input.parse_input_event`, mouse emulado do 1º dedo);
> - 3 mutações próprias.
>
> Somente leitura; só esta seção foi acrescentada.

| Achado | Situação | Evidência |
|---|---|---|
| M8A-01 | ✅ | Ver o detalhamento abaixo da tabela |
| M8A-02 | ✅ | Ver o detalhamento abaixo da tabela |
| M8A-03 | ✅ | Testes novos para P3, P7 e P12 (o coordenador reporta as 3 mutações reprovando) |
| M8A-04 | ✅ | `assert_not_null(_gut_layer)` |
| M8A-05 | ✅ | `prog_bump` cita árvore ou borda; `prog_too_many` usa `%d` com `ProgramSim.MAX_STEPS`; verificador exige `ranked: false` |

**Detalhamento do M8A-01:**
- **Escala 4:**
  - dois dedos (segurar `andar` + tocar `virar ←`) → **nada** entra;
  - um dedo sozinho volta a valer;
  - arrastar da paleta até a linha 0 → insere ali;
  - tocar uma linha → escolhe.
- **Outro tipo (múltipla escolha)**, toque de um dedo → 1 `pressed`, resposta marcada. A regra pela base não quebrou os outros widgets; a bateria inteira (5a, 5b, 5c, 7) continua verde.
- **Mutações:**
  - "sem `_multi_touch` no `tap_allowed`" → reprova `test_segundo_dedo_nao_insere`;
  - **Q3, "a paleta arrasta com 2 dedos"** (sem a guarda em `_drag_block`) → **sobrevive** (observação M8A-R1).

**Detalhamento do M8A-02:**
- **Escala 4:** um toque que escorrega 16 px lógicos vira arrasto e, solto no próprio botão, insere **um** bloco (sem duplicar pelo `pressed`).
- **`_pointer`:**
  - ficou em `(331.5, 225.5)` para um centro de `(315.5, 225.5)` + 16 px, ou seja, **nas coordenadas da tela do jogo**, não nas da janela;
  - isso confirma que o `event.position` em `_input` já chega transformado pelo stretch (o mesmo que o Módulo 6 mostrou com 2×);
  - `get_global_rect()` do botão está no mesmo espaço, porque a `ChallengeScreen` é um `CanvasLayer` sem deslocamento nem escala.
- **Mutação:** "sem inserir no fim do arrasto" → reprova `test_toque_que_escorrega_vale_como_toque`.

### Observações (BAIXO, sem bloquear)
- **M8A-R1 — Q3 sem teste.**
  - Com dois dedos, o `_drag_block` já recusa começar o arrasto, mas nenhum teste prova.
  - Se a guarda sumir, um 2º dedo poderia arrastar e soltar um bloco numa linha.
  - Sugestão: no `test_segundo_dedo_nao_insere`, o dedo 1 escorrega a partir da paleta até uma linha e nada entra.
- **M8A-R2 — Um toque perdido trava os toques do widget.**
  - `_touches` só esvazia com o soltar de cada dedo.
  - Se o soltar de um dedo nunca chegar ao widget, todo toque seguinte conta como 2º dedo, e nenhum botão daquele desafio responde até ele ser reaberto.
  - Isso aconteceria se algum `_input` acima o consumisse, ou numa plataforma que não manda o cancelamento.
  - Hoje nenhum nó visível durante o desafio consome `InputEventScreenTouch`, e Android, iOS e Web mandam o cancelamento ao perder o foco. Não reproduzi.
  - Proteção barata: limpar `_touches` em `NOTIFICATION_APPLICATION_FOCUS_OUT`/`WM_WINDOW_FOCUS_OUT` (como no D-pad, M6-05), ou ignorar índices "velhos" quando chega um toque novo com o mesmo índice já pressionado.
- **M8A-R3 (informativo) — Toque logo depois de um escorregão é ignorado.**
  - Como o escorregão termina como arrasto, um toque em até 150 ms depois dele é ignorado (guarda pós-arrasto do 5b).
  - É o mesmo comportamento das fichas e pouco provável na prática.

### Veredito final
**APROVADO.**
- M8A-01 a M8A-05 estão corrigidos.
- A regra dos 2 dedos vale para todos os widgets sem quebrar os outros tipos.
- O `_pointer` está certo na escala 4.
- **Publicar: liberado** depois do CI verde.

### Status

| Pendência | Bloqueia a tag `m-8a`? |
|---|---|
| Teste no iPhone (arrastar sem rolar/zoom, 48 pt, 60 FPS; observar 2 dedos e escorregão) | **Sim** (usuário, depois de publicar) |
| CI verde depois do push | **Sim** |
| M8A-01 a M8A-05 | Não (resolvidos) |
| M8A-R1, M8A-R2, M8A-R3 | Não |
