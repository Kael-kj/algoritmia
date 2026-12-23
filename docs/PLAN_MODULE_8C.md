# Plano do Módulo 8c — Montar o programa: procedimentos e listas

> Agente 1 (Arquiteto), 2026-12-23. Base: ROADMAP (8a–8c), RF-25, Revisão 3 §4.2 (Selos 7 e 8) e §5.4, ADR-019, resultados e auditoria do 8b. Traz M8B-04.

## 1. Objetivo
Dar ao "montar o programa" as peças dos dois últimos Selos:

| Selo | Conceito | "Criar" no fim do Selo (Revisão 3) | Peça nova |
|---|---|---|---|
| 7 | Procedimentos | Criar o próprio comando `contornar` | `definir contornar … fim` e o bloco `contornar` |
| 8 | Listas | Entregar itens a uma fila de NPCs | `para cada pedido em pedidos faça … fim`, o bloco `entregar` e `repita pedido vezes` |

Como no 8b, tudo é avaliado **por objetivo** e em **vários cenários**. O que obriga a usar as peças novas:
- **Procedimento:** o limite de blocos (`max_blocks`, que já existe). A chamada conta 1 bloco e o corpo do procedimento conta uma vez só, então repetir o mesmo trecho à mão passa do limite.
- **Lista:** cenários com listas diferentes. Um programa decorado para `[2, 1, 3]` falha em `[1, 3]`.

## 2. As peças

### 2.1 Procedimentos (Selo 7)
```
definir contornar            andar
    virar à esquerda         contornar
    andar                    andar
    virar à direita          contornar
fim
```
- **O nome vem do desafio** (`"procedures": ["contornar"]`, até 2). A criança não digita nada: no celular, digitar um nome é lento e abre o teclado por cima da grade. O nome em português também fica no conteúdo, revisado, e não no código.
- **A definição já vem pronta no topo do programa**, com o corpo vazio: `definir contornar / fim`. Ela não pode ser apagada; o aluno escolhe a linha `definir` e toca nos blocos para enchê-la, como no `repita`. Isso ensina "primeiro eu ensino o comando, depois eu uso" sem precisar de um botão a mais.
- **A chamada** é um bloco novo na paleta, com o nome do procedimento.
- **Regras:**
  - um procedimento não chama outro, nem a si mesmo. Isso evita recursão, que não está nos Selos da 1.0, e mantém a animação fácil de seguir;
  - um procedimento pode ter `repita`, `se`, `enquanto` e tudo o que o desafio liberar;
  - um procedimento vazio vale (não faz nada), mas chamá-lo conta 1 passo.
- **Animação:** ao chamar, a linha da chamada acende e depois a execução "pula" para as linhas da definição, que acendem uma a uma. No fim, volta para a linha seguinte à chamada. O aluno vê o comando novo sendo usado.

### 2.2 Listas (Selo 8)
```
para cada pedido em pedidos faça
    andar
    repita pedido vezes
        entregar
    fim
fim
```
- **A lista vem do cenário** e é só de leitura: `"list": [2, 1, 3]`, de 1 a 6 números de 0 a 9. Os nomes da lista e da variável do laço vêm do desafio: `"list_name": "pedidos"`, `"item_name": "pedido"`.
- **`para cada`** percorre a lista do começo ao fim. Dentro dele, a variável do laço vale o item da vez.
- **Onde a variável do laço pode entrar:**
  - no número do `repita` (o botão do número passa a oferecer `pedido` além de 2 a 9);
  - nas comparações das condições (`pedido = 0`, `pedido > 2`), como uma variável do 8b.
  - Fora do `para cada`, ela não aparece.
- **NPC na fila:** letra nova `P` na grade (um NPC parado, que é parede). O bloco `entregar` dá 1 item ao NPC **da frente**; sem NPC na frente, o herói "tropeça", como no `andar` contra a árvore, e o passo conta.
- **Objetivo novo:** `"goal": "deliver"`. Cada NPC, na ordem de leitura da grade, precisa receber **exatamente** o número da posição dele na lista. Entregar a mais também é erro.
- **Regras:** um `para cada` não fica dentro de outro (há uma lista só por desafio); a lista não muda; sem índice (`pedidos[2]`) e sem acrescentar itens. Isso fica fora da 1.0 (§11).
- **Na tela:** embaixo da grade, a linha de estado do 8b mostra `pedidos = [2, 1, 3]`, com o item da vez marcado durante a animação, e quantos itens cada NPC já recebeu.

