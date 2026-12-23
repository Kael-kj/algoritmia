# Resultados do Módulo 8a — Montar o programa (base)

> Agente 2 (Desenvolvedor), 2026-12-23. Plano aprovado: `docs/PLAN_MODULE_8A.md`, com virar relativo (à esquerda/à direita) e os 2 desafios de exemplo. Versão 0.8.0.

## O que mudou
- **`ProgramSim`** (`scripts/logic/program_sim.gd`, lógica pura):
  - lê o cenário (grade de até 8×6: `#` árvore, `.` grama, `H` herói, `K` chave, `G` bandeira, e `facing`);
  - confere a forma do programa: blocos conhecidos, paleta, `repita` de 2 a 9, até 4 níveis e 60 blocos;
  - roda o programa e devolve o motivo (certo, bateu, nada para pegar, mais de 200 passos, não chegou, faltou chave) e a lista de passos para a animação;
  - `run_all` roda em todos os cenários e devolve o primeiro que falhou.
- **`ProgramValidator`:** certo = programa válido, só com blocos da paleta, dentro de `max_blocks` e cumprindo o objetivo em todos os cenários. Qualquer solução que funciona vale.
- **Tipo `build_program`** no lugar do reservado `command_sequence` (nunca usado): verificador, `ChallengeService`, `AnswerValidator`, guia de conteúdo.
- **Verificador:**
  - erro novo `bad_program`: grade inválida, ou `solution` que não funciona, usa bloco fora da paleta ou passa de `max_blocks`;
  - o verificador **roda** a solução em todos os cenários, então nunca sai um desafio impossível;
  - **M5C-R1:** a regra da aspa simples no pseudocódigo foi para `_code`, e vale também nas linhas do achar o bug.
- **Tela (`scenes/challenges/widgets/program/`):**
  - `ProgramGrid` desenha a grade com os tiles do mapa (árvore, grama), a chave e o alvo do Kenney Tiny Town e o herói do jogo, em escala de 0,25 em 0,25 para não borrar;
  - anima andar (0,25 s, o mesmo ritmo do mundo), virar, pegar e o esbarrão (encosta e volta);
  - `ProgramWidget`: grade à esquerda, programa à direita com rolagem própria, paleta fixa embaixo com Apagar e Rodar;
  - tocar num bloco insere depois da linha escolhida (com o `repita` escolhido, no corpo; com o `fim`, depois do repita); o bloco novo fica escolhido;
  - arrastar da paleta até uma linha insere ali; solto no espaço do programa, vai para o fim;
  - o número do `repita` é um botão: 2 → 3 → … → 9 → 2;
  - Rodar anima e acende a linha que está rodando (a lista rola para mantê-la à vista); durante a animação vira **Pular**;
  - no erro, o herói fica onde parou e a mensagem diz o motivo em português; editar o programa volta o herói ao começo;
  - contador "Blocos: N de M" (vermelho acima do limite) quando há `max_blocks`.
- **Tela de desafio:** o widget pode dar o motivo do erro (`wrong_text`) e a área que o dedo rola (`scroll_area`).
- **Conteúdo:** 2 desafios de exemplo na Pedra do Selo, depois dos 5 atuais:
  - `lg.tutorial.caminho.001`: chegar à bandeira com `andar` e `virar` (dois caminhos certos);
  - `lg.tutorial.chaves.001`: 3 chaves num corredor, no máximo 5 blocos (pede o `repita`).
- **Textos:** 12 chaves novas em `ui.json` (`prog_*`), exigidas pelo verificador.

## Desvios do plano
- **Reordenar linhas arrastando ficou de fora.** O plano previa arrastar uma linha do programa para outro lugar. As linhas ficam numa lista que rola com o dedo, e arrastar a linha disputaria o mesmo gesto (o problema do M5B-03). Para mudar um bloco de lugar, o aluno apaga e insere de novo. Arrastar **da paleta** funciona. Se fizer falta no iPhone, entra no 8b com segurar-para-arrastar, como no ordenar.
- **A lista do programa rola sozinha, ao lado da grade.** Nas primeiras capturas, o programa empurrava a grade para fora da tela durante a animação. Agora a grade fica parada e só a lista rola (pelo menos 3 linhas à vista).
- **Vários cenários:** a tela mostra o primeiro; ao rodar, anima o cenário que falhou. Os desafios de exemplo têm um cenário só.
- **Ícones de virar:** `virar ←` e `virar →` na paleta (a fonte não tem setas curvas); a linha do programa diz "virar à esquerda/direita".

