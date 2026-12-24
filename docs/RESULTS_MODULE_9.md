# Resultados do Módulo 9 — Duelos de lógica

> Agente 2 (Desenvolvedor), 2026-12-23. Plano: `docs/PLAN_MODULE_9.md` (aprovado). Versão 0.9.0.

## 1. O que foi feito
- **Regra pura:**
  - `DuelRules`: Programar, Dica e Fugir; golpe 4, 6 e 8 por dificuldade; a dica e o erro dão a vez ao rival; fuga só contra rival; os desafios vão em ordem e voltam ao começo.
  - `Progression`: a tabela de níveis e a energia de 10 + 2 por nível.
  - `SightMath`: linha reta, cortada pelo primeiro tile bloqueado.
- **Conteúdo:**
  - `duels.json`, lido e conferido pelo `DuelData`: a rival Lia (alcance 4: sequência e ordem) e a Mestra Íris (guardiã do Selo 1: caminho, chaves e desvio; `on_win` liga `route_1_open`), só com desafios de lógica (M9-07);
  - 15 textos `duel_*` no `ui.json`;
  - sprites novos, gerados pelos nossos scripts (presets `lia` e `iris`).
- **Verificador** (código `bad_duel`):
  - campos e faixas;
  - herói de nível 1 aguenta 2 erros;
  - rival com `sight`, guardião com `seal` único;
  - de 2 a 6 desafios, existentes, com tela e sem repetir;
  - falas de até 180 caracteres e `on_win`.
  - No mapa: o NPC de duelo sem `dialogue`, com o mesmo sprite do duelo e com `facing` (se for rival); cada duelo com exatamente um NPC; o `rest` precisa ser um spawn.
- **Tela do duelo** (`DuelScreen`):
  - em cima, as barras dos dois (verde e laranja, com número) e o nível;
  - no meio, os dois sprites grandes, frente a frente, que piscam ao levar golpe;
  - abaixo, a linha de mensagem e os 3 botões.
  - A barra desce animada. O Voltar fecha o desafio, foge do rival ou avisa que não dá para fugir do guardião.
- **Modo duelo da tela de desafio:**
  - uma tentativa, sem Dica;
  - o acerto não conclui o desafio;
  - o erro mostra "O golpe de Lia acertou você." + o motivo + a explicação.
- **Mundo:**
  - O rival que vê o herói faz o herói parar no tile, mostra o balão "!", anda até ele, vira o herói e diz a fala de abertura.
  - Vitória: `duel.won.<id>`, experiência e, para a guardiã, `seal.1`, `on_win` e mensagem do Selo.
  - Derrota: tela escura e o herói acorda no descanso com energia cheia, sem perder nada.
  - Fuga: o rival volta para o lugar e só desafia de novo depois que o herói sai da vista.
  - O rival vencido só conversa. Durante o duelo não se salva.
- **Experiência:** cada desafio dá os seus pontos na primeira vez; vitória dá 30 (rival) ou 60 (guardião).
- **Save schema 2:** `xp`, `rest_map` e `rest_spawn`, com a migração 1 → 2. A casa é o descanso (`"rest": "entry"`).

## 2. Mudanças em relação ao plano
1. **Sprites da Lia e da Íris** foram gerados pelo `make-character.ps1` (CC BY 4.0, do projeto), e não tirados do Kenney. Ficam no mesmo estilo do herói e do Conselheiro e servem de retrato na caixa de diálogo. O balão "!" é desenhado em código.
2. **"O guardião abre a porta":** a vitória liga `route_1_open`, mas a porta da Rota 1 só existe no Módulo 10 (o mundo). O teste confere o `on_win` pela flag.
3. **Descanso inválido** (save editado apontando para um mapa que não existe): a derrota leva ao início. Foi encontrado e corrigido ao conferir o plano, com teste e mutação (X9).

## 3. Verificação
- **GUT:** 381 testes, todos passando. Os novos:
  - `test_duel_rules` (15);
  - `test_duel_world` (10);
  - `test_duel_screen` (3);
  - save schema 2 (3);
  - experiência (1);
  - verificador (2).
- **Verificador de conteúdo:** 0 erros. **Build:** `BUILD_GAME_OK` (Web e APK 0.9.0).
- **Mutações** (com o vigia de memória, um Godot por vez): 25 de 25 pegas.

  | Grupo | Mutações |
  |---|---|
  | regra | D1–D6 |
  | visão | S1–S2 |
  | nível | P1–P2 |
  | experiência | X1 |
  | mundo e tela | X2–X9 |
  | save | V1–V2 |
  | verificador | L1–L4 |

  Duas sobreviveram de início e viraram testes:
  - **X3:** a fuga não marcava o rival como ignorado. O teste agora anda o herói dentro da vista e depois para fora dela.
  - **X6:** o Voltar repetido logo depois de fechar o desafio. Agora há um teste com a tecla.
- **Tablet** (APK 0.9.0, por toques e com o Voltar do Android):
  - o save antigo (schema 1) migrou e abriu;
  - a Lia viu o herói, andou e desafiou;
  - o erro mostrou o golpe e a explicação, e o acerto tirou 4 da Lia;
  - o Voltar no desafio fechou só o desafio, e o Voltar no duelo fugiu, com a Lia voltando para o lugar;
  - **60 FPS** o tempo todo.
- **iPhone:** fica com o usuário, depois da publicação.

## 3b. Correções da auditoria (M9-01 a M9-07)
- **M9-01 (MÉDIO):** no duelo, com o Rodar já apertado, o Sair e o Voltar não apagam a tentativa: pulam a animação e a resposta decide o golpe (`answer_pending`/`finish_pending` no widget, conferidos no `close()` da tela). Teste com o Voltar de verdade no meio da animação. No tablet, o Voltar chega duas vezes (tecla e aviso do sistema): o segundo fechava a explicação antes de ela ser lida; agora é ignorado (teste e mutação R10). Conferido no tablet com a Mestra Íris.
- **M9-02:** a migração 1 → 2 recalcula a experiência pela soma dos pontos dos desafios já feitos (com teto). Testes na migração e no carregar o arquivo.
- **M9-03:** a vitória é salva na hora, antes da fala final.
- **M9-04:** testes para desafio de tipo sem tela, id inválido e 7 desafios.
- **M9-05:** teste de que trocar de mapa esquece a fuga.
- **M9-06:** subir de nível ao resolver um desafio no mundo mostra "Você subiu para o nível N!" quando o desafio fecha.
- **M9-07:** os duelos usam só desafios de lógica.
- **Depois da aprovação:** testes para M9-08 (aviso de nível guardado no duelo) e M9-09 (a animação vai até o fim); mutações N4 e N5 pegas. GUT: 389 testes.
- **Mutações das correções:** R1–R9, 9 de 9 pegas (inclui as duas que o Auditor viu sobreviver: tipo sem tela e `_ignored.clear()`).
- **GUT:** 388 testes passando; verificador com 0 erros; `BUILD_GAME_OK`.

## 4. Limites conhecidos
- Os números (golpes, energia, experiência) são uma primeira proposta, a revisar no playtest (Módulo 18).
- O rival anda em linha reta até o herói. Rotas e eventos de história ficam para o Módulo 10.
- Fechar o app no meio do duelo é como fugir. Contra a guardiã, basta falar com ela de novo.
