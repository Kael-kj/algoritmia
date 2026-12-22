# Auditoria do Módulo 2 — Mundo

> Auditor: Agente 3 (QA) · Data: 2026-12-22 · Escopo: `git log 663852e..HEAD` (`93cc3e9`, `ab80077`, `70260fc`, `648b526`).
> Método:
> - leitura integral do código, dos mapas, dos testes, das ferramentas e dos docs do escopo;
> - `tools/build-game.ps1 -SkipAndroid -SkipWeb`: importação OK, checagem de sintaxe OK, **GUT 26/26 (184 asserts)**;
> - `gh run list`: CI de `ab80077` verde; `70260fc` e `648b526` ainda **locais** (ahead 2), sem CI;
> - **experimento numa cópia do projeto no scratchpad** para testar se a checagem de scripts detecta erros (resultados abaixo). A cópia foi apagada depois.
>
> `git status` limpo. Nada foi editado além deste arquivo.

## Veredito

**APROVADO COM RESSALVAS.**

O mundo está bem estruturado:
- mapas em JSON validados;
- lógica pura testada;
- herói com sprite próprio animado em 4 direções;
- transição com fade e proteção contra reentrada;
- checagem de scripts que detecta erros de sintaxe e de tipo de verdade.

Não há CRÍTICO nem ALTO. Os pontos principais:
- **M2-01:** uma porta na borda do mapa (a da casa) deixa uma saída para o "vazio" em uma janela de tempo curta.
- **M2-02:** o critério 2 é coberto só no nível de dados, sem teste automatizado da transição.
- **M2-03:** o consentimento do ADR-015 precisa cobrir o fato de o repositório ser público e licenciado em CC BY.
- **Critério 3** (FPS no iPhone) segue pendente.

**Módulo 3: pode começar.** Nada aqui bloqueia o início. Duas condições:
- **M2-03** precisa estar resolvido **antes de qualquer arte, fala ou nome do Conselheiro Gabriel entrar no repositório**, o que acontece no próprio M3 (RF-14 é "MVP (Módulo 3)").
- O FPS do iPhone (critério 3) deve ser registrado antes da tag `m-2`.

## Critérios do ROADMAP (Módulo 2)

| # | Critério | Avaliação | Comentário |
|---|---|---|---|
| 1 | Percorrer o perímetro sem atravessar parede | **Atendido, com exceção** | `test_perimetro_fechado_exceto_portas` (`test_map_data.gd:75-85`) prova que toda célula de borda é sólida, **exceto as portas**. A porta da casa está na borda (`house.json:18`, célula (5,8)), e além dela não há colisão: ver M2-01 |
| 2 | Ida e volta pela porta preserva o ponto de entrada | **Atendido (dados + log manual)** | `test_portas_levam_a_spawns_existentes` (`:88-101`) garante que o spawn de volta fica a ≤ 1 célula da porta, e o log do tablet confirma a execução. A lógica de transição (`world.gd`) não tem teste automatizado: ver M2-02 |
| 3 | ≥ 30 FPS no Android e no iPhone | **Parcial** | Android 59–60 FPS. iPhone pendente (versão em cache no Safari) |
| — | Animação em 4 direções | **Atendido** | `hero.png` 48×64 (parado + 2 passos × baixo/cima/esquerda/direita; direita espelha a esquerda), gerado de forma reproduzível por `tools/art/make-character.ps1`. `player.gd:51-64` monta `idle_*` e `walk_*` (4 quadros, 8 fps); `MovementMath.facing_from` evita "piscar" na diagonal (testado) |
| — | Teste unitário entrada → direção | **Atendido** | `test_movement_math.gd` (8 testes) |

## Achados

### CRÍTICO
Nenhum.

### ALTO
Nenhum.

### MÉDIO

