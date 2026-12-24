# Plano do Módulo 10 — Mundo da jornada

> Agente 1 (Arquiteto), 2026-12-24. Base: ROADMAP (Módulo 10), RF-04, RF-29, RF-80, RF-83, RF-86 a RF-88, ADR-017 (originalidade), ADR-018 (sem contas), ADR-020 (duelos), Módulos 3 (diálogo e flags), 6 (grade), 7 (save e menu) e 9 (duelos).

## 1. Objetivo
Transformar a vila num começo de **jornada**: sair por uma rota, voltar, ver cenas de história acontecerem e acompanhar o progresso no menu.

O módulo entrega as **ferramentas**, testadas com conteúdo de exemplo. O enredo de verdade, os mapas das 8 cidades e as falas finais ficam para os capítulos (Módulos 12 a 14), com aprovação sua a cada capítulo.

Proposta: dividir em **duas partes**, cada uma com auditoria e publicação próprias, como no 8a–8c.
- **10a — Eventos e rotas:** eventos de história em JSON, a Rota 1 e a ida e volta entre mapas.
- **10b — Menu da jornada:** telas de Selos, Conquistas e Diário no menu de pausa.

## 2. Parte 10a — Eventos de história (RF-86)

### 2.1 O que é um evento
Uma cena curta, escrita em JSON, que o mundo executa passo a passo. Durante a cena, o jogador não anda e o jogo não salva.

```json
{"id": "gabriel_rota",
 "map": "route_1", "trigger": {"enter": true},
 "if": {"not_flag": "x"},
 "steps": [
   {"turn": "hero", "to": "up"},
   {"move": "gabriel", "path": ["down", "down", "left"]},
   {"say": "gabriel_rota_1"},
   {"wait": 0.5},
   {"set_flag": "rota_1_aviso"}
 ]}
```

**Gatilhos:**
- `enter`: ao entrar no mapa;
- `step`: ao pisar num tile (`{"step": [x, y]}`);
- `flag`: quando uma flag liga, por exemplo depois de um diálogo ou de um duelo.

**Condições:** as mesmas do diálogo (`flag`, `not_flag`, `done`, `not_done`).

**Passos:**

| Passo | O que faz |
|---|---|
| `say` | mostra um diálogo do arquivo do mapa (as falas continuam nos diálogos, nunca no evento) |
| `move` | um NPC anda pela lista de direções, tile a tile |
| `turn` | o herói ou um NPC vira para uma direção |
| `wait` | espera de 0,1 a 3 segundos |
| `set_flag` / `clear_flag` / `open_door` | as mesmas ações do diálogo |
| `duel` | começa o duelo com o NPC indicado; o evento continua depois do fim do duelo |

**Regras:**
- Cada evento roda **uma vez só**. No fim, ele liga a flag `event.<id>`, que vai no save. Com `"repeat": true`, roda sempre que o gatilho e a condição valerem.
- **Fechar o app no meio** da cena: a flag ainda não foi ligada, então a cena recomeça do início na próxima vez. É o mesmo comportamento do duelo.
- Um NPC que andou num evento **fica onde parou** até sair do mapa. Para mudar o lugar dele de vez, o mapa usa variantes de NPC por flag (§2.3).

### 2.2 O verificador (evento inválido reprova o build)
O verificador confere `events.json`:
- campos conhecidos e id válido sem repetir;
- o mapa existe;
- o gatilho é válido, e o tile do `step` está dentro do mapa e pode ser pisado;
- passos conhecidos, de 1 a 40;
- o NPC do `move`, `turn` e `duel` existe no mapa;
- o diálogo do `say` existe no arquivo de diálogos do mapa;
- o duelo existe;
- `wait` entre 0,1 e 3;
- o caminho do `move` não sai do mapa nem atravessa parede, árvore ou objeto. A conferência é estática, pelo mapa sem os outros NPCs.

Cada regra ganha um exemplo inválido nos testes.

