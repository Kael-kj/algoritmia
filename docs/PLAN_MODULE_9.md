# Plano do Módulo 9 — Duelos de lógica

> Agente 1 (Arquiteto), 2026-12-23. Base: ROADMAP (Módulo 9), RF-81 a RF-85, ADR-017 (originalidade), ADR-020 (duelos e experiência), Módulos 3 (NPCs, diálogo e flags), 5a/5b/8a–8c (tela de desafio) e 7 (save).

## 1. Objetivo
Criar a batalha do jogo: um **duelo de lógica por turnos**, em que só se vence acertando desafios. O módulo inclui:
- a regra do duelo;
- a tela do duelo;
- rivais que desafiam o herói ao vê-lo;
- o guardião que dá o Selo;
- o descanso depois de uma derrota;
- a experiência e o nível.

Tudo é testado com 1 rival e 1 guardião de exemplo na vila. Os rivais de verdade entram nos capítulos (Módulos 12 a 14).

## 2. A regra do duelo (ADR-020)

### 2.1 Turno
O herói escolhe uma de três ações:

| Ação | O que acontece |
|---|---|
| **Programar** | Abre o próximo desafio do duelo. **Acertou:** o golpe acerta e o rival perde energia pela dificuldade. **Errou:** o rival acerta o herói, e a explicação do desafio aparece. |
| **Dica** | Mostra a próxima dica do desafio da vez, e o rival ganha a vez: acerta o herói. |
| **Fugir** | Só contra rival opcional. O duelo acaba sem vencedor (§2.4). Contra o guardião, o botão fica desativado. |

### 2.2 Números (proposta, todos em constantes)

| Item | Valor |
|---|---|
| Energia máxima do herói | 10 + 2 × (nível − 1) |
| Golpe do herói (dificuldade 1 / 2 / 3) | 4 / 6 / 8 |
| Golpe do rival | definido no conteúdo, de 2 a 5 |
| Energia do rival | definida no conteúdo, de 8 a 30 |

- Um duelo precisa de alguns acertos, mas não de dezenas. Exemplo: um rival com 12 de energia cai com 3 acertos de dificuldade 1.
- O verificador confere que o herói de nível 1 aguenta pelo menos **2 erros**. Ninguém perde no primeiro erro.

### 2.3 Desafios do duelo
- Cada rival tem uma lista de **2 a 6 desafios** (ids que já existem), usados **em ordem**. A lista volta ao começo quando acaba.
- Depois de um erro, vem o **próximo** desafio da lista. Repetir o mesmo, logo depois de ver a explicação, viraria decoreba.
- **Uma tentativa por desafio:** a primeira resposta conferida decide o golpe. Depois do resultado, a tela mostra **Continuar** e volta ao duelo.
- Se o herói sair do desafio sem responder, nada acontece e ele volta ao menu do duelo.
- **No duelo, um desafio acertado não fica marcado como concluído.** Ele também não dá experiência sozinho; quem dá a experiência é a vitória (§2.5).

### 2.4 Fim do duelo
- **Vitória** (o rival chega a 0):
  - flag `duel.won.<id>`;
  - experiência do rival;
  - para o guardião: a flag do Selo `seal.<n>` e as ações `on_win` do conteúdo (as mesmas do diálogo: `set_flag`, `open_door`…);
  - o jogo salva.
- **Derrota** (o herói chega a 0):
  - uma tela escura leva o herói ao **ponto de descanso**, com energia cheia;
  - nada se perde (flags, desafios e experiência ficam);
  - o rival continua sem vencer e desafia de novo quando vir o herói.
- **Fuga:** como a derrota, mas sem a tela escura e sem mudar de lugar. O rival desafia de novo na próxima vez que vir o herói. Como fugir não dá experiência, não há o que farmar.
- **Energia:** a do herói volta cheia depois de **todo** duelo (proposta: sem poção e sem nada a administrar entre duelos).

### 2.5 Experiência e nível (RF-85)
- **Experiência** vem de duas fontes:
  - a pontuação 10/20/30 de cada desafio da exploração, **só na primeira vez** que é resolvido;
  - a experiência do rival na vitória: rival 30, guardião 60.
- **Nível:** começa no 1. Os limites ficam numa tabela de constantes: 0, 40, 100, 180, 280, 400, 540, 700…
- Subir de nível aumenta a energia máxima (§2.2). A tela mostra "Você subiu para o nível 3!".
- Cada rival luta **uma vez**, então ninguém sobe de nível farmando (ADR-020).