#### M2-01 — Porta na borda do mapa permite sair para o vazio
- **Onde:** `game/scenes/world/house/house.json:18` (porta (5,8) na última linha); `game/scenes/world/world.gd:33` (porta ignorada durante `_busy` ou `DOOR_GRACE`), `:69` (início da janela de proteção) e `:72-74`.
- **Análise:**
  - O spawn `entry` (5,7) põe o centro dos pés do herói em y=123 (raio 5 → borda em 128). A área da porta começa em y=131, ou seja, **3 px** de folga (o RESULTS fala em 4).
  - A janela `DOOR_GRACE` (0,35 s) começa no teleporte. Como o fade de entrada dura 0,25 s, mais um quadro, os controles voltam com ~**0,08 s** de proteção restante. A 72 px/s isso equivale a ~6 px, mais que os 3 px de folga.
  - Se o jogador apertar "para baixo" logo ao chegar, ele entra na área durante a janela: o `body_entered` é **ignorado** (`world.gd:33`) e **não dispara de novo** enquanto ele estiver dentro da área.
  - O jogador continua andando e passa da linha 8, onde não existe célula, tile nem colisão. Ele sai do mapa e a câmera fica presa nos limites.
  - O mesmo acontece quando `_load_map` falha (mapa de destino inválido, `world.gd:46-50`): o jogador fica parado sobre a porta, já dentro da área.
  
  Essa conclusão vem da leitura do código e da geometria; não reproduzi no aparelho.
- **Impacto:** quebra o critério 1 na prática (atravessar o limite do mapa) e pode deixar o jogador preso fora do mundo, um soft-lock que no MVP só se resolve reiniciando.
- **Correção (qualquer uma, de preferência a 1 e a 2 juntas):**
  1. Fechar o mundo por construção: no `_build_map`, adicionar um anel de colisão invisível **por fora** do mapa (ou um `StaticBody2D` com 4 retângulos nas bordas). A porta continua funcionando porque a área fica dentro do mapa.
  2. Quando a janela de proteção terminar, ou quando `_busy` voltar a `false`, conferir `area.get_overlapping_bodies()` das portas e disparar a transição se o jogador já estiver dentro. Ou então usar `body_exited` + `body_entered` com estado.
  3. Afastar o spawn da porta para ≥ 1 célula de folga, ou começar a janela de proteção **depois** do fade (`world.gd:69` → depois da linha 73).
  
  Acrescentar ao `MapData.parse` ou ao teste a regra "porta na borda exige uma célula sólida além dela", ou adotar o item 1.

#### M2-02 — A transição de mapa (critério 2) não tem teste automatizado
- **Onde:** `game/scenes/world/world.gd:32-76`; os testes cobrem só os dados (`test_map_data.gd:88-101`).
- **Problema:** a parte com risco real não é testada:
  - `_busy`;
  - `DOOR_GRACE`;
  - `queue_free` do mapa antigo e criação das novas áreas;
  - escolha de `facing`;
  - `controls_enabled`;
  - fallback de spawn inexistente (`world.gd:51-53`).
  
  Sobre a corrida: o `queue_free` (`:56`) só libera o mapa antigo no fim do quadro, e o `await get_tree().process_frame` (`:72`) mais o `_busy` evitam que as áreas antigas disparem. A análise não encontrou corrida explorável, mas isso não está protegido por teste contra regressão.
- **Impacto:** regressões nos Módulos 3, 7 e 13 (portas com NPCs, save de posição) passariam pelo CI.
- **Correção:** criar um teste de integração GUT que instancie `world.tscn`, emita `EventBus.door_entered("house","entry")` e espere `map_loaded`. Ele deve conferir:
  - `current.id == "house"`;
  - o jogador no centro do spawn com `facing == UP`;
  - uma segunda emissão durante `_busy` ignorada;
  - a volta caindo em `house_door`;
  - spawn inexistente → primeiro spawn com `push_error`.
  
  Incluir também o caso do M2-01.