### 2.3 Paleta
- Blocos novos: a chamada de cada procedimento (`contornar`), `para cada` e `entregar`.
- A divisão do 8b continua: os blocos em cima e as ações (Mapa, Condição, senão, Apagar, Rodar) embaixo. Como só aparecem os blocos liberados, o pior caso de layout não muda: o teste do 8b (`test_pior_caso_cabe_em_480x270`) ganha os blocos novos.

## 3. Regras do simulador
- **Passos:** chamada, `para cada` (cada item conta 1) e `entregar` contam 1. O limite continua 500.
- **Blocos:** a definição conta o corpo uma vez; a linha `definir` não conta. O limite de 60 blocos e de 4 níveis continua, e o corpo da definição conta seus próprios níveis a partir de 1.
- **Erros novos:**
  - na resposta: chamada de procedimento não liberado, definição apagada ou repetida, chamada dentro de definição, `para cada` aninhado, `pedido` fora do `para cada`. Tudo isso é programa inválido, com mensagem própria quando for o caso mais comum (chamada dentro de definição);
  - no conteúdo: `bad_program` para os mesmos casos, cenário sem `list` num desafio com `para cada`, lista fora de 1 a 6 itens ou de 0 a 9, número de NPCs diferente do tamanho da lista.
- **Mensagens de resultado novas:** "O 2º da fila recebeu 3, mas pediu 1." e "Faltou entregar ao 3º da fila."

## 4. Conteúdo (JSON)
```json
{
  "type": "build_program",
  "blocks": ["andar", "virar", "repita", "para_cada", "entregar"],
  "list_name": "pedidos",
  "item_name": "pedido",
  "goal": "deliver",
  "scenarios": [
    {"rows": ["#######", "#H.....", "#.P.P.P"], "facing": "right", "list": [2, 1, 3]},
    {"rows": ["#####", "#H...", "#.P.P"], "facing": "right", "list": [1, 3]}
  ],
  "solution": [ ... ]
}
```
- Procedimentos: `"procedures": ["contornar"]`; na resposta, `{"do": "definir", "name": "contornar", "body": [...]}` no topo e `{"do": "chamar", "name": "contornar"}` onde for usado.
- Lista: `{"do": "para_cada", "body": [...]}`, `{"do": "entregar"}`, `{"do": "repita", "times": "pedido", "body": [...]}` e, nas condições, `{"var": "pedido", "op": ">", "value": 0}`.
- O verificador continua **rodando a solução** em todos os cenários e confere se tudo o que ela usa foi liberado.

## 5. Desafios de exemplo
Como no 8a e no 8b, entram **3 desafios provisórios** na Pedra do Selo, depois dos 10 atuais:
1. **Procedimento:** contornar 2 árvores no caminho, com `max_blocks` que só cabe usando `contornar`;
2. **Lista:** entregar os pedidos de uma fila de NPCs, em 2 cenários com listas diferentes;
3. **Os dois juntos:** a fila com árvores entre os NPCs, para contornar com um procedimento.

O conteúdo de verdade entra nos Módulos 11 a 14.

## 6. Pendências trazidas
- **M8B-04:** com uma só opção de parte (um sensor e nenhuma variável), o botão `e/ou` do painel fica desativado, e "frente livre ou frente livre" deixa de ser possível.
- **M8B-05** (aviso no verificador para o pior caso de layout): continua para os Módulos 11–13, quando houver conteúdo real.
- **Reordenar linhas arrastando:** continua fora (decisão do 8a e do 8b).

## 7. Como fica no código

