# Resultados do Módulo 8c — Montar o programa: procedimentos e listas

> Agente 2 (Desenvolvedor), 2026-12-23. Plano: `docs/PLAN_MODULE_8C.md` (aprovado). Versão 0.8.2.

## 1. O que foi feito
- **Simulador (`program_sim.gd`):**
  - `definir` (só no topo, um por procedimento, todos obrigatórios) e `chamar` (nunca dentro de uma definição: motivo `CALL_IN_DEF`).
  - Na execução, a definição é pulada; a chamada conta 1 passo e roda o corpo com o caminho da definição (`[i, "body", ...]`), que a tela usa para acender as linhas dela.
  - `para_cada`: percorre a lista do cenário, cada item conta 1 passo, a variável do laço vale o item da vez e some no fim. Não fica dentro de outro `para_cada`.
  - `repita` aceita `"times"` igual à variável do laço dentro do `para_cada` (e `pedido = 0` repete 0 vezes). A variável do laço vale nas comparações dentro do laço e não pode receber atribuição.
  - `entregar`: 1 item à pessoa da frente; sem ninguém, o programa para (`no_one`).
  - Letra `P` na grade (pessoa da fila, é parede) e `"list"` no cenário (1 a 6 números de 0 a 9, do mesmo tamanho da fila). Com `P`, o objetivo inclui a fila: cada pessoa, em ordem de leitura, recebe exatamente o seu número (`wrong_delivery`, com `npc`, `got` e `want`).
  - `count_blocks`: a linha `definir` não conta, e o corpo conta uma vez. `_depth`/`too_big`: o corpo da definição conta os níveis a partir de 1.
  - No resultado, `unused`: procedimentos com corpo que nunca foram chamados.
- **Validador:** passa `procedures` e `item_name`; motivo `call_in_def`.
- **Verificador de conteúdo:** campos `procedures`, `list_name`, `item_name` e `list` no cenário; `definir`/`chamar` não entram em `blocks`; `para_cada` vem com `list_name` e `item_name`; todos os nomes são diferentes entre si; todo cenário com lista; **a paleta precisa caber em 480 de largura** (§3).
- **Pseudocódigo:** `definir contornar`, a chamada pelo nome, `para cada pedido em pedidos faça`, `repita pedido vezes`; palavra `definir` e comando `entregar` no realce; `palette_text`/`palette_labels` (rótulos da paleta num lugar só, para a tela e o verificador).
- **Tela:**
  - cada procedimento já vem no topo como `definir contornar / fim`, vazio, sem poder ser apagado (Apagar desativado nessas linhas);
  - blocos novos na paleta (chamada, `para cada`, `entregar`);
  - o número do `repita` dentro do `para cada` oferece também `pedido` (2…9 → pedido → 2);
  - no painel de condição dentro do laço, `pedido` entra nas escolhas;
  - a linha de estado mostra `pedidos = [2, «1», 3]`, com o item da vez marcado;
  - a grade desenha as pessoas da fila (moradores do Kenney Tiny Dungeon, CC0) com "recebido/pedido" em cima, em verde quando completo;
  - mensagens novas: ninguém na frente, faltou entregar, entregou a mais ou a menos, chamada dentro de definição e "Dica: o comando contornar não foi usado";
  - **M8B-04:** com uma só escolha de parte, o botão e/ou fica desativado.
- **Conteúdo:** 3 desafios na Pedra do Selo, depois das moedas: `contornar.001` (procedimento, `max_blocks` 14), `fila.001` (lista em 3 mapas: [2,1,3], [1,3], [0,2,1]) e `fila_arvores.001` (os dois juntos). 5 textos novos no `ui.json`; o texto do "esbarrou" agora cita a pessoa.

## 2. Mudanças em relação ao plano
1. **Sem o campo `"goal": "deliver"`:** o objetivo da fila vale sempre que a grade tem `P`. É um campo a menos que pode ficar errado no conteúdo.
2. **Regra de largura da paleta (nova):** o pior caso com 8 botões de nomes longos ("para cada", "entregar", "contornar"…) não cabia em 480. A medida na tela deu ~7 px por letra + 10 de borda, com 3 entre botões. O verificador agora estima a largura pelos rótulos e reprova acima de **460 px**. O teste de layout confere que a estimativa bate **exatamente** com a largura dos botões de verdade. Os 3 desafios novos ficam em 445 px ou menos; o pior caso do 8b, em 437.
3. **Rodar desativado só com definições vazias:** no tablet, o 3º toque no A (para abrir a pedra) caiu em Rodar e contou como tentativa errada, porque o programa tinha só a definição vazia. Agora "vazio" é "sem nenhum bloco" (`count_blocks == 0`), como no 8a.

## 3. Verificação
- **GUT: 344/344** (antes: 318), sem erros. `build-game.ps1`: BUILD_GAME_OK (APK e Web).
- **Verificador:** 13 desafios, 0 erros. 120 vetores de resposta (+21), com **duas soluções diferentes aceitas** em cada desafio novo.
- **Testes novos:**
  - `test_program_sim.gd`: 13 testes do 8c (procedimentos, caminho dos passos, regras, contagem de blocos e níveis, lista e fila, entregas erradas, regras do `para_cada`, validador);
  - `test_program_widget_8c.gd` (novo, 11 testes com cliques de verdade): definição fixa, montar o procedimento só com cliques, animação entrando e saindo da definição, chamada dentro da definição, comando não usado, `repita pedido vezes` só dentro do laço, lista e entregas na tela, mensagens, `pedido` no painel e M8B-04, a fila com árvores, pior caso de layout;
  - `test_content_linter.gd`: `test_montar_o_programa_8c` e `test_paleta_que_nao_cabe`.