#### M2-03 — ADR-015: o consentimento precisa cobrir repositório público, CC BY e a irreversibilidade
- **Onde:** `docs/DECISIONS.md:100-106` (ADR-015); `docs/REQUIREMENTS.md` (RF-14); `LICENSE-CONTENT.md` (arte e textos próprios em CC BY 4.0).
- **Problema:**
  - O ADR afirma que a pessoa "pode pedir alteração ou remoção a qualquer momento, e isso tem prioridade". Num repositório **público**, com histórico Git, forks, cache do GitHub Pages e conteúdo em **CC BY 4.0** (que permite redistribuir e modificar, inclusive comercialmente), a remoção só vale daqui para frente. Cópias já feitas continuam existindo.
  - A CC BY 4.0 **não licencia direitos de personalidade** (imagem e nome), seção 2(b)(1). Isso protege a pessoa juridicamente, mas o sprite e as falas "dela" circulariam sob CC BY.
  - O nome "Gabriel" é o primeiro nome real e, junto com "professor e mentor do usuário" e o usuário do GitHub, facilita a identificação.
  - A autorização "por mensagem" não está descrita: não se sabe se cobre o nome, a aparência estilizada, a personalidade, o uso público e a licença.
- **Impacto:** risco de quebra de confiança ou de pedido de remoção impossível de cumprir por completo. É uma questão de direito de imagem/personalidade (Código Civil, art. 20), não de LGPD propriamente.
- **Correção (antes de commitar sprite, falas ou nome do personagem, no M3):**
  1. Confirmar com a pessoa, por escrito e guardado pelo usuário, que ela sabe que: (a) o repositório e o jogo são públicos; (b) a arte e as falas ficam sob CC BY 4.0 e podem ser copiadas; (c) uma remoção posterior não alcança cópias já feitas.
  2. No ADR-015, trocar "remoção a qualquer momento" por "remoção das próximas versões, com o limite acima explicado à pessoa".
  3. Opcional e recomendado: excluir o personagem da CC BY, com uma nota no `LICENSE-CONTENT.md` dizendo que "a caracterização do Conselheiro Gabriel (nome, aparência, personalidade) é usada com autorização e não é licenciada a terceiros". Isso reduz a reutilização em forks.
  4. Manter a opção de nome fictício como recomendação.
  
  Conferido: o repositório não tem link de rede social, sobrenome nem fotos (`git grep` sem ocorrências).

### BAIXO

- **M2-B1 — Validação do `MapData` contra entrada malformada.** Os mapas são conteúdo do repositório, então o risco é baixo, mas:
  - `map_data.gd:86`: `door.get(...)` lança erro de execução se um item de `doors` não for um dicionário (falha em vez de retornar `error`);
  - `map_data.gd:118-120`: `_cell()` aceita números não inteiros (trunca) e `int(null)` falha;
  - não há limite de tamanho (`rows`/largura), então um mapa gigante consome memória;
  - `to` e `id` não são validados como identificadores, e `world.gd:45` monta o caminho `res://scenes/world/%s/%s.json` com o valor bruto: `"to": "../algo"` lê outro JSON dentro de `res://`, que é somente leitura, então o impacto é mínimo;
  - o `id` do JSON não é comparado ao nome do arquivo.
  
  Correção: checar `door is Dictionary`, exigir `int` nas coordenadas, limitar o tamanho (ex.: ≤ 256×256), validar `id`/`to`/`spawn` com `^[a-z0-9_]+$`, conferir `id == nome do arquivo` e acrescentar testes para cada caso.
- **M2-B2 — Limitação da checagem de scripts (informativo, com evidência).** Experimento numa cópia do projeto com `check_scripts.tscn`:

  | Caso injetado | Detectado? |
  |---|---|
  | Projeto limpo | exit 0 (16 scripts, 0 erros) |
  | Erro de sintaxe | ✅ exit 1 (`Parse Error` + `SCRIPT CHECK FAILED`) |
  | Tipo incompatível + função inexistente | ✅ exit 1 |
  | Acesso a membro inexistente de um autoload (`EventBus.sinal_que_nao_existe`) | ❌ exit 0 |
  | Erro que só aparece em execução | ❌ exit 0 (esperado) |

  A checagem funciona para o que promete. Para pegar referências erradas a autoloads, tipar os acessos (ex.: `class_name EventBusType` + variável tipada) ou ativar como erro as *warnings* `UNSAFE_*` e `UNSAFE_PROPERTY_ACCESS` no `project.godot` (`debug/gdscript/warnings/...=2`).
