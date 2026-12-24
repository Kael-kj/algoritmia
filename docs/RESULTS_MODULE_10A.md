# Resultados do Módulo 10a — Eventos de história e rotas

> Agente 2 (Desenvolvedor), 2026-12-24. Plano: `docs/PLAN_MODULE_10.md` (aprovado, parte 10a). Versão 0.10.0.

## 1. O que foi feito
- **Eventos (`EventData`, puro):**
  - lê e confere `events.json`: gatilhos `enter` e `step`; condições do diálogo mais `won`/`not_won`; passos `say`, `move`, `turn`, `wait`, `set_flag`, `clear_flag`, `open_door` e `duel`; `repeat`;
  - o caminho do `move` é simulado contra o terreno do mapa, seguindo a posição do NPC de um passo para o outro;
  - o `say` não aceita diálogo que abre desafio;
  - nenhuma fala no evento: o texto vem dos diálogos do mapa.
- **Execução (`EventPlayer`):**
  - roda o primeiro evento que vale ao entrar no mapa ou ao pisar no tile;
  - durante a cena, o herói não anda, não interage, não abre o menu, nenhum rival desafia e o jogo não salva;
  - no fim liga `event.<id>` e salva;
  - interrompida (derrota ou fuga num duelo da cena, app fechado), roda de novo.
  - O NPC que anda leva o bloqueio do tile junto e para se o caminho estiver ocupado (pelo herói, por exemplo).
- **NPC com condição:** `"if"` no NPC do mapa; ele só aparece quando a condição vale.
- **Bloqueio de tiles:** `MapData.blocks_terrain` (só o terreno) + os NPCs e objetos montados agora (`World.blocked`).
- **Rota 1:**
  - mapa `route_1` (24×12), com o rival Caio (provisório, sprite pelo nosso script) e uma placa "Caminho em construção" no fim;
  - a passagem da vila (29, 10) é uma porta trancada até a vitória sobre a Mestra Íris, cujo `on_win` passou de `set_flag: route_1_open` para `open_door: route_1`;
  - porta nas laterais: quem chega olha para dentro do mapa.
- **Conteúdo de exemplo (provisório):**
  - cena de entrada: o Gabriel anda até o herói, fala e sai do caminho; depois some da rota (NPC com condição);
  - cena de tile: "Você ouve passos mais adiante".
- **Verificador:** código novo `bad_event`, com exemplo inválido em `tests/fixtures/content/invalid/bad_event.json`.

## 2. Mudanças em relação ao plano
1. **Sem o gatilho `flag`.** Ele exigiria guardar eventos pendentes enquanto uma conversa, um desafio ou um duelo estão abertos. Os gatilhos `enter` e `step` com condição de flag cobrem os mesmos casos, com menos risco.
2. **NPCs nunca dividem tile**, nem com condições diferentes. É uma regra mais simples e mais forte que "dois NPCs que podem aparecer juntos".
3. **Placa examinável:** o objeto `sign` entrou nos `TileCatalog.PROPS` (mesma arte do Tiny Town que o mapa já usa).

## 3. Verificação
- **GUT:** 406 testes, todos passando. Os novos:
  - `test_event_data` (8): um exemplo inválido por regra, mais de 30 casos;
  - `test_event_world` (9), com teclas de verdade;
  - fixture `bad_event`.
- **Verificador de conteúdo:** 0 erros. **Build:** `BUILD_GAME_OK` (Web e APK 0.10.0).
- **Mutações** (vigia de memória, um Godot por vez): E1–E19, **19 de 19 pegas**. Duas sobreviveram de início e viraram testes:
  - **E11:** a direção ao chegar por porta lateral. O teste segurava a tecla, que virava o herói; agora chega pela porta sem tecla.
  - **E14:** os controles ficavam presos depois de uma fala da cena, sem teste. Agora há asserção de que continuam presos até o fim.
- **Capturas** em 1920×1200 (`tests/tools/shot_route.tscn`): passagem trancada, chegada com o Gabriel andando, fala, fim da cena, placa e volta à vila.
- **Tablet** (APK 0.10.0, toques): o save de antes abriu; a passagem trancada para o herói e mostra o aviso; **60 FPS**. A rota em si não foi jogada no tablet, porque o save de teste ainda não venceu a Mestra Íris; ela está coberta pelos testes e pelas capturas.
- **iPhone:** com o usuário, depois da publicação.

## 3b. Correções da auditoria (M10A-01 a M10A-05)
- **M10A-01 (ALTO):** um save da 0.9.0 que venceu a Mestra Íris ficava com a passagem trancada para sempre, porque o `on_win` mudou de `set_flag` para `open_door`. Agora, ao carregar o save, toda porta do `on_win` de um duelo já vencido é aberta de novo. Só portas: abrir é idempotente e nenhuma porta volta a trancar, mas o enredo pode desligar flags. Teste com um save "da 0.9.0" passando pela passagem.
- **M10A-02:** o `move` não pode terminar numa porta, num ponto de chegada nem no tile de outra cena, que prenderiam o herói.
- **M10A-03:** o caminho do `move` não atravessa objeto examinável (a placa).
- **M10A-04:** `won`/`not_won` citam um duelo que existe, conferido pelo verificador com o `duels.json`.
- **M10A-05 (desvio do plano §8):** o tempo máximo por passo existe só no `wait`. Os outros passos têm fim garantido: o `move` é limitado pelo caminho e para se o tile estiver ocupado, o `say` depende do toque, e o `duel` sempre termina em `_end_duel`, que emite `duel_ended` em todos os ramos.
- **Mutações das correções:** F1–F7, 7 de 7 pegas (F7, o verificador sem os duelos, virou teste com o conteúdo real).
- **GUT:** 413 testes passando.
- **Re-auditoria: APROVADO.** Os 2 BAIXOS novos (M10A-06: só a vitória reabre a porta; M10A-07: só os `open_door` do `on_win` são reaplicados) viraram testes; as mutações G2 e G3 do Auditor agora são pegas.
- **Tablet com o APK corrigido:** vitória sobre a Mestra Íris (nível 2, Selo 1), passagem aberta, cena do Gabriel, aviso do tile e desafio do Caio, tudo a 60 FPS.

## 4. Limites conhecidos
- A passagem trancada aparece como estrada aberta; só a fala diz que está fechada. A arte de portão fica para os capítulos.
- O mapa da rota é menor que a tela do tablet, como a casa: aparece a borda cinza.
- Nomes, falas e o rival Caio são provisórios (o texto final passa pelo usuário nos capítulos).
