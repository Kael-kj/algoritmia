# Auditoria do Módulo 9 — Duelos de lógica

> Auditor: Agente 3 (QA) · Data: 2026-12-23
>
> Escopo:
> - `git diff 3d503cb 9a23a1a` (implementação);
> - `git diff 9a23a1a f15e9c3` (correções e o ajuste do Voltar repetido);
> - `PLAN_MODULE_9.md` (aprovado) e `RESULTS_MODULE_9.md`.
>
> Método:
> - leitura do diff inteiro;
> - numa **cópia** no scratchpad (já apagada): 2 sondas pela tela, 10 mutações na 1ª rodada e 7 na re-auditoria;
> - todas as mutações com o vigia de memória (`mut2.sh`).
>
> Na re-auditoria, um Godot do coordenador rodou ao mesmo tempo que uma sonda do Auditor, por um instante, sem efeito. Regra reforçada: o coordenador não roda Godot enquanto a auditoria está em andamento.

## Veredito
- **1ª rodada (9a23a1a): REPROVADO** por um MÉDIO (M9-01).
- **Re-auditoria (f15e9c3): APROVADO.** Sem CRÍTICO, ALTO nem MÉDIO.

## Achados
| Id | Nível | Achado | Situação |
|---|---|---|---|
| M9-01 | MÉDIO | Sair (Sair ou Voltar) do "montar o programa" no meio da animação apagava a tentativa do duelo: o aluno via o erro e tentava de novo de graça | Corrigido: com o Rodar apertado, sair só pula a animação e a resposta decide o golpe; o Voltar repetido do Android não fecha a explicação |
| M9-02 | BAIXO | A migração 1 → 2 punha xp 0, mesmo com desafios já feitos | Corrigido: soma dos pontos dos `done.*`, com teto |
| M9-03 | BAIXO | A vitória só era salva depois da fala final | Corrigido: salva na hora |
| M9-04 | BAIXO | O verificador não tinha teste para desafio sem tela, id inválido e 7 desafios | Corrigido: testes |
| M9-05 | BAIXO | `_ignored.clear()` ao trocar de mapa sem teste | Corrigido: teste |
| M9-06 | BAIXO | A subida de nível fora do duelo não aparecia | Corrigido: aviso ao fechar o desafio |
| M9-07 | BAIXO | Os duelos usavam desafios de Python ("Python depois da lógica") | Corrigido: só lógica |
| M9-08 | BAIXO | Guarda do aviso de nível durante o duelo sem teste | Corrigido depois da aprovação: teste (mutação N4 pega) |
| M9-09 | BAIXO | Tirar o `grid.skip()` do `finish_pending()` passava nos testes | Corrigido depois da aprovação: asserção (mutação N5 pega) |

## Pontos conferidos
- Fuga e rival ignorado; Voltar com o desafio por cima do duelo; não salvar durante o duelo.
- Migração e validação de `xp` e `rest`; descanso inválido volta ao início.
- Experiência só na primeira vez; vitória uma vez só, também depois de carregar.
- O verificador cobre as regras do plano §4. Textos fora dos `.gd`.
- Originalidade (ADR-017): nomes, falas, sprites gerados pelos nossos scripts e o balão "!" são próprios; "rival que vê e desafia" e "guardião que dá a insígnia" são convenções do gênero.
- Os 3 desvios do plano foram aceitos.

## O que bloqueia
- **Publicar:** CI verde depois do push.
- **Tag `m-9`:** CI verde e o teste no iPhone (com o usuário).