- **M2-B3 — Limites da câmera não se atualizam.** `world.gd:68` calcula os limites com `get_viewport_rect().size` só ao carregar o mapa. Girar a tela ou redimensionar a janela (desktop/PWA) deixa os limites antigos. Recalcular no `size_changed` do viewport.
- **M2-B4 — Comentário invertido.** O comentário de `world.gd:62` diz "porta de baixo (porta acima do ponto) → olha para baixo", mas o código (`:65-66`) faz porta **abaixo** do spawn → olhar para **cima**, o que está correto. Corrigir o texto.
- **M2-B5 — Logs de depuração em produção.** `world.gd:34`, `:36` e `:70` usam `print` em toda troca de mapa (com posição). Não há dado pessoal, mas isso polui o console do navegador e o logcat. Envolver com `if OS.is_debug_build()`.
- **M2-B6 — Licença dos mapas JSON ambígua.** O `LICENSE-CONTENT.md` diz que "cenas" são código (MIT), mas os mapas `scenes/world/*/*.json` são layout de conteúdo. Declarar explicitamente em qual licença os mapas ficam. O restante da licença está coerente: `LICENSE` MIT, `LICENSE-CONTENT.md` CC BY 4.0, `hero.png` registrado como CC BY em `LICENSES.md:12`, terceiros com as próprias licenças, e o README aponta os três.
- **M2-B7 — Reprodutibilidade do sprite.** O `make-character.ps1` é determinístico na grade, mas depende de `System.Drawing` (Windows). Registrar o SHA-256 do `hero.png` gerado no `LICENSES.md` ou num teste, para detectar divergência ao regenerar. O parâmetro `-Preview` grava em qualquer caminho, o que é aceitável para uma ferramenta local.
- **M2-B8 — Commits sem CI e PRs do Dependabot.** `70260fc` e `648b526` estão só locais (ahead 2). Há 4 PRs do Dependabot abertos com saltos de versão **maior** (`checkout` 4→7, `cache` 4→6, `upload-pages-artifact` 3→5, `deploy-pages` 4→5). Revisar as notas de cada um antes de aceitar, porque mudanças maiores no Pages podem quebrar o deploy. Continua valendo o M1-B1: fixar por SHA.

## Verificações específicas pedidas

| Tema | Resultado |
|---|---|
| Testes cobrem os critérios 1 e 2 | Parcialmente: os dados estão bem cobertos (perímetro, spawns, alcance por BFS); o comportamento em execução não (M2-01, M2-02) |
| Corrida entre o `queue_free` e as áreas novas | Nenhuma corrida explorável encontrada: as áreas antigas morrem no fim do quadro, e `_busy` + `await process_frame` protegem. A falha real está na janela de proteção combinada com a porta na borda (M2-01) |
| `DOOR_GRACE` e controles desativados | `controls_enabled=false` zera a velocidade (`player.gd:24`). A janela de proteção começa cedo demais, antes do fade (M2-01, correção 3) |
| Spawn a 4 px da porta da casa | Na verdade 3 px de folga. Combinado com o M2-01, é o caso problemático |
| Validação do `MapData` | Boa para erros de autoria comuns, com testes. Lacunas de robustez em M2-B1 |
| A checagem de scripts detecta erros? | **Sim**, para sintaxe e tipos (comprovado). Não detecta membros inexistentes de autoloads nem erros de execução (M2-B2) |
| Privacidade e consentimento do ADR-015 | Boas salvaguardas (sem fotos, sem sobrenome, sem redes). Falta consentimento informado sobre CC BY, repositório público e irreversibilidade (M2-03) |
| Animação em 4 direções com sprite próprio | ✅ |
| Exclusão de `tests/` dos exports | ✅ `exclude_filter="addons/gut/*, tests/*, .gutconfig.json"` nos dois presets. No Godot, o `*` cobre subpastas, então `tests/tools/check_scripts.*` também fica de fora (o mesmo filtro já foi verificado no `.pck` na auditoria do M1). Não reexportei, porque a regra desta auditoria limitou o build a `-SkipAndroid -SkipWeb` |
| Licença coerente | ✅ no geral; ambiguidade dos mapas em M2-B6 e caracterização do personagem em M2-03 |
| Commits e dados pessoais | Os 4 commits usam e-mail noreply; nenhum dado pessoal novo nos arquivos |

