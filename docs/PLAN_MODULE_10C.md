# Plano do Módulo 10c: desafios próprios por duelo

Pedido do usuário (depois do 10b): "estão se repetindo os desafios, precisamos de um conjunto diferente de desafios para cada batalha".

## 1. Diagnóstico (AGENTE 1)

- O jogo tem **10 desafios**, todos em terminais da casa (`dialogues/house.json`).
- Os 3 duelos **reaproveitam desafios desses terminais**:
  - Lia: sequencia e ordem;
  - Íris: caminho, chaves e desvio;
  - Caio: ordem e ate_chegar.
  O aluno chega ao duelo já sabendo a resposta.
- **Lia e Caio compartilham** `ordem.001`.
- **Dentro do duelo a lista dá voltas.** Errar também passa para o próximo desafio, e quando a lista acaba ela recomeça (`used % tamanho`). Com 2 desafios, um duelo vira A, B, A, B…
- **A revanche começa sempre do primeiro**, e a ordem é sempre a mesma.

## 2. Proposta

1. **Errar repete o mesmo desafio.** O erro custa energia como hoje, e o aluno tenta de novo o mesmo problema, com o retorno do erro e as dicas já vistas. Só um acerto passa para o próximo. Pedagogicamente é melhor: o aluno conserta o erro em vez de pular o problema. Com isso, uma luta precisa de no máximo "acertos para vencer" desafios diferentes, sem repetir nenhum.
2. **Cada duelo tem os seus desafios, exclusivos.** Os ids passam a ser `lg.duelo.<duelo>.NNN`. O verificador reprova:
   - um desafio de duelo que também esteja num terminal (`start_challenge`) ou em outro duelo;
   - um conjunto menor que os acertos para vencer + 1, ou seja, `ceil(energia ÷ golpe da menor dificuldade) + 1`.
3. **A revanche muda a ordem.** Depois de perder ou fugir, a próxima luta começa num ponto sorteado do conjunto, sem mudar o save. Como o conjunto tem um desafio a mais que o necessário, a sequência varia.
4. **O limite de desafios por duelo passa de 6 para 8** (`DuelRules.MAX_CHALLENGES`).
5. **Conteúdo novo: 14 desafios**, só com conceitos já ensinados até aquele ponto, sem mecânica nova. A contagem das Conquistas ("dez desafios") continua só com os terminais, como hoje.

| Duelo | Energia | Acertos para vencer | Desafios | Tema |
|---|---|---|---|---|
| Lia (rival, Vila) | 12 | 3 | 4 | sequência e ordem |
| Caio (rival, Rota 1) | 14 | 4 | 5 | ordem e "até chegar" |
| Íris (guardiã, Selo 1) | 16 | 4 | 5 | mistura de caminho, chaves e desvio |

## 3. Arquivos

- `scripts/logic/duel_rules.gd`: errar não avança, `start` com ponto inicial e o novo `MAX_CHALLENGES`.
- `scenes/duel/duel_screen.gd`: reabrir o mesmo desafio depois de um erro.
- `scripts/logic/duel_data.gd` e `content_linter.gd`: as regras de exclusividade e de tamanho, com uma fixture inválida para cada regra.
- `content/pt_BR/regions/tutorial.json` (ou um `duels_challenges` próprio) e `duels.json`: os 14 desafios.
- Docs: CONTENT_GUIDE (seção de duelos), ARCHITECTURE, TESTING, DECISIONS (ADR da regra "errar repete") e STATUS.

## 4. Verificação

- Testes:
  - unitários da regra: errar não avança, a revanche começa em outro ponto e nenhuma luta repete desafio no pior caso;
  - integração: duelo com erro e acerto em 960×540;
  - verificador: as 3 fixtures inválidas.
- Mutações nas regras novas, sempre com o vigia de memória e um Godot por vez.
- Auditor → correções → re-auditoria.
- Tablet: os 3 duelos, inclusive errar e a revanche, com aviso antes de instalar.
- Publicação só com o seu "pode publicar". Versão 0.10.2, tag `m-10c` depois de conferir no iPhone.

## 5. Fora deste módulo

As variações sorteadas do mesmo desafio (o mesmo problema com outro mapa) ficam para depois, se ainda fizer falta. A matriz de currículo completa continua no Módulo 11.
