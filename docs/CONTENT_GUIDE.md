# Guia de conteúdo

Como escrever desafios, diálogos e mapas do Algoritmia. Todo texto que o jogador lê fica em `game/content/pt_BR/` (ou nos JSON de mapa), **nunca** em `.gd`.

O **verificador de conteúdo** (`scripts/logic/content_linter.gd`) confere tudo isto. Ele roda:
- no build local: `powershell -NoProfile -ExecutionPolicy Bypass -File tools\build-game.ps1`;
- só ele, mais rápido: `godot --headless --path game res://tests/tools/lint_content.tscn`;
- no CI, a cada push (passo "Verificador de conteúdo"). Conteúdo inválido reprova o CI e o deploy.

O passo reprova se houver erro de conteúdo **ou** se o Godot imprimir `SCRIPT ERROR` (o Godot sai com código 0 mesmo assim; `tools/ci-godot.sh` e o `build-game.ps1` conferem o log). Rodando a ferramenta direto, confira também o log.

Cada erro sai assim: `[codigo] onde: o que está errado`. A lista de códigos está na seção 7.

## 1. Arquivos

| Arquivo | O que tem |
|---|---|
| `content/pt_BR/manifest.json` | Versões e a lista de regiões e de arquivos de diálogo. Todo arquivo das pastas precisa estar listado (e vice-versa). |
| `content/pt_BR/regions/<regiao>.json` | Os desafios de uma região. O nome do arquivo é o id da região. |
| `content/pt_BR/dialogues/<arquivo>.json` | Falas dos NPCs (formato no `DialogueRunner`). |
| `content/pt_BR/ui.json` | Textos da interface (botões, frases de certo/errado) e o mentor que fala as dicas (`mentor: {name, sprite}`). Todas as chaves de `ContentLinter.UI_KEYS` são obrigatórias, até 80 caracteres. |
| `scenes/world/<mapa>/<mapa>.json` | Mapas (formato no `MapData`). |

```json
{
  "schema_version": 1,
  "content_version": 1,
  "regions": ["tutorial"],
  "dialogues": ["village"]
}
```

- `schema_version`: versão do formato. Só muda quando o formato muda (com migração).
- `content_version`: **aumente a cada publicação que mude desafios**. O save do jogador guarda esse número (Módulo 7).

## 2. Região

```json
{
  "schema_version": 1,
  "region": "tutorial",
  "name": "Tutorial",
  "challenges": [ ... ]
}
```

`region` usa só `a-z`, `0-9` e `_` e é igual ao nome do arquivo. `name` é opcional (até 40 caracteres).

## 3. Campos comuns a todo desafio