## O que bloqueia o quê

| Pendência | Bloqueia o início do M3? | Bloqueia a tag `m-2`? |
|---|---|---|
| Critério 3: FPS no iPhone | Não | **Sim** |
| M2-01 Porta na borda / vazio | Não (corrigir no começo do M3, que mexe em portas e NPCs) | Recomendado corrigir antes da tag |
| M2-02 Teste de integração da transição | Não | Não; incluir no M3 |
| M2-03 Consentimento do Conselheiro Gabriel | Não bloqueia o início, mas **bloqueia o commit** de qualquer sprite, fala ou nome do personagem | Não |
| M2-B1 a M2-B8 | Não | Não |

## Correções do Desenvolvedor (2026-12-22)

| Achado | Correção | Evidência |
|---|---|---|
| M2-01 (MÉDIO) porta na borda / saída para o vazio | `world.gd`: removida a janela `DOOR_GRACE` (portas só são ignoradas enquanto `_busy`, com controles desligados); paredes invisíveis (`build_boundary`) em volta de todo mapa; destino inválido mantém o mapa atual e devolve os controles **depois** do fade; `MapData` recusa porta em cima de spawn | `test_borda_bloqueia_saida_pela_porta`, `test_destino_invalido_mantem_o_mapa`, `test_porta_em_cima_de_spawn`; tablet: 2 idas e voltas sem erro |
| M2-02 (MÉDIO) transição sem teste | `tests/integration/test_world.gd` com a cena real: início, ida e volta (posição e direção), porta ignorada durante a transição, destino inválido, parede da borda. `.gutconfig.json` inclui `tests/integration/` (fora dos exports pelo filtro `tests/*`) | GUT 36/36 |
| M2-03 (MÉDIO) consentimento × licença aberta | `LICENSE-CONTENT.md`: caracterização do Conselheiro Gabriel fora da CC BY e da MIT (todos os direitos reservados, uso só no jogo); `LICENSES.md` atualizado; ADR-015 e RF-14 deixam claro que a remoção vale para versões futuras e o site, não para o histórico público do Git e forks. **Pendente do usuário:** confirmar que a autorização foi dada sabendo que o repositório é público | docs |
| BAIXO — MapData | ids de mapa/destino/spawn com `^[a-z0-9_]{1,32}$` (sem `../`), `doors` precisa ser lista de objetos, limite de 256 células por lado | 5 testes novos em `test_map_data.gd` |
| BAIXO — câmera ao girar a tela | `size_changed` do viewport atualiza os limites | — |
| BAIXO — comentário invertido | corrigido em `_load_map` | — |
| BAIXO — `print` em produção | `_log()` só imprime em build de debug | — |
| BAIXO — licença dos mapas JSON | declarados como conteúdo (CC BY) em `LICENSE-CONTENT.md` | — |
| BAIXO — hash dos sprites | SHA-256 de `hero.png` e `mentor.png` em `LICENSES.md` | — |
| Novo (achado ao corrigir) | o build/CI reprovava `push_error` **esperado** por teste: no passo do GUT a varredura procura só erros de compilação (o GUT já reprova erros inesperados); `FAIL_PATTERN` em `ci-godot.sh`/`ci.yml` | build local OK |
| BAIXO — checagem não pega membro inexistente de autoload | **não corrigido**: limitação do carregamento; coberto pelos testes de integração que executam o código | — |
| BAIXO — commits sem CI / PRs do Dependabot | push pendente de autorização; PRs do Dependabot ficam para o Módulo 13 (fixação por SHA) | — |