### 2.3 NPC que só aparece com uma flag
Hoje todo NPC está sempre no mapa. Vou adicionar `"if": {"flag": ...}` / `{"not_flag": ...}` ao NPC. Por exemplo, o Gabriel na entrada da rota só aparece depois que ela abre.

O verificador confere que dois NPCs que podem aparecer juntos não ocupam o mesmo tile.

### 2.4 Rota 1 e a ida e volta (RF-04, RF-80)
- **Mapa novo `route_1`:** uma rota curta, original (ADR-017), com árvores, pedras e um caminho. Tem 1 rival de exemplo e 1 evento de exemplo.
- **Saída na vila:** a estrada da vila termina na cerca da direita, no tile (29, 10). Ali entra uma **porta para a Rota 1**, trancada até a vitória sobre a Mestra Íris. Hoje o `on_win` dela liga a flag `route_1_open`; passa a ser `open_door: route_1`. A porta trancada mostra uma fala ("A passagem está fechada. A Mestra Íris guarda o caminho.").
- **Ida e volta:** as portas já levam a um `spawn` do outro mapa. O teste anda vila → rota → vila e confere que o herói volta para o tile da saída, de frente para a vila.
- **Fim provisório da rota:** a rota termina numa placa com a mensagem "Caminho em construção". A cidade do Selo 2 entra no Capítulo 2.

### 2.5 Conteúdo de exemplo (provisório)
- O nome da rota, o rival novo e as falas de exemplo são **provisórios**. Você aprova o texto final nos capítulos.
- O rival novo usa sprite gerado pelo nosso script, com um preset novo.

## 3. Parte 10b — Menu da jornada (RF-87, RF-88, RF-29)

### 3.1 Menu de pausa
Seis botões em grade de 2 colunas, para caber em 480×270: Continuar, Selos, Conquistas, Diário, Salvar e Voltar ao título.

Cada tela abre por cima do menu. O Voltar do Android e o Esc voltam ao menu.

### 3.2 Selos
- **Arquivo `journey.json`:** os 8 Selos, cada um com número, nome e conceito (Sequência, Repetição, Condição, Variáveis, Repetir enquanto, Lógica combinada, Procedimentos, Listas).
- **Tela:** 8 espaços. Selo ganho aparece colorido, com nome e conceito; Selo que falta aparece apagado, com "?".
- **Ícones:** desenhados pelos nossos scripts.
- **Origem:** os Selos já são flags (`seal.<n>`, Módulo 9).

### 3.3 Conquistas (RF-88, locais, sem ranking)
- **Arquivo `achievements.json`:** id, nome, descrição e condição.
- **Condições possíveis:** `flag`, `seals` (quantos Selos), `level` (nível mínimo), `done` (quantos desafios feitos) e `duels` (quantos duelos vencidos).
- **Ao ganhar:** a flag `ach.<id>` é ligada e o HUD mostra um aviso curto ("Conquista: Primeiro duelo vencido!"). O aviso aparece **uma vez só**, inclusive depois de carregar o save.
- **Tela:** lista com as conquistas ganhas e as que faltam. As que faltam mostram o nome e "?", nunca a forma de conseguir.
- **Conteúdo de exemplo:** cerca de 6 conquistas (primeiro desafio, primeiro duelo, nível 3, primeiro Selo, 10 desafios, saiu da vila).

### 3.4 Diário de conceitos (RF-29)
- **Arquivo `journal.json`:** id, título, explicação curta, exemplo em pseudocódigo pt-BR e a condição para liberar (flag ou desafio feito).
- **Tela:** lista de títulos; tocar num título abre o texto e o exemplo, com o mesmo realce de sintaxe dos desafios.
- **Ao liberar:** uma entrada nova mostra o aviso "Novo no Diário: Sequência".
- **Conteúdo de exemplo:** as entradas dos conceitos que a vila já ensina (sequência, repetição, condição, variáveis, procedimentos e listas). O texto passa pela sua aprovação nos capítulos.

### 3.5 O verificador
- Campos e ids das três telas; condições válidas, com o desafio, a flag ou o Selo existindo.
- Textos dentro do limite de cada tela.
- O exemplo do diário tem que passar no realce de pseudocódigo sem token desconhecido.