| Campo | Regra |
|---|---|
| `id` | `<lingua>.<regiao>.<conceito>.<nnn>`, ex.: `py.tutorial.print.001`. Prefixos: `lg` (lógica), `py`, `cs`, `kt`. A 2ª parte é a região. A 3ª parte é livre (não precisa estar em `concepts`). **Imutável** depois de publicado: o progresso e o ranking dos jogadores apontam para ele. |
| `rev` | Inteiro ≥ 1. Corrigiu o texto de um desafio publicado? Aumente o `rev` e mantenha o `id`. |
| `language` | `logica`, `python`, `csharp` ou `kotlin` (C# e Kotlin ficam fora do MVP; hoje só nas fixtures de teste). |
| `type` | Um dos tipos da seção 4. |
| `difficulty` / `points` | Tabela fixa (ADR-016): 1 → 10, 2 → 20, 3 → 30. |
| `ranked` | `true` conta para o ranking. `build_program` usa `false` (não há ranking, ADR-018). |
| `concepts` | Lista de ids sem repetição (`print`, `variavel`, `laco_for`...). |
| `prompt` | Enunciado, até 240 caracteres. No tom épico do jogo. |
| `explanation` | Mostrada depois da resposta, até 300 caracteres. Explica o **porquê**. |
| `hints` | 1 a 3 dicas, até 180 caracteres cada (cabem na caixa de diálogo). Quem fala é o Conselheiro Gabriel: acolher o erro e dar um próximo passo (ADR-015). Da mais leve para a mais direta. |

Qualquer campo fora da lista é erro (`unknown_field`): pega erro de digitação.

**Código** (`code` e as linhas de `lines`), nas quatro linguagens:
- 4 espaços por nível de indentação, sem tabulação, sem `\r`, sem espaço no fim da linha;
- até 12 linhas de até 60 caracteres (cabe na tela do celular);
- aspas abertas e fechadas na mesma linha, exceto os textos de várias linhas de cada linguagem: `"""` e `'''` (Python), `"""` (Kotlin), `@"..."` e `"""` (C#);
- comentário de bloco `/* ... */` (C# e Kotlin) precisa fechar;
- `[__]` só em `fill_blanks`;
- parênteses, colchetes e chaves balanceados (o que estiver dentro de textos entre aspas e de comentários `#`, `//` ou `/* */` não conta). Não vale para `find_bug`, em que o erro pode ser justamente um parêntese faltando.

**Pseudocódigo pt-BR** (`"language": "logica"`, Módulo 5c). As palavras ficam em `scripts/logic/pseudo_lang.gd`, lista única usada pela cor e, a partir do Módulo 8a, pelo simulador:
- palavras-chave: `se`, `senão`, `então`, `repita`, `vezes`, `enquanto`, `faça`, `fim`, `e`, `ou`, `não`, `verdadeiro`, `falso`, `procedimento`, `retorne`, `para`, `cada`, `em`;
- comandos do herói: `andar`, `virar`, `pegar`, `abrir`, `falar`, `mostrar` (e qualquer nome seguido de `(`, como `destrancar(porta)`);
- comentário com `#` até o fim da linha; texto entre aspas duplas `"..."`; nomes com acento valem (`posição`).

**Cores** (Módulo 5c): o código de lógica e de Python aparece colorido no painel, nas lacunas, no ordenar e no achar o bug. As opções de "prever a saída" ficam sem cor, porque são a saída do programa. C# e Kotlin ficam sem cor (FUT).

## 4. Tipos

### 4.1 `multiple_choice`: múltipla escolha
2 a 4 opções com ids `a` a `d`; `code` é opcional.
```json
{
  "id": "lg.tutorial.sequencia.001", "rev": 1, "language": "logica",
  "type": "multiple_choice", "difficulty": 1, "points": 10, "ranked": true,
  "concepts": ["sequencia"],
  "prompt": "Qual é o primeiro passo para atravessar uma porta trancada?",
  "options": [
    {"id": "a", "text": "Destrancar a porta"},
    {"id": "b", "text": "Atravessar a porta"}
  ],
  "answer": {"option": "a"},
  "explanation": "Antes de abrir e atravessar, a porta precisa ser destrancada.",
  "hints": ["Lembre do que aconteceu com a porta da casa, lá na vila."]
}
```

### 4.2 `predict_output`: prever a saída
Igual à múltipla escolha, com `code` obrigatório.
```json
{
  "type": "predict_output",
  "code": "nome = \"Ada\"\nprint(\"Olá, \" + nome)",
  "options": [{"id": "a", "text": "Olá, Ada"}, {"id": "b", "text": "Olá, nome"}],
  "answer": {"option": "a"}
}
```

### 4.3 `fill_blanks`: completar lacunas
Cada lacuna é `[__]` no código. `answer.blanks` traz, na ordem, o id do token de cada lacuna. Sobra pelo menos um token como distrator.
```json
{
  "type": "fill_blanks",
  "code": "vidas = [__]\nvidas = vidas [__] 1\nprint(vidas)",
  "tokens": [
    {"id": "t3", "text": "3"}, {"id": "t2", "text": "2"},
    {"id": "t_menos", "text": "-"}, {"id": "t_mais", "text": "+"}
  ],
  "answer": {"blanks": ["t3", "t_menos"]}
}
```
Confira que só uma combinação de tokens dá o resultado pedido: o validador aceita apenas a de `answer`. No jogo, a mesma ficha pode ir em mais de uma lacuna (as fichas não saem do banco), e o jogador não vê qual lacuna errou. Cada ficha tem no máximo 24 caracteres (`text_too_long`), para caber nos botões lado a lado.

### 4.4 `order_lines`: ordenar linhas
2 a 12 linhas. `answer.order` usa cada linha uma vez. `alternatives` (opcional) lista outras ordens também corretas. A indentação faz parte do texto da linha. Pelo menos uma ordem precisa estar errada: se `order` mais `alternatives` cobrem todas as ordens possíveis, o verificador reprova (`bad_answer`), porque o desafio começaria resolvido.
```json
{
  "type": "order_lines",
  "lines": [
    {"id": "l1", "text": "pegar(mapa)"},
    {"id": "l2", "text": "pegar(cantil)"},
    {"id": "l3", "text": "sair(casa)"}
  ],
  "answer": {"order": ["l1", "l2", "l3"], "alternatives": [["l2", "l1", "l3"]]}
}
```
O jogo embaralha as linhas, nunca começando numa ordem certa; não é preciso escrevê-las fora de ordem. O jogador arrasta pela alça ou toca numa linha e depois no destino.

### 4.5 `find_bug`: achar o bug
`answer.line` é a linha com o erro. Opcional: `fixes` (2 a 4 opções `a`–`d`) e `answer.fix`, para o jogador também escolher o conserto. Um vem sempre com o outro. No jogo, com `fixes`, o jogador primeiro acha a linha e depois escolhe o conserto.
```json
{
  "type": "find_bug",
  "lines": [
    {"id": "l1", "text": "for i in range(3):"},
    {"id": "l2", "text": "print(\"Passo\", i)"}
  ],
  "fixes": [
    {"id": "a", "text": "    print(\"Passo\", i)"},
    {"id": "b", "text": "print(\"Passo\" i)"}
  ],
  "answer": {"line": "l2", "fix": "a"}
}
```

### 4.6 `build_program`: montar o programa (Módulos 8a a 8c)
O aluno monta um programa com blocos, aperta **Rodar** e vê o herói executar numa grade pequena. Vale **qualquer** programa que cumpra o objetivo em todos os cenários. Só em `logica`.

```json
{
  "id": "lg.tutorial.chaves.001", "rev": 1, "language": "logica", "type": "build_program",
  "difficulty": 1, "points": 10, "ranked": false, "concepts": ["repeticao"],
  "prompt": "Pegue as 3 chaves e chegue à bandeira usando no máximo 5 blocos.",
  "blocks": ["andar", "pegar", "repita"],
  "max_blocks": 5,
  "scenarios": [{"rows": ["########", "#HKKK.G#", "########"], "facing": "right"}],
  "solution": [{"do": "repita", "times": 3, "body": [{"do": "andar"}, {"do": "pegar"}]},
               {"do": "andar"}, {"do": "andar"}],
  "explanation": "...", "hints": ["..."]
}
```

- **`blocks`**: a paleta, sem repetir: `andar`, `virar` (dá os dois botões, à esquerda e à direita), `pegar`, `repita`.
- **`scenarios`**: de 1 a 4 grades de até 8×6. Letras: `#` árvore, `.` grama, `H` herói (um só), `K` chave, `G` bandeira (no máximo uma). `facing`: `up`, `down`, `left` ou `right`.
- **Objetivo**, tirado da grade: com `G`, o programa precisa **terminar** na bandeira; com `K`, precisa pegar **todas** as chaves; com os dois, as duas coisas.
- **`max_blocks`** (opcional): limite de blocos; o `repita` conta 1 + o corpo. Serve para pedir o `repita`.
- **`solution`**: obrigatória. O verificador **roda** a solução em todos os cenários e reprova (`bad_program`) se ela não cumprir o objetivo, usar bloco fora da paleta ou passar de `max_blocks`. Não existe `answer`: a resposta do aluno é o programa dele.
- **Blocos**: `{"do": "andar"}`, `{"do": "virar", "to": "esquerda"|"direita"}`, `{"do": "pegar"}`, `{"do": "repita", "times": 2..9, "body": [...]}` (até 4 níveis).
- **Regras do simulador**: bater numa árvore, numa pessoa da fila (8c) ou na borda, ou pegar onde não há chave, para o programa. Mais de 500 passos também para (laço que não acaba).

#### Peças do Módulo 8b: condição, enquanto e variáveis
```json
{
  "blocks": ["andar", "se", "enquanto", "atribuir"],
  "sensors": ["ha_moeda", "na_bandeira"],
  "variables": ["moedas"],
  "scenarios": [
    {"rows": ["########", "#HM.M.G#", "########"], "facing": "right", "expect": {"moedas": 2}},
    {"rows": ["########", "#H.MMMG#", "########"], "facing": "right", "expect": {"moedas": 3}}
  ],
  "solution": [{"do": "enquanto", "cond": {"not": {"sense": "na_bandeira"}}, "body": [
    {"do": "andar"},
    {"do": "se", "cond": {"sense": "ha_moeda"}, "then": [{"do": "atribuir", "var": "moedas", "add": 1}]}]}]
}
```
- **Blocos novos** em `blocks`: `se`, `enquanto` e `atribuir`.
  - `{"do": "se", "cond": C, "then": [...], "else": [...]}`: o `else` é opcional.
  - `{"do": "enquanto", "cond": C, "body": [...]}`.
  - `{"do": "atribuir", "var": nome, "value": 0..9}` ou `{"do": "atribuir", "var": nome, "add": 1 | -1}`.
- **`sensors`** (obrigatório com `se` ou `enquanto` quando não há `variables`): quais sensores aparecem no painel de condição, sem repetir. São eles:
  - `frente_livre`: o tile à frente não é árvore nem borda;
  - `ha_chave`: há chave no tile do herói;
  - `ha_moeda`: há moeda no tile do herói;
  - `na_bandeira`: o herói está na bandeira.
- **`variables`** (obrigatório com `atribuir`): até 2 nomes, em minúsculas e sem acento, com até 12 letras, números ou `_`. Não pode ser palavra da linguagem. Cada variável começa em 0.
- **Condição `C`**: no máximo **2 partes**, cada uma com `não` opcional:
  - `{"sense": s}` ou `{"var": nome, "op": "="|"<"|">", "value": 0..9}`;
  - `{"not": parte}`;
  - `{"and": [parte, parte]}` ou `{"or": [parte, parte]}`.
- **Letra nova na grade:** `M` (moeda). A moeda não é recolhida: serve para contar.
- **`expect`** no cenário (opcional): o valor final de cada variável, de 0 a 99. Também conta como objetivo, então uma grade só com `expect` (sem `G` nem `K`) é válida. Use **cenários com valores diferentes**, para que `moedas ← 3` direto não funcione.
- **Contagem de passos:** cada bloco executado conta 1, **inclusive cada teste de condição**. O limite é **500**, e assim até um `enquanto` vazio que nunca termina é encerrado.
- O verificador também reprova (`bad_program`) a solução que usa sensor ou variável que o desafio não libera, ou um `expect` com variável não declarada. Nomes inválidos ou repetidos em `sensors` e `variables` dão `bad_type`.
- **Enunciado curto:** num desafio com a paleta em 2 linhas (muitos blocos) e grade de 5 ou 6 linhas, escreva o enunciado em **uma linha** (até uns 60 caracteres). Com 2 linhas, em celulares de 270 de altura, a tela rola um pouco (a grade e os botões continuam à vista).
- **Na tela:**
  - um `se` ou `enquanto` novo já abre o painel de condição;
  - os botões **Condição** e **senão** agem na linha escolhida;
  - com vários cenários, o botão **Mapa** troca a grade mostrada;
  - com muitos botões, a paleta passa a ter 2 linhas: os blocos em cima e as ações embaixo.

#### Peças do Módulo 8c: procedimentos e listas
```json
{
  "blocks": ["andar", "virar", "repita", "para_cada", "entregar"],
  "procedures": ["contornar"],
  "list_name": "pedidos",
  "item_name": "pedido",
  "scenarios": [
    {"rows": ["........", "H.#..#..", "#P##P###"], "facing": "right", "list": [2, 1]},
    {"rows": ["........", "H.#..#..", "#P##P###"], "facing": "right", "list": [0, 3]}
  ],
  "solution": [
    {"do": "definir", "name": "contornar", "body": [ ... ]},
    {"do": "para_cada", "body": [
      {"do": "andar"}, {"do": "virar", "to": "direita"},
      {"do": "repita", "times": "pedido", "body": [{"do": "entregar"}]},
      {"do": "virar", "to": "esquerda"}, {"do": "chamar", "name": "contornar"}]}
  ]
}
```
- **`procedures`** (opcional): até 2 nomes de procedimento, com as mesmas regras de nome das variáveis. **O nome vem do desafio**: a criança não digita.
  - Na tela, cada procedimento já aparece no topo do programa como `definir contornar / fim`, vazio e sem poder ser apagado; a paleta ganha o bloco `contornar`.
  - Na solução: `{"do": "definir", "name": n, "body": [...]}` no topo (um por procedimento, todos obrigatórios) e `{"do": "chamar", "name": n}` onde for usado. `definir` e `chamar` **não** entram em `blocks`.
  - Um procedimento não chama outro nem a si mesmo.
  - **Contagem de blocos:** a linha `definir` não conta, e o corpo conta uma vez só, por mais que seja chamado. Use `max_blocks` para que repetir o trecho à mão não caiba.
  - O corpo conta os próprios níveis a partir de 1 (até 4).
- **Lista** (`para_cada` em `blocks`, junto com `list_name` e `item_name`, obrigatórios e com nomes diferentes de tudo o mais):
  - cada cenário precisa de `"list"`, com de 1 a 6 números de 0 a 9;
  - `{"do": "para_cada", "body": [...]}` percorre a lista do começo ao fim, e a variável do laço (`pedido`) vale o item da vez;
  - dentro do `para_cada`, `pedido` vale como número do `repita` (`"times": "pedido"`) e nas comparações; fora dele, não existe. Um `para_cada` não fica dentro de outro.
- **Letra nova na grade:** `P`, uma pessoa da fila (é parede). Com `P` na grade, o objetivo inclui a fila: a N-ésima pessoa, em **ordem de leitura** (linha por linha, da esquerda para a direita), precisa receber **exatamente** `list[N]`. O número de `P` tem de ser igual ao tamanho da lista.
- **`entregar`** dá 1 item à pessoa **da frente**. Sem ninguém na frente, o programa para.
- **Paleta que cabe na tela:** o verificador mede a linha de blocos (cerca de 7 px por letra do rótulo + 10 de borda, com 3 entre botões) e reprova (`bad_type`) acima de **460 px**. Na prática: até 7 blocos com nomes de procedimento de até 9 letras, ou 8 blocos curtos.
- O verificador reprova (`bad_program`) a solução com procedimento ou lista fora das regras acima, e o cenário com lista inválida ou com fila de tamanho diferente da lista.

## 5. Diálogos

Formato completo no topo de `scripts/logic/dialogue_runner.gd`. Regras:
- fala de até 180 caracteres (3 linhas da caixa); fala sem `who` é do narrador;
- a última variante não tem condição (é a padrão);
- condições da variante: `flag` / `not_flag` (flag ligada ou não) e `done` / `not_done` (desafio concluído ou não, pelo id do desafio);
- ações: `set_flag`, `clear_flag`, `open_door` e `start_challenge` (abre a tela do desafio quando a conversa termina). O verificador confere que os desafios citados em `start_challenge`, `done` e `not_done` existem;
- para uma sequência de desafios, use uma variante por desafio com `not_done`, na ordem, e uma última sem condição (exemplo: `dialogues/house.json`, a Pedra do Selo);
- falantes com `sprite` precisam ter a folha em `assets/art/characters/<sprite>.png`.

Tom: épico e acolhedor. O Conselheiro Gabriel nunca ridiculariza um erro e termina com um próximo passo (ADR-015).

## 6. Mapas

Formato no topo de `scripts/logic/map_data.gd`. Além das regras do `MapData`, o verificador confere entre arquivos:
- a porta leva a um mapa que existe, e o `spawn` existe nesse mapa;
- o arquivo de `dialogues` do mapa existe; os diálogos de NPCs e de portas trancadas existem nele;
- o sprite de cada NPC existe.
- objetos que se examinam (`props`: `{id, sprite, cell, dialogue}`, sprite de `TileCatalog.PROPS`) têm o diálogo no arquivo do mapa; o botão mostra "Examinar".

## 6a. Duelos (Módulo 9)

Arquivo `content/pt_BR/duels.json`, formato no topo de `scripts/logic/duel_data.gd`. Regras do verificador (código `bad_duel`, e `bad_map` no lado do mapa):
- `kind`: `rival` (desafia ao ver o herói, precisa de `sight` de 1 a 5) ou `guardian` (o herói fala com ele, precisa de `seal` de 1 a 8, sem `sight`; cada Selo vem de um guardião só);
- `energy` de 8 a 30 e `attack` de 2 a 5, com o herói de nível 1 aguentando **2 erros** (na prática, `attack` até 4);
- `challenges`: de 2 a 8 desafios que existem e têm tela, sem repetir, **só do duelo** (Módulo 10c): nenhum terminal (`start_challenge`) nem outro duelo pode usar o mesmo desafio. Use ids `lg.<região>.duelo_<nome>.NNN`. O mínimo é `acertos para vencer + 1`, ou seja, `ceil(energy ÷ golpe da menor dificuldade da lista) + 1` (`DuelRules.min_challenges`): assim uma luta nunca repete desafio e a revanche começa num ponto sorteado. Errar repete o mesmo desafio; só o acerto passa para o próximo. Desafio de duelo não liga `done.` e não conta nas Conquistas. Com energia alta, o mínimo pode passar de 8 (por exemplo, energia 30 só com dificuldade 1 pede 9): use desafios de dificuldade 2 ou mais, ou menos energia (M10C-03). No duelo, o erro não mostra a explicação (o mesmo desafio volta); ela aparece no acerto, então escreva a explicação como fechamento, e a dica como empurrão. Em `order_lines`, aceite em `alternatives` toda ordem que também faça sentido; Prefira desafios curtos (um "montar o programa" longo cansa no meio de um duelo) e só com conceitos já ensinados antes do duelo;
- falas `intro`, `win`, `lose` e `after` (até 180 caracteres), ditas pelo próprio rival; `name` até 16 letras;
- `on_win`: ações do diálogo (`set_flag`, `clear_flag`, `open_door`), sem `start_challenge`;
- no mapa, o NPC usa `"duel": "<id>"` (sem `dialogue`), o mesmo `sprite` do duelo e, se for rival, um `facing` explícito (para onde ele olha). Cada duelo tem exatamente um NPC;
- um mapa pode marcar o ponto de descanso com `"rest": "<spawn>"`: depois de uma derrota, o herói acorda no último descanso visitado.

Números do duelo (golpe 4/6/8 por dificuldade, energia 10 + 2 por nível, experiência 30/60 por vitória) ficam em `duel_rules.gd` e `progression.gd`.

## 6b. Eventos de história (Módulo 10a)

Arquivo `content/pt_BR/events.json`, formato no topo de `scripts/logic/event_data.gd`. Uma cena curta que o mundo roda passo a passo; durante ela o herói não anda e o jogo não salva. Regras do verificador (código `bad_event`):
- `trigger`: `{"enter": true}` (ao entrar no mapa) ou `{"step": [x, y]}` (ao pisar num tile que se pisa);
- `if`: as condições do diálogo (`flag`, `not_flag`, `done`, `not_done`) e também `won` / `not_won` (id de duelo);
- passos (de 1 a 40): `say` (diálogo do arquivo do mapa, que não pode abrir desafio), `move` (NPC do mapa e de 1 a 20 direções; o caminho não sai do mapa nem atravessa árvore, pedra ou parede), `turn` (`hero` ou NPC, com `to`), `wait` (0,1 a 3 s), `set_flag` / `clear_flag` / `open_door` e `duel` (NPC com duelo);
- **nenhuma fala no evento**: o texto mora nos diálogos;
- o evento roda **uma vez** (liga a flag `event.<id>` no fim). Com `"repeat": true`, roda sempre que valer. Se a cena for interrompida (derrota no duelo, app fechado), ela roda de novo.

NPC com condição: no mapa, `"if": {...}` (as mesmas condições) faz o NPC aparecer só quando vale. Ex.: o Gabriel da Rota 1 some depois da cena (`not_flag`). Um NPC que andou numa cena fica onde parou até sair do mapa.

Portas nas laterais: quem chega por um spawn com uma porta ao lado olha para o lado oposto (para dentro do mapa).

## 6c. Selos, Conquistas e Diário (Módulo 10b)

Três arquivos em `content/pt_BR/`, conferidos pelo código `bad_journey`:

- **`journey.json`**: `{"seals": [...]}` com exatamente 8 Selos, em ordem: `n` (1 a 8), `name` (até 20 caracteres) e `concept` (até 18). Os Selos ganhos são as flags `seal.<n>` do Módulo 9.
- **`achievements.json`**: `{"achievements": [...]}`, cada uma com `id`, `name` (até 32), `description` (até 80) e `when` com **uma** condição:
  - `{"flag": "x"}`;
  - `{"seals": n}` (1 a 8);
  - `{"level": n}` (2 até o nível máximo);
  - `{"challenges": n}` (desafios feitos);
  - `{"duels": n}` (duelos vencidos).
  Ganhar liga a flag `ach.<id>`. A flag da condição precisa ser ligada por algum conteúdo (um `set_flag`) ou pelo próprio jogo (`event.<id>`, `duel.won.<id>`, `seal.<n>`, `door_open.<id>` ou `done.<id>`). A tela mostra o nome das que faltam, com "?" no lugar da descrição.
- **`journal.json`**: `{"entries": [...]}`, cada uma com `id`, `title` (até 28), `text` (até 240), `example` (pseudocódigo, até 8 linhas) e `if` com **uma** condição: `{"flag": "x"}` ou `{"done": "<id do desafio>"}`. Liberar liga a flag `journal.<id>`. O exemplo passa pelas mesmas regras do código de um desafio de lógica (indentação de 4 espaços, aspas duplas, nada sem fechar).

O aviso de conquista e o de entrada nova saem uma vez só, quando o herói fica livre. O progresso que já vinha no save de uma versão anterior é ganho sem aviso.

## 6d. Currículo e guia pedagógico (Módulo 11)

Arquivo `content/pt_BR/curriculum.json`, formato no topo de `scripts/logic/curriculum_data.gd`. Ele tem duas partes:

- **`seals`:** os 8 Selos, na ordem do ADR-019. Cada um diz:
  - os conceitos que apresenta (o primeiro é o principal);
  - os blocos, as condições (`var`, `and`, `or`) e as palavras-chave do pseudocódigo que libera;
  - o tamanho máximo da solução (`max_size`, em blocos no montar o programa e em linhas nos outros tipos).
- **`journey_order`:** a lista, em ordem, dos desafios que o aluno encontra (terminais e duelos), cada um com o seu Selo. O Selo nunca volta.

**Regras do verificador** (código `bad_curriculum`), só para os desafios da `journey_order`:

| Regra | Reprova |
|---|---|
| Pré-requisito | conceito de um Selo depois do Selo do desafio, ou conceito fora do currículo |
| Uma ideia nova | mais de 1 conceito que nenhum desafio anterior da ordem usou |
| Tamanho | solução maior que o `max_size` do Selo |
| Queda de dificuldade | dificuldade que cai mais de 1 entre dois desafios seguidos |
| Guardião | duelo de guardião do Selo n com desafio de Selo maior que n |
| Ordem | desafio inexistente, repetido, de outra linguagem que não `logica`, ou Selo que volta |

Os conceitos de um desafio são os declarados em `concepts` **mais** os que saem do que ele usa, e contam como o conceito principal do Selo que os libera:
- os blocos da paleta e da solução, inclusive os aninhados;
- as condições compostas;
- as palavras-chave do código, fora de texto entre aspas e de comentário. Isso vale no código, nas linhas, nos consertos, no completar (com as fichas **da resposta** nas lacunas) e na opção **certa** da escolha quando ela é código, ou seja, quando tem um comando e uma palavra-chave. Prosa na opção não conta.

Assim, um `se` escondido num desafio de sequência é pego. Toda palavra-chave do pseudocódigo tem um Selo, menos `fim`, que fecha todos os blocos: `não`, `verdadeiro` e `falso` são do Selo 3. A queda de dificuldade só conta **dentro** do mesmo Selo, então um Selo novo pode recomeçar no 1.

### Como escrever um Selo
1. **Ver → praticar → criar.**
   - **Ver:** primeiro, um desafio que mostra a ideia (múltipla escolha ou ordenar).
   - **Praticar:** depois, desafios curtos que usam a ideia.
   - **Criar:** no fim, um montar o programa avaliado pelo objetivo, em que qualquer solução que funcione vale.
2. **Uma ideia nova por desafio.** Apresente `sequencia` e `algoritmo` em desafios diferentes; o mesmo vale para `variavel` e `operador`.
3. **Do concreto ao abstrato:** ações e setas, depois blocos com palavras, depois pseudocódigo.
4. **Dificuldade sobe devagar.** Ela pode cair 1 nível para respirar, nunca de 3 para 1.
5. **Explicação é fechamento, dica é empurrão.** No duelo, a explicação só aparece no acerto.
6. **Duelos:** a guardiã de um Selo só usa desafios até aquele Selo. Os rivais revisam o que veio antes.

O conteúdo de hoje (a vitrine da casa, dos Módulos 8a–8c) fica fora da `journey_order` até o Capítulo 1 (Módulo 12). Ele substitui a vitrine e entra na ordem.

## 7. Códigos de erro

| Código | Significa |
|---|---|
| `bad_json` | Arquivo que não abre como JSON (ou não é um objeto). |
| `bad_manifest` | Manifesto lista arquivo inexistente, esquece um arquivo existente ou tem `content_version` inválido. |
| `schema_version` | Ausente ou não suportado. |
| `bad_id` | Id fora do padrão, prefixo que não combina com a linguagem, região diferente ou id de opção/linha/token inválido ou repetido. |
| `duplicate_id` | Mesmo id de desafio duas vezes (em qualquer região). |
| `unknown_type` | Tipo de desafio desconhecido. |
| `unknown_field` | Campo que não existe no formato. |
| `missing_field` | Campo obrigatório ausente. |
| `bad_type` | Valor do tipo errado ou fora do permitido (ex.: `ranked: "sim"`, `difficulty: 4`); texto que não é texto (ex.: `"prompt": 5`). |
| `bad_answer` | Resposta que não existe entre opções/tokens/linhas, ordem incompleta, alternativa repetida, opções/tokens/consertos com o mesmo texto ou falta de distrator. |
| `blank_count` | Número de `[__]` diferente do número de respostas. |
| `bad_points` | Pontos fora da tabela de dificuldade. |
| `empty_text` | Texto vazio ou só com espaços. |
| `text_too_long` | Texto ou código acima do limite. |
| `bad_code` | Tabulação, `\r`, espaço no fim, indentação fora de 4 em 4, aspas ou comentário de bloco sem fechar, `[__]` fora de `fill_blanks` ou parênteses/chaves desbalanceados. |
| `missing_challenge` | `start_challenge` aponta para desafio inexistente. |
| `bad_dialogue` | Arquivo de diálogos inválido ou sprite de falante inexistente. |
| `bad_map` | Mapa inválido ou com referência quebrada (seção 6). |
| `text_in_code` | Frase (3+ palavras) numa string de `.gd` (inclusive `"""` em várias linhas), cópia de um texto do conteúdo num `.gd` ou `.tscn`, ou bloco de texto técnico sem fim. Texto do jogo vai para `content/`. |
| `bad_program` | Montar o programa: grade inválida (torta, maior que 8×6, sem herói ou com dois, letra desconhecida, sem objetivo) ou `solution` que não funciona, usa bloco fora da paleta ou passa de `max_blocks`. |
| `bad_curriculum` | Currículo (seção 6d): formato do `curriculum.json` ou regra pedagógica quebrada na ordem da jornada. |

### Mensagens técnicas em `.gd`
O `text_in_code` ignora comentários e as strings de linhas que **chamam** `push_error`, `push_warning`, `print`, `printerr`, `print_debug`, `assert`, `_log`, `_fail`, `_err` ou `invalid` (mensagens para quem desenvolve, não para o jogador). A chamada precisa estar no código: `print(` num comentário, dentro de uma string ou como parte de outro nome (`blueprint(`) não libera a linha. Para outra string técnica, ponha `# texto técnico` no fim da linha; para várias linhas (ex.: JavaScript), envolva com `# texto técnico: início` e `# texto técnico: fim`. Um bloco sem o `fim` é erro.

Limite conhecido: uma frase partida em pedaços de até 2 palavras (`"Olá, " + "herói" + ...`) não é detectada; a revisão de código continua valendo.

## 8. Testes do próprio verificador

Em `game/tests/fixtures/content/` (fora do jogo exportado):
- `valid/`: exemplos que **têm** de passar, em lógica, Python, C# e Kotlin, e um conjunto completo (manifesto, diálogo, mapas e script);
- `invalid/<codigo>.json`: um exemplo por código de erro, que deve gerar **só** aquele código. Criou uma regra? Crie a fixture: o teste `test_todo_codigo_tem_fixture` falha sem ela.

A conferência com o `seed.sql` do servidor está suspensa na 1.0 (ADR-018: sem servidor).