## Testes
- **GUT 274/274** e build completo OK (testes, APK e Web).
- **Testes novos:**
  - `test_program_sim` (15): cenários válidos e inválidos, cada comando, esbarrar (árvore e borda), pegar, objetivos (bandeira, chaves, os dois, passar pela bandeira não basta), `repita` aninhado, limite de 200 passos (200 exatos valem, 202 não), passos da animação batendo com o estado final, programas malformados, contagem de blocos, vários cenários e `max_blocks` no validador.
  - `test_program_widget` (16): paleta só com os blocos do desafio; tocar insere no fim e depois da escolhida; repita, corpo, `fim` e número; repita dentro de repita; Apagar; arrastar da paleta (direto e **pela janela, com eventos de verdade**); Rodar com **cliques de verdade** acendendo cada linha na sua vez e concluindo; duas soluções diferentes concluem; erro com o motivo, sem apagar o programa; motivos de cada erro; blocos demais avisa sem rodar; toque durante a animação não muda nada; layout em 480×270 com botões ≥ 48 pt e nada por cima; dedo rola a lista do programa e a grade fica; a linha que roda fica à vista.
  - Para os cliques de verdade, o teste esconde a camada do GUT (layer 128), que cobria os botões.
  - `test_content_linter`: `build_program` (14 casos de `bad_program`, `bad_type` e `unknown_field`) e M5C-R1; `test_todo_tipo_tem_tela` substitui o teste do tipo sem tela (não há mais tipo sem tela).
  - **Vetores:** 27 novos em `answers.json` (78 no total), com duas soluções diferentes aceitas em cada desafio, laço de `repita 9` que bate e programas malformados.

| # | Mutação | Falhas |
|---|---|---|
| 1 | Sem limite de passos | 1 |
| 2 | `repita` uma vez a menos | 17 |
| 3 | Objetivo ignora as chaves | 4 |
| 4 | Esbarrar não para o programa | 5 |
| 5 | `max_blocks` não conferido | 4 |
| 6 | Bloco com o repita escolhido entra fora do corpo | 3 |
| 7 | Motivo do erro não aparece | 2 |
| 8 | Verificador não roda a solução | 3 |
| 9 | Linha que roda fora de vista | 1 |
| 10 | Regra da aspa simples (M5C-R1) desligada | 2 |

## Aparelhos
- **PC (capturas a 1920×1200):** os 7 desafios do tutorial e os limites de tamanho.
- **Tablet (APK 0.8.0, 1920×1200):**
  - os 2 desafios abrem pela Pedra do Selo depois dos 5 antigos;
  - montar só com toques; arrastar um bloco da paleta até uma linha; número do repita; rolar a lista com o dedo sem trocar a escolha;
  - erro "O herói bateu numa árvore." com o herói parado onde bateu; acerto com a 2ª solução do caminho e com o repita no corredor;
  - **60 FPS** durante a animação.
  - Na primeira tentativa apareceram 2 blocos que eu não pus (um `virar à direita` e um `virar à esquerda`). A mesma sequência repetida não reproduziu, e o `virar à esquerda` nunca foi tocado pelo script: provavelmente um toque no aparelho. Fica para conferir no iPhone.
- **iPhone (site v0.8.0):** arrastar da paleta sem a página rolar nem dar zoom, toques, animação, 2 dedos e escorregão: tudo funcionando (relato do usuário).

## Correções da auditoria (`docs/AUDIT_MODULE_8A.md`)
- **M8A-01 (MÉDIO), um segundo dedo inseria blocos:** explica os 2 blocos que apareceram no tablet.
  - `ChallengeWidget` conta os dedos na tela. Um gesto que teve 2 ou mais dedos não vale como toque, inclusive no soltar do último dedo, até a tela ficar vazia e um toque novo começar.
  - A regra está no `tap_allowed()` da base, então vale para todos os tipos de desafio. Arrastar da paleta também não começa num gesto de 2 dedos.
  - Testes com toques de verdade pela entrada do sistema: um dedo sozinho insere; dois dedos (X2) não; segundo dedo durante a rolagem (X5) não.
- **M8A-02, toque que escorrega:** se o arrasto é solto no próprio botão da paleta, vale como toque. Solto longe do botão, sobre algo que não aceita bloco, não insere. A posição vem do último evento de toque ou mouse (`get_global_mouse_position()` não acompanha eventos injetados).
- **M8A-03, mutações que sobreviviam:** testes novos para a paleta logo depois de um arrasto (P3), Rodar de novo pula para o fim (P12) e a ordem "faltou chave" antes de "não chegou" (P7). As três agora reprovam.
- **M8A-04:** `assert_not_null` da camada do GUT.
- **M8A-05:**
  - `prog_bump` agora diz "esbarrou numa árvore ou na borda";
  - `prog_too_many` usa `%d` com `ProgramSim.MAX_STEPS`;
  - o verificador exige `ranked: false` em `build_program`, como diz o guia.
- **Novas mutações:** segundo dedo vale (1 falha); toque que escorrega se perde (1 falha); P3 (3); P12 (1); P7 (1).
- **GUT 280/280** e build completo OK. Na primeira tentativa, a importação do Godot caiu sem nenhuma linha de erro; a segunda passou sem mudança nenhuma.