## 4. Save
- **Não muda o schema.** Eventos feitos (`event.*`), conquistas (`ach.*`) e Selos (`seal.*`) são flags.
- O limite de 2000 flags sobra com folga: a 1.0 terá algumas centenas.

## 5. Como fica no código

| Peça | Arquivo |
|---|---|
| Formato e checagem dos eventos (puro) | `scripts/logic/event_data.gd` (novo) |
| Execução dos eventos no mundo | `scenes/world/event_player.gd` (novo), chamado pelo `world.gd` |
| NPC com condição | `map_data.gd`, `world.gd` |
| Rota 1 | `scenes/world/route_1/route_1.json`, `dialogues/route_1.json` |
| Eventos de exemplo | `content/pt_BR/events.json` |
| Telas da jornada (10b) | `scenes/ui/journey/` (novas), `pause_menu.gd` |
| Conquistas (regra pura) | `scripts/logic/achievements.gd` (novo) |
| Conteúdo da jornada (10b) | `journey.json`, `achievements.json`, `journal.json` |
| Verificador | `content_linter.gd` (códigos novos `bad_event` e `bad_journey`) |

## 6. Testes
- **Eventos (unidade):** formato, cada passo, condição, rodar uma vez, `repeat`, e cada regra do verificador com um exemplo inválido.
- **Eventos (mundo, com teclas de verdade):**
  - o evento de entrada roda uma vez, também depois de salvar e carregar;
  - o evento de tile roda ao pisar;
  - o NPC anda e o herói vira;
  - o duelo dentro do evento continua a cena depois;
  - o jogo não salva no meio da cena;
  - fechar no meio faz a cena recomeçar.
- **Rotas:**
  - a porta da rota fica trancada antes da Íris e abre depois;
  - vila → rota → vila volta ao ponto de entrada;
  - o rival da rota funciona como o da vila;
  - o NPC com condição aparece e some com a flag.
- **10b:**
  - cada tela no pior caso em 480×270, com cliques de verdade e o Voltar;
  - a conquista é ganha uma vez e o aviso não se repete depois de carregar;
  - o diário libera a entrada e o exemplo passa no realce;
  - as telas mostram certo o que falta.
- **Mutações** com o vigia de memória, um Godot por vez, e **nenhum Godot meu rodando enquanto o Auditor audita**.
- **No aparelho:** tablet (60 FPS, toques, Voltar) e iPhone, este com você.

## 7. Critérios de aprovação
**10a:**
1. Nenhuma frase em `.gd`; todo texto de evento vem dos diálogos.
2. Evento inválido reprova o build, com um exemplo por regra.
3. A ida e volta entre mapas preserva o ponto de entrada.
4. O evento roda uma vez e não se repete depois de carregar.
5. Mutações pegas; GUT, verificador e build verdes; tablet a ≥ 30 FPS.

**10b:**
1. As três telas cabem em 480×270 com botões ≥ 48 pt, e o Voltar funciona.
2. A conquista e o aviso aparecem uma vez só.
3. O diário e os Selos refletem o save.
4. Conteúdo inválido reprova o build.
5. Mutações pegas; GUT, verificador e build verdes.

## 8. Riscos
- **Evento travar o jogo:** um passo que nunca termina, como um NPC preso. Por isso o caminho é conferido no verificador, e cada passo tem tempo máximo com registro no log. Se estourar, a cena termina, liga a flag e devolve o controle.
- **Tamanho:** por isso a divisão em 10a e 10b.
- **Originalidade (ADR-017):** cenas de "o mentor aparece e anda até o herói" são convenção do gênero. Mapas, nomes, falas e sprites são nossos, e o Auditor confere.

## 9. Fora deste módulo
- As cidades e os Selos 2 a 8 de verdade, com enredo aprovado: capítulos (Módulos 12–14).
- Opções (som e texto): Módulo 15.
- Regras de currículo (pré-requisito, ideia nova, tamanho): Módulo 11.
- Python: depois da 1.0 (ADR-019).