- **Mutações: 28, todas pegas**, todas com o vigia de memória e um Godot por vez:

| # | Mutação | Resultado |
|---|---|---|
| C1 | chamada não roda o corpo | reprova (3) |
| C2 | a linha `definir` conta bloco | reprova (2) |
| C3 | chamada dentro de definição aceita | reprova (2) |
| C4 | `para_cada` pula o último item | reprova (3) |
| C5 | entrega a mais aceita | reprova |
| C6 | `pedido` aceito fora do laço | reprova |
| C7 | ordem da fila invertida | reprova (5) |
| C8 | `repita pedido` fora do laço | reprova |
| C9 | definição fora do topo | reprova |
| C10 | `para_cada` aninhado | reprova |
| C11 | procedimento sem definição | reprova (2) |
| C12 | corpo da definição conta +1 nível | reprova |
| C13 | `entregar` sem ninguém não para | reprova |
| C14 | validador ignora o item | reprova |
| W1 | definição pode ser apagada | reprova |
| W2 | `pedido` no repita fora do laço | reprova |
| W3 | `in_for` não passa para dentro | reprova (2) |
| W4 | M8B-04 desligado | reprova |
| W5 | item da vez não marcado | reprova |
| W6 | sem a dica de comando não usado | reprova |
| W7 | definições não vêm prontas | reprova (4) |
| W8 | grade não mostra as entregas | reprova |
| W9, W10 | Rodar com só a definição vazia | reprovam |
| L1 | sem a regra de largura | reprova |
| L2 | `para_cada` sem lista num cenário | reprova (depois de um teste novo: a 1ª rodada escapou porque o teste usava uma fila, que já falhava por outro motivo) |
| L3 | nomes repetidos aceitos | reprova |
| L4 | `chamar` aceito em `blocks` | reprova |

## 3b. Correções da auditoria (M8C-01 a M8C-05)
Auditoria: REPROVADO, com 3 achados MÉDIOS e 2 BAIXOS, sem CRÍTICO nem ALTO. Todos corrigidos:
- **M8C-01:** um `definir` dentro de outra definição passava no check e abria a recursão (até os 500 passos, ou um erro de script). Agora é recusado (`depth != 1 or in_def`). Testes: os casos de recursão e de definição de dentro chamada de fora.
- **M8C-02:** a regra de largura não valia para todos os rótulos.
  - (a) Com até 7 botões, a tela usava uma linha só para blocos e ações, e o Rodar podia sair da tela. Agora a tela também usa duas linhas quando a linha única, estimada com os rótulos das ações, passaria de 460. Teste com 2 procedimentos de 12 letras e 2 mapas.
  - (b) Rótulos curtos estavam subestimados. Cada botão agora conta no mínimo `PALETTE_MIN_W` = 41 (igual a `BUTTON_HEIGHT`, conferido em teste). A estimativa bate com os botões reais com "ir" e "vo".
- **M8C-03:** um `para cada` dentro de um procedimento chamado de dentro do laço apagava o pedido no meio. Agora é recusado (`FOR_IN_DEF`), com a mensagem "O para cada não pode ficar dentro de um comando que você criou.". Testes no simulador, no validador e na tela (montado por toques na fila com árvores).
- **M8C-04:** nova asserção: o passo depois do laço tem item -1.
- **M8C-05:** testes de gramática para os dois blocos novos dentro de definição.

Mutações da correção (com o vigia):
- R1 (definir aninhado), R2 e R2w (para_cada em definição, simulador e tela), R3 (sem a largura mínima), R4 (sem as duas linhas automáticas) e R5 (sem o motivo `for_in_def` no validador): todas reprovam.
- R6 (sem o ramo `for_in_def` na mensagem) passou, mas é equivalente: o ramo genérico já monta `prog_<motivo>`. O ramo redundante foi retirado.

GUT: **347/347**. Verificador: 0 erros.

- **Tablet (APK 0.8.2, com aviso prévio ao usuário):** a instalação passou sem pedir confirmação.
  - Os 2 desafios do 8b que faltavam no save foram resolvidos só com toques. O botão e/ou aparece desativado com um sensor só (M8B-04).
  - **Procedimento:** a definição foi enchida e o programa principal montado só com toques (13 de 14 blocos). A animação entra na definição. Resposta certa, a 60 FPS.
  - **Fila:** montada só com toques, inclusive o número do `repita` até `pedido`. Grade com "2/2, 1/1, 3/3" e a lista marcando o item da vez. Resposta certa, a 59–60 FPS.
  - O achado do Rodar (§2.3) apareceu aqui. A correção foi testada no GUT, mas **não reinstalada** no tablet.
  - A fila com árvores foi vista só por captura em 1920×1200.

## 4. Limites conhecidos
- A estimativa de largura da paleta vale para a fonte e o tamanho de hoje. Se o Módulo 15 (texto grande) mudar a fonte, a regra e o teste precisam ser revistos juntos.
- Na fila com árvores, o procedimento não é obrigatório (sem ele cabe no limite de blocos): é um desafio de "juntar as peças", não de forçar o procedimento.
- Pendências que continuam: M8B-05 (aviso de pior caso de layout → Módulos 11–13), reordenar linhas arrastando (fora, desde o 8a), iPhone (com o usuário, depois de publicar).