## 3. No mundo

### 3.1 Rival e linha de visão (RF-82)
- Um NPC do mapa ganha o campo `"duel": "<id>"`. O tipo (rival ou guardião) vem do conteúdo do duelo.
- **Linha de visão:**
  - o rival olha numa direção (`facing`) e vê até `sight` tiles em linha reta (de 1 a 5);
  - árvore, parede, objeto ou outro NPC no meio bloqueiam a visão;
  - a conta fica numa função pura (`SightMath`), com testes.
- Quando o herói termina um passo dentro da linha de visão de um rival ainda não vencido:
  1. os controles param;
  2. aparece um **balão de alerta** sobre o rival;
  3. o rival anda até o tile ao lado do herói;
  4. vem o diálogo de desafio (`intro`);
  5. o duelo começa.
- Rival vencido não vê mais ninguém: na conversa, só diz a fala `after`.

### 3.2 Guardião (RF-83)
- O guardião não usa linha de visão: o herói fala com ele (botão A).
- Antes de vencer: diálogo `intro` → duelo, sem Fugir.
- Depois de vencer: só a fala `after`.

### 3.3 Ponto de descanso (RF-84)
- Um mapa pode marcar um spawn como descanso (`"rest": "<spawn>"`). Ao passar por um mapa que tem descanso, o jogo guarda esse ponto.
- Sem nenhum descanso visitado, vale o ponto de início do jogo novo.
- No exemplo, o descanso é a casa do início. A biblioteca de cada cidade entra com os mapas do Módulo 10.

## 4. Conteúdo (JSON)
Arquivo novo, `content/pt_BR/duels.json`. Nenhum texto fica no código.

```json
{
  "duels": [
    {
      "id": "rival_vila_1",
      "kind": "rival",
      "name": "Lia",
      "energy": 12,
      "attack": 3,
      "sight": 4,
      "challenges": ["lg.tutorial.porta.001", "..."],
      "intro": "Ei! Você também estuda lógica? Vamos ver quem resolve mais!",
      "win": "Você me venceu! Vou treinar mais.",
      "lose": "Hoje deu eu. Descanse e volte!",
      "after": "Ainda estou treinando. Na próxima eu ganho!"
    },
    {
      "id": "guardiao_vila",
      "kind": "guardian",
      "seal": 1,
      "on_win": [{"open_door": "rota_1"}],
      "...": "..."
    }
  ]
}
```

O verificador de conteúdo reprova:
- id inválido ou repetido;
- `kind` fora de rival/guardião;
- guardião sem `seal` (de 1 a 8), ou rival com `seal`;
- `energy`, `attack` ou `sight` fora das faixas;
- herói de nível 1 que não aguenta 2 erros;
- desafio que não existe, de tipo sem tela, ou repetido na lista;
- texto vazio ou com mais de 180 caracteres;
- `on_win` com ação inválida (mesma checagem do diálogo);
- campo desconhecido;
- NPC com `duel` que não existe, ou duelo que nenhum mapa usa;
- rival sem `facing`;
- `rest` que não é um spawn do mapa.

Textos fixos da tela (Programar, Dica, Fugir, "Lia perdeu 4 de energia"…) vão para `ui.json`.

## 5. A tela do duelo
- Sobreposição como a tela de desafio: some o D-pad e o Voltar do Android funciona.
- **Em cima:** o rival (sprite, nome e barra de energia com o número) e o herói (barra de energia e nível).
- **No meio:** uma linha de mensagem, como "Você acertou! Lia perdeu 4 de energia.".
- **Embaixo:** os botões Programar, Dica e Fugir, com ≥ 48 pt.
- **Programar:** abre a tela de desafio em **modo duelo**:
  - uma tentativa;
  - sem botão Dica (a dica é a ação do duelo);
  - o acerto mostra a explicação; o erro mostra "O golpe de Lia acertou você." + o motivo do erro (o mesmo texto de hoje) + a explicação;
  - Continuar volta ao duelo.
- **Animação curta:** a barra desce e o atingido pisca. Nada de partículas nem som (o som fica para o Módulo 15).
- Tem que caber em **480×270** (pior caso: nome de 12 letras e energia 30) e rodar a ≥ 30 FPS no tablet e no iPhone.
- Arte: sprites do Kenney (CC0) que já usamos, nada copiado de outro jogo (ADR-017). O balão de alerta é desenhado pelos nossos scripts.

