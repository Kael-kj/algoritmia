# Auditoria do Módulo 8c — Montar o programa: procedimentos e listas

> Auditor: Agente 3 (QA) · Data: 2026-12-23
>
> Escopo:
> - `git diff c41d7a2 849d286` (implementação);
> - `git diff 849d286 05cd3a6` (correções);
> - `PLAN_MODULE_8C.md` (aprovado) e `RESULTS_MODULE_8C.md`.
>
> Método:
> - leitura do diff inteiro;
> - numa **cópia** no scratchpad (já apagada): 6 sondas, 7 mutações na 1ª rodada e 6 na re-auditoria;
> - tudo com o **vigia de memória** (`mut2.sh`), um Godot por vez, nunca em paralelo;
> - nenhum `*.mutbak` restante.
>
> Este arquivo foi transcrito pelo Agente 2 a partir dos relatórios do Auditor, que trabalhou somente em leitura.

## Veredito

1ª rodada: **REPROVADO** (3 MÉDIOS, 2 BAIXOS, sem CRÍTICO nem ALTO).

Re-auditoria: **APROVADO**. Só fica um BAIXO informativo.

## Achados

| ID | Grau | Achado | Situação |
|---|---|---|---|
| M8C-01 | MÉDIO | `definir` dentro de outra definição passava no `check_program`. Abria a recursão (até 500 passos ou erro de script) e permitia conteúdo "aprovado" cuja única solução a tela não monta | Corrigido: `depth != 1 or in_def` |
| M8C-02 | MÉDIO | A largura da paleta não valia para todos os rótulos: (a) numa linha única, as ações não entravam na conta e o Rodar saía da tela; (b) rótulos curtos eram subestimados (botão mínimo de 41) | Corrigido: duas linhas automáticas e mínimo de 41 por botão |
| M8C-03 | MÉDIO | `para cada` dentro de um procedimento chamado no laço apagava o pedido no meio. Montável por toques na fila com árvores | Corrigido: `FOR_IN_DEF`, com mensagem própria |
| M8C-04 | BAIXO | A mutação Q2 (item não volta a -1) sobrevivia | Corrigido: nova asserção |
| M8C-05 | BAIXO | Faltava teste de gramática dos blocos novos dentro de definição | Corrigido |
| M8C-06 | BAIXO | Rótulos de 12 letras com "_" medem 1 px a mais que a estimativa (95 contra 94), uns 8 px no pior caso, dentro da folga de 20 px | Informativo: rever se o limite subir de 460 ou se a fonte mudar (Módulo 15) |

## Medidas da re-auditoria (480×270)

- **Blocos:** a estimativa bate exatamente, inclusive "se" (41 = 41).
- **Ações:** a estimativa fica sempre acima do real, o que é o lado seguro:

| Ação | Estimado | Real |
|---|---|---|
| Mapa 1/2 | 66 | 62 |
| Condição | 66 | 62 |
| senão | 45 | 43 |
| Apagar | 52 | 50 |
| Rodar | 45 | 43 |

- **Caso P4a:** a linha única estimada dá 508, então a tela usa duas linhas e nenhum botão fica fora da tela.

## Desvios do plano

- **Sem `goal: deliver`:** aceito.
- **Regra de largura:** aceita depois do M8C-02.
- **Rodar desativado com só definições vazias:** aceito.

## Mutações

| Rodada | Mutações | Resultado |
|---|---|---|
| 1ª rodada | Q1 a Q5 | Q2 sobreviveu (vira o M8C-04); as outras reprovam |
| Re-auditoria | S1 a S6 | todas reprovam |
| Correções, pelo Agente 2 | R1 a R5 | todas reprovam |
| Correções, pelo Agente 2 | R6 | equivalente: o ramo genérico já monta `prog_<motivo>`; ramo redundante retirado |