| Arquivo | Mudança |
|---|---|
| `scripts/logic/program_sim.gd` | `definir`, `chamar`, `para_cada`, `entregar`, `repita` com variável, letra `P`, objetivo `deliver`, caminhos que entram na definição (para a animação) |
| `scripts/logic/validators/program_validator.gd` | Passa `procedures`, `item_name` e as regras novas |
| `scripts/logic/content_linter.gd` | `procedures`, `list_name`, `item_name`, `list` por cenário, `P`, `deliver` |
| `scripts/logic/pseudo_lang.gd` | Texto de `definir`, da chamada, de `para cada`, `entregar` e `repita pedido vezes` |
| `scenes/challenges/widgets/program/` | Definição fixa no topo, blocos novos, número do `repita` com a variável, lista e entregas na linha de estado, NPC na grade, M8B-04 |
| `content/pt_BR/ui.json`, `regions/tutorial.json`, `dialogues/house.json` | Textos e os 3 desafios de exemplo |
| `tests/` | Simulador, tela, verificador e vetores |
| `docs/CONTENT_GUIDE.md` | Peças novas |
| `project.godot` | Versão 0.8.2 |

## 8. Testes
- **Simulador:**
  - procedimento chamado 0, 1 e várias vezes; vazio; com `repita`, `se` e `enquanto` dentro;
  - chamada dentro de definição, procedimento não liberado, definição repetida ou faltando;
  - `para cada` com lista de 1 e de 6 itens, com `repita pedido vezes`, com `pedido = 0` (NPC que não pede nada);
  - `entregar` sem NPC na frente, a mais, a menos, fora de ordem;
  - contagem de passos e de blocos com definição; limite de 500 com procedimento dentro de `enquanto`;
  - o caminho de cada passo entrando e saindo da definição.
- **Vetores:** para cada desafio de exemplo, **duas soluções diferentes aceitas**; programas que passam num cenário e falham em outro; malformados.
- **Verificador:** `bad_program` para cada caso novo.
- **Tela (cliques e toques de verdade):**
  - a definição aparece no topo, não pode ser apagada e recebe blocos;
  - a animação entra na definição e volta;
  - o número do `repita` oferece `pedido` só dentro do `para cada`;
  - a lista e as entregas na linha de estado;
  - pior caso de layout com os blocos novos em 480×270;
  - M8B-04.
- **Mutações** (com o vigia de memória, como no 8b): chamada que não roda o corpo; corpo contado a cada chamada no limite de blocos; chamada dentro de definição aceita; `para cada` que pula o último item; entrega a mais aceita; `pedido` aceito fora do laço; ordem dos NPCs trocada.
- **Aparelhos:** tablet e iPhone. O que observar: encher a definição e usar a chamada só com toques, a animação entrando e saindo da definição, e 60 FPS.

## 9. Critérios de aprovação
1. Testes verdes e mutações reprovando.
2. Vetores certos e errados, com duas soluções aceitas por desafio.
3. Laços que não terminam encerrados com aviso, inclusive com procedimentos.
4. Um programa que só funciona num dos cenários é recusado; repetir à mão o trecho do procedimento passa do `max_blocks`.
5. Todo desafio tem a solução verificada em todos os cenários.
6. Botões com pelo menos 48 pt e 60 FPS no tablet e no iPhone; tudo montável só com toques.

## 10. Riscos
| Risco | Mitigação |
|---|---|
| A definição no topo empurra o programa principal para baixo | A lista já rola sozinha (8a); a linha que roda fica à vista; a definição costuma ter 2 a 4 linhas |
| A criança não entender que a definição sozinha não faz nada | A animação mostra a definição sendo pulada até a primeira chamada; a explicação do desafio diz isso; o resultado avisa "O comando contornar não foi usado" quando o programa falha sem chamá-lo |
| "Entregar" sem NPC na frente confundir | Mesmo jeito do `andar` contra a árvore: o herói tropeça e a linha fica vermelha |
| Animação longa com listas e `repita` | Pular continua; o passo de teste dura pouco (8b) |

## 11. Fora deste módulo
- Procedimentos com parâmetros, que retornam valor ou que chamam outros: não estão nos Selos da 1.0.
- Mudar listas (acrescentar, tirar), índice e listas de texto: idem.
- Nome de procedimento escolhido pelo aluno: só se o playtest (Módulo 18) pedir.
- Portas, alavancas e itens no inventário: quando um capítulo precisar (Módulos 12 a 14).