## 6. Save
- **Schema 2**, com migração do 1:
  - `xp` (inteiro ≥ 0, com teto);
  - `rest` (mapa + spawn, conferidos ao carregar; se forem inválidos, vale o início).
- O **nível** não é salvo: sai do `xp` pela tabela. Assim, mudar a tabela não estraga o save.
- Os duelos vencidos e os Selos são **flags** (`duel.won.*`, `seal.*`) e já cabem no save de hoje.
- Durante o duelo não se salva. Fechar o app no meio é como fugir: na volta, o rival desafia de novo.
- O relógio de segundo plano (M8B-02) continua salvando, mas só fora do duelo.

## 7. Como fica no código
| Peça | Arquivo |
|---|---|
| Regra pura do duelo (estado, ações, golpe, fim) | `scripts/logic/duel_rules.gd` (novo) |
| Linha de visão | `scripts/logic/sight_math.gd` (novo) |
| Experiência e nível | `scripts/logic/progression.gd` (novo) + `GameState.xp` |
| Duelos no conteúdo | `ContentDB` lê `duels.json`; `content_linter.gd` confere |
| Tela do duelo | `scenes/duel/duel_screen.gd` (nova) |
| Modo duelo da tela de desafio | `challenge_screen.gd` (`duel_mode`) |
| Rival que vê e anda; guardião | `world.gd`, `npc.gd` (andar até o herói, balão) |
| NPC com `duel` e mapa com `rest` | `map_data.gd` |
| Save schema 2 | `save_data.gd`, `save_migrator.gd` |

## 8. Testes
- **Regra (unidade):**
  - vitória, derrota e empate de turno (o último golpe decide);
  - golpe por dificuldade;
  - Dica dá a vez ao rival;
  - **fuga proibida contra o guardião**;
  - a lista de desafios volta ao começo;
  - depois do erro vem o próximo desafio.
- **Experiência e nível:** tabela, energia máxima, experiência só na primeira vez de cada desafio, vitória dá a experiência do rival uma vez só.
- **Linha de visão:**
  - as 4 direções, alcance, bloqueio por objeto e por NPC;
  - fora do alcance;
  - herói atrás do rival.
- **Mundo (integração, com teclas e toques de verdade):**
  - o rival vê, anda e desafia;
  - **o rival vencido não luta de novo**, nem depois de salvar e carregar;
  - a derrota leva ao descanso com energia cheia e sem perder flags;
  - a fuga deixa o rival desafiar de novo;
  - o guardião dá o Selo e abre a porta.
- **Tela:** modo duelo (uma tentativa, Continuar, sem Dica) e o pior caso em 480×270.
- **Save:** migração 1 → 2, `rest` inválido, `xp` fora do limite.
- **Verificador:** um caso por regra do §4.
- **Mutações** com o vigia de memória, um Godot por vez.
- **No aparelho:** tablet (60 FPS, botões, Voltar fecha) e iPhone, este com o usuário.

## 9. Critérios de aprovação
1. Testes da regra do duelo: vitória, derrota, dica e fuga proibida contra o guardião.
2. Linha de visão testada.
3. O rival não luta de novo, nem depois de carregar o save.
4. A derrota não perde nada e leva ao descanso.
5. A tela do duelo cabe em 480×270, com botões ≥ 48 pt, a ≥ 30 FPS no tablet e no iPhone.
6. Nenhuma frase em `.gd`; o verificador reprova duelo inválido.
7. Mutações pegas; GUT, verificador e build verdes.

## 10. Riscos
- **Ritmo:** duelo longo demais cansa. Por isso os números ficam pequenos e em constantes, a revisar no playtest (Módulo 18).
- **Montar o programa no duelo:** é um desafio demorado. O verificador permite, mas o guia de conteúdo vai recomendar desafios curtos no duelo.
- **Rival andando:** a primeira vez que um NPC anda no jogo. Fica simples, em linha reta até o herói. Os eventos de história completos ficam para o Módulo 10.
- **Originalidade:** "rival que vê e desafia" e "guardião que dá a insígnia" são do gênero, não de um jogo específico (ADR-017). Nomes, falas, arte e balão são nossos; o Auditor confere.

## 11. Fora deste módulo
- Vários mapas, rotas, eventos de história em JSON, diário e a tela dos Selos (Módulo 10).
- Campo de treino com desafios de revisão (RF-85): entra com as cidades, nos Módulos 10 e 12.
- Som, música e efeitos (Módulo 15).
- Itens, poções e lojas: não estão no escopo da 1.0.
