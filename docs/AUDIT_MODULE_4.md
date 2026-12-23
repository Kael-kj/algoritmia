# Auditoria do Módulo 4 — ContentDB, formato dos desafios e verificador de conteúdo

> Auditor: Agente 3 (QA) · Data: 2026-12-22 · Escopo: `git diff f56dcc0..434779f` (commit `434779f`), plano `PLAN_MODULE_4.md`, resultados `RESULTS_MODULE_4.md`, ROADMAP §Módulo 4, TESTING §3, ARCHITECTURE §4.3, CONTENT_GUIDE, ADR-016.
> Método:
> - leitura integral do `ContentLinter`, do `ContentDB`, da ferramenta de CI, dos scripts de build/CI, das fixtures, dos testes e da documentação;
> - `tools/build-game.ps1 -SkipAndroid -SkipWeb`: importação OK, sintaxe OK, verificador OK, **GUT 75/75 (450 asserts)**, `BUILD_GAME_OK`;
> - listagem do `index.pck` e do APK já gerados (`game/build/`, 2026-12-22 21:48);
> - cerca de 40 casos de borda rodados contra o linter (cena de experimento) e 6 experimentos de quebra proposital (região, manifesto e `.gd`), tudo numa **cópia** do projeto no scratchpad (já apagada).
>
> Somente leitura; só este arquivo foi criado. `git status` limpo, exceto por este relatório.

## Veredito

**APROVADO COM RESSALVAS.**

O módulo entrega o que foi pedido, e com boa qualidade:
- `ContentLinter` puro, com códigos de erro estáveis, mensagens com local (`arquivo #n (id)`) e uma fixture por código;
- o teste `test_todo_codigo_tem_fixture` obriga a criar uma fixture para cada regra nova;
- referências entre arquivos (porta → mapa/spawn, mapa → diálogo, NPC → sprite) agora cobrem **todos** os mapas, achados por listagem da pasta (resolve a parte "mapas fora de `MAPS`" do M3-02);
- `ContentDB` com nomes de região validados (sem saída da pasta), cópia profunda em `get_challenge` e carga rápida (500 desafios em 23 ms no PC);
- passo novo presente no `build-game.ps1`, no `ci.yml` e no `deploy-web.yml`, e ele reprova de fato;
- fixtures fora do pacote exportado.

Os 5 critérios do plano estão atendidos. Há porém **um ALTO**: uma classe de entradas com tipo errado (lista onde se espera texto) faz o linter **parar no meio**. Nesses casos ele imprime "0 erro(s)", sai com código 0 e, em parte deles, considera o desafio **válido**. O `ContentDB` então indexa um desafio sem resposta possível. O CI só reprova porque o `ci-godot.sh` procura `SCRIPT ERROR` na saída (M4-01). A correção é pequena.

**Módulo 5a: pode começar o planejamento.** O M4-01 deve ser corrigido **antes da tag `m-4`** e antes de a tela de desafio passar a consumir o `ContentDB`.

## Critérios (ROADMAP + plano)

| # | Critério | Avaliação | Evidência / comentário |
|---|---|---|---|
| 1 | CI falha com cada fixture inválida e passa com as válidas | ✅ | `test_cada_fixture_invalida_reprova_com_seu_codigo` (19 fixtures) e `test_fixtures_validas_passam` (lógica, Python, C#, Kotlin e conjunto completo) rodam no passo GUT do CI. Quebra proposital na cópia: `points` 15 → `CONTENT LINT FAILED: [bad_points] ...` e `ci exit=1` em `tools/ci-lint-content.sh`. Ressalva: com tipos errados dentro de listas, o verificador não reprova por conta própria (M4-01) |
| 2 | `CONTENT_GUIDE.md` descreve todos os tipos com exemplo | ✅ | §4.1–4.6: 5 tipos com JSON de exemplo; `command_sequence` explicitamente adiado para o Módulo 6 (coerente com o plano). Exemplos conferidos contra o linter: passam |
| 3 | `text_in_code` reprova frase num `.gd` (M3-02) | ✅, com brechas | Quebra proposital: `scripts/fala_teste.gd` com `l.text = "Bem-vindo à vila, aprendiz"` → `CONTENT LINT FAILED: [text_in_code] res://scripts/fala_teste.gd:4` e exit 1. Nenhum falso positivo no código atual. Brechas: M4-02 |
| 4 | Pacote exportado carrega o conteúdo | ✅ | `index.pck` contém `content/pt_BR/{manifest,regions/tutorial,dialogues/village}.json` e nenhum `fixtures`; o APK tem `assets/content/pt_BR/...` e nenhum `tests/`. Smoke no tablet e no navegador: relato do RESULTS (não reexportei) |
| 5 | GUT verde; vila como no Módulo 3; versão 0.4.0 | ✅ | 75/75 local; `project.godot` `0.4.0`; FPS mantido (relato do usuário) |

## Achados

### CRÍTICO
Nenhum.

### ALTO

#### M4-01 — Lista no lugar de texto derruba o linter no meio, sem erro, e deixa desafio quebrado passar
- **Onde:** `game/scripts/logic/content_linter.gd`. Mensagens formatadas com `"... '%s'" % valor` **sem** envolver o valor numa lista. Quando o valor vindo do JSON é um `Array`, o `%` o trata como lista de argumentos e o GDScript aborta a função:
  - `:233` (`concepts` com item lista);
  - `:282` (`answer.option`);
  - `:303` (`answer.blanks` com item lista);
  - `:348` (`answer.line`);
  - `:354` (`answer.fix`);
  - `:483` (`schema_version` do manifesto);
  - `:514` (`start_challenge`).
  
  Há também acesso direto a chave ausente em `:321`: `l["text"]` em `order_lines` quando uma linha não tem `text`. O `_code_lines` (`:398-400`) registra `empty_text` mas devolve o id mesmo assim.
- **Evidência (experimento na cópia):**
  ```
  >>> CASE answer_option_empty_array
  SCRIPT ERROR: not enough arguments for format string in operator '%'.
     [0] _check_choice (res://scripts/logic/content_linter.gd:282)
  <<< RESULT answer_option_empty_array -> []
  ```
  Os 10 casos listados acima dão `SCRIPT ERROR` e lista de erros vazia (ou incompleta). Com `"answer": {"option": []}` no 1º desafio de `tutorial.json`:
  ```
  $ godot --headless --path game res://tests/tools/lint_content.tscn ; echo $?
  SCRIPT ERROR: not enough arguments for format string in operator '%'.
  [content] ContentDB: 5 desafios (conteúdo v1)
  conteúdo: 1 região(ões), ... 19 script(s); 0 erro(s)
  0
  $ bash tools/ci-lint-content.sh "$GODOT" ; echo $?
  ::error::Godot imprimiu erros (acima)
  1
  ```
- **Por que é grave:**
  1. Quando o erro acontece dentro de `_check_choice`, `_check_fill_blanks` ou `_check_find_bug`, só essa função aborta. O `check_challenge` continua e devolve `errors.size() == before`, ou seja, **true**. O desafio é considerado válido, e o `ContentDB` o **indexa**: "5 desafios", incluindo um sem resposta correta possível. A "segunda barreira" deixa passar exatamente o conteúdo que deveria barrar.
  2. A própria ferramenta (`lint_content.gd:16`) sai com **0** e "0 erro(s)". O comando "só ele, mais rápido" do `CONTENT_GUIDE.md` §0 diz então "tudo certo" para quem escreve conteúdo.
  3. O CI e o build local só reprovam porque `ci-godot.sh` / `build-game.ps1` procuram `SCRIPT ERROR` no log. A proteção existe, mas por acaso, e com uma mensagem que não aponta o arquivo nem o campo.
  4. Quando o erro acontece no manifesto (`:483`), as demais verificações do manifesto são puladas.
- **Correção:**
  - em todas as mensagens, formatar com lista explícita (`"... '%s'" % [valor]`) ou com `str(valor)`;
  - em `_check_order_lines`, usar `l.get("text")` ou sair cedo se `_code_lines` registrou erro;
  - opcional e robusto: exigir `String` antes de comparar (`answer.option`, `answer.line`, `answer.fix`, itens de `blanks`, `order` e `start_challenge`) e emitir `bad_type`;
  - na ferramenta: `lint_content.gd` não consegue capturar o erro de script, então manter o grep. Vale acrescentar ao CONTENT_GUIDE que `SCRIPT ERROR` na saída também é reprovação.
- **Teste:** uma fixture `invalid/bad_type_*` (ou um teste unitário) com `[]` em cada um desses campos, exigindo o código certo e nenhum `SCRIPT ERROR`. O GUT reprova erros de script inesperados, então o teste ficaria vermelho hoje.

### MÉDIO

#### M4-02 — `text_in_code` fácil de contornar sem querer; `.tscn` deixou de ser verificado
- **Onde:** `content_linter.gd:562-606` (`check_source`, `_string_literals`), `:51-52` (`TECH_CALLS`), `:659-667` (`_collect_sources`, só `.gd`).
- **Evidência:** `check_source` rodado com cada linha abaixo; número de erros entre parênteses.

  | Caso | Erros |
  |---|---|
  | `label.text = "Bem-vindo à vila, herói"; print("")` | 0 |
  | `label.text = "Bem-vindo à vila, herói"  # ver print(` | 0 |
  | `label.text = blueprint("Bem-vindo à vila, herói")` | 0 |
  | `label.text = is_invalid("Bem-vindo à vila, herói")` | 0 |
  | string multilinha `"""` com a frase na 2ª linha | 0 |
  | `"Bem-vindo à" + " vila, herói"` | 0 |
  | continuação com `\` no fim da linha | 0 |
  | `"Olá, herói!"` (2 palavras) | 0 |
  | `"""Bem-vindo à vila, herói"""` numa linha só, `&"..."`, `'...'` | 1 (detecta) |
- **Análise:**
  - A isenção vale **para a linha inteira** e é decidida por **substring**. Qualquer `print(`, `_err(`, `invalid(` ou `assert(` em qualquer lugar da linha, inclusive num comentário ou dentro de outro nome (`blueprint(`, `is_invalid(`), apaga a verificação da linha toda.
  - Strings em várias linhas, que são a forma natural de textos longos, nunca são vistas.
  - O teste removido (`test_dialogue_content.gd`) procurava cópias das falas em `.gd` **e `.tscn`**. A regra nova só olha `.gd`. Hoje há textos de interface em cena, por exemplo `boot.tscn:62` `text = "Spike de plataformas (teste)"`, `hud.tscn:79` `"Falar"`. Uma fala colada num `Label` de `.tscn` passava a ser pega (se fosse cópia) e agora não é mais. Nesse ponto houve **regressão** de cobertura.
  - A lista de isenções do código (10 funções) é maior que a do plano aprovado (5: `push_error`, `push_warning`, `print`, `_log`, `_fail`). O CONTENT_GUIDE está alinhado ao código, o plano não.
- **Impacto:** o M3-02 era justamente sobre falsos negativos. A regra nova pega o caso mais comum (atribuição simples numa linha), mas deixa passar formas comuns de texto longo.
- **Correção sugerida:**
  - isentar só a string que é **argumento** da chamada técnica, por exemplo cortando a linha a partir de `push_error(` etc., com fronteira de palavra (`\bprint\(`), e ignorar o que vem depois do `#`;
  - tratar `"""` em várias linhas e a continuação com `\`;
  - incluir `.tscn` (propriedades `text = "..."`, `tooltip_text`, `placeholder_text`) com a mesma contagem de palavras, isentando `scenes/spike/`;
  - atualizar a tabela do plano §4 (ou registrar a mudança no RESULTS).

### BAIXO

- **M4-B1 — `ContentDB` não valida `content_version`.** Em `content_db.gd:28`, `int(manifest.get("content_version", 0))`:
  - com `[1]`, dá `SCRIPT ERROR: Nonexistent 'int' constructor` e o `load_from` aborta antes das regiões (0 desafios carregados);
  - com `"abc"`, vira `v0` em silêncio, e esse número vai para o save no Módulo 7.
  
  O linter pega os dois casos (`bad_manifest`), mas a "segunda barreira" não. Sugestão: `ContentLinter.is_int(...)` e `>= 1`, senão `push_error` e `content_version = 0`.
- **M4-B2 — Região com `region` diferente do nome do arquivo ainda é indexada.** `check_region` (`:163-164`) registra `bad_id` mas segue e devolve os desafios válidos. O `ContentDB` os coloca em `_by_region[<nome do arquivo>]`. O CI reprova, então só importa se ele for contornado. Sugestão: `return valid` vazio nesse caso.
- **M4-B3 — Falsos negativos menores no código dos desafios:**
  - `[__]` aceito fora de `fill_blanks` (ex.: `predict_output` com `x = [__]` → `[]`);
  - string sem fechar aceita (`x = "abc` → `[]`);
  - textos repetidos entre opções ou tokens (duas opções `print`) aceitos;
  - `fixes` do `find_bug` são código, mas passam pelas regras de texto (80 caracteres; sem checar tabulação, espaço no fim nem indentação).
- **M4-B4 — Falsos positivos em C#/Kotlin.** `_balanced` (`:431-457`) não conhece `/* ... */` nem strings em várias linhas (`"""` do Kotlin, `@"..."` do C#): `/* ( */` e uma string `"""` com `(` dão `bad_code`. Hoje só afeta fixtures (C#/Kotlin fora do MVP). Resolver junto com o tokenizador do Módulo 5c.
- **M4-B5 — Bloco `# texto técnico: início` sem `fim` isenta o resto do arquivo em silêncio** (`:568-573`). Sugestão: erro `text_in_code` se o arquivo terminar com o bloco aberto.
- **M4-B6 — Tipo errado num texto sai como `empty_text`.** `_text` e `_code` (`:409`, `:461`) reportam `empty_text` quando o valor nem é texto (ex.: `"prompt": 5`). O CONTENT_GUIDE §7 diz que tipo errado é `bad_type`. Ajustar o código ou o guia.
- **M4-B7 — `missing_challenge` só é testado junto com `bad_dialogue`.** O `DialogueRunner` ainda recusa `start_challenge` (reservado até o 5a), então a fixture sempre gera os dois (`EXPECTED_EXTRA`). O RESULTS diz que "cada uma gera **só** o seu código", o que é impreciso para essa fixture. Também não existe caso positivo (`start_challenge` para desafio existente sem `missing_challenge`). No Módulo 5a: remover `EXPECTED_EXTRA` e acrescentar o caso positivo.
- **M4-B8 — Cobertura das fixtures.** Há uma fixture por código, mas `bad_type`, `bad_id`, `bad_answer` e `bad_manifest` têm vários ramos e só um é exercitado por fixture. Alguns outros aparecem nos testes unitários (alternativas, `fixes`, distrator, prefixo/região). Ficam sem teste:
  - `content_version` inválido;
  - `concepts` repetido;
  - `hints` com 0 ou 4 itens;
  - `rev` 0;
  - `difficulty` 4;
  - `text_too_long` em código (61 caracteres, 13 linhas);
  - `\r`;
  - spawn inexistente no mapa de destino;
  - sprite de NPC inexistente.
  
  Sugestão: permitir várias fixtures por código (`invalid/bad_type__rev.json`).
- **M4-B9 — `test_conteudo_real_carregado_pelo_autoload` fixa `count() == 5`** e a ordem do 1º id. Vai quebrar a cada desafio novo do Módulo 12. Preferir `count() > 0` e conferir a ordem contra o próprio JSON.
- **M4-B10 — Documentação, pequenos desvios:**
  - ARCHITECTURE §4.3: a tabela diz `find_bug` "`fix` opcional" sem citar que `fixes` e `fix` andam juntos;
  - CONTENT_GUIDE §0: o comando "só ele" deveria avisar que `SCRIPT ERROR` também é reprovação (ligado ao M4-01);
  - o id tem a parte `<conceito>`, mas nada exige que ela esteja em `concepts` (`lg.tutorial.ordem.001` tem `concepts: ["sequencia","algoritmo"]`; `py.tutorial.bug.001` tem `["laco_for","indentacao"]`). Decidir se é regra ou só convenção e escrever no guia.
- **M4-B11 — Custo no boot.** Desprezível hoje: 500 desafios sintéticos em 23 ms; o projeto inteiro, com os scripts, em 35 ms no PC. `MapData.is_valid_id` e `_word_count` recompilam a `RegEx` a cada chamada. Com o conteúdo do MVP em celular fraco ou na Web, vale guardar a `RegEx` em variável estática. Não é urgente.
- **M4-B12 — Segurança / LGPD / licença:** **sem problemas.**
  - nenhum segredo, token ou dado pessoal no diff;
  - nomes de região do manifesto passam por `is_valid_id` (`^[a-z0-9_]{1,32}$`) antes de virar caminho, e o teste cobre `../fora`;
  - fixtures em `tests/` (excluído do export, confirmado no `.pck` e no APK);
  - a fixture `bundle_completo.json` usa o nome "Conselheiro Gabriel" e o sprite `mentor`. Fica só no repositório (que já é público e já contém as falas), não vai para o pacote e continua coberta pelo `LICENSE-CONTENT.md`. Sugestão: usar um falante genérico nas fixtures, para não espalhar a caracterização reservada por mais arquivos.

## Verificações específicas pedidas

| Tema | Resultado |
|---|---|
| Tipos JSON errados em cada campo | Escalar errado (número, texto, `null`, objeto) é sempre tratado com o código certo (`bad_type`, `bad_id`, `empty_text`, `missing_field`). **Lista** no lugar de texto quebra em 7 pontos (M4-01) |
| Números `float` | `is_int` correto: `10.0` ok; `10.5`, `"10"`, `null` e `true` recusados; `1e30` → `bad_type` sem estouro. Ids numéricos em `order` (`[1.0, 2.0]`) são recusados (`str(1.0)` = `"1.0"`), o que é correto |
| `_balanced` / `_string_literals` com aspas e escapes | Escapes `\"` e `\'` e parênteses dentro de strings ok; comentários `#` (Python) e `//` (demais) ok; apóstrofo depois de `#`/`//` ok. Falhas: M4-B3 e M4-B4 |
| `[__]`, alternativas, `find_bug` com `fixes` | Contagem de lacunas e distrator ok; alternativas repetidas, iguais à ordem ou incompletas recusadas; `fix` sem `fixes` e `fixes` sem `fix` recusados |
| Manifesto | Arquivo listado e ausente, ou presente e não listado, dá `bad_manifest`; nomes não-texto também são recusados; `content_version` validado |
| Mapas e diálogos | Porta para mapa inexistente, spawn inexistente, NPC/porta com diálogo inexistente e sprite inexistente: tudo coberto, e para **todos** os mapas da pasta |
| `ContentDB`: caminho, conteúdo inválido, cópia, boot | Caminho seguro; desafio inválido fica de fora com `push_error`, **exceto** nos casos do M4-01; `get_challenge` com `duplicate(true)`; boot rápido (M4-B11); `content_version` frágil (M4-B1) |
| `text_in_code`: falsos positivos no código atual | Nenhum (o CI passa). Única isenção por marcador: o bloco de JavaScript do spike |
| CI / build | Passo nos 3 lugares (`build-game.ps1:49`, `ci.yml:45`, `deploy-web.yml:71`), antes do GUT; `CONTENT LINT FAILED` está nos dois padrões de falha; exit 1 confirmado |
| Fixtures fora do export | ✅ (`exclude_filter="addons/gut/*, tests/*, .gutconfig.json"`; `.pck` e APK conferidos) |

## O que bloqueia o quê

| Pendência | Bloqueia o início do M5a? | Bloqueia a tag `m-4`? |
|---|---|---|
| M4-01 Lista no lugar de texto derruba o linter | Não o planejamento; **sim** antes de a tela de desafio consumir o `ContentDB` | **Sim** |
| M4-02 Brechas do `text_in_code` / `.tscn` | Não | Não; corrigir até o Módulo 5a, que cria a primeira tela com muito texto de interface |
| CI verde depois do push | — | **Sim** |
| M4-B1 a M4-B12 | Não | Não (M4-B7 e M4-B4 têm módulo certo: 5a e 5c) |

## Correções do Desenvolvedor (2026-12-22)

| Achado | Correção | Evidência |
|---|---|---|
| M4-01 (ALTO) lista no lugar de texto derruba o linter | Todo `"...%s" % valor` virou `% [valor]` (nenhum `%` sem lista restou no arquivo); `order_lines` usa `l.get("text", "")` | Novo `test_tipos_errados_nao_derrubam_o_linter`: troca cada campo e cada item dos desafios das fixtures válidas por `[]`, `{}`, `null`, `[[1]]` e `{"x": [2]}` (>500 casos) e exige erro, sem `SCRIPT ERROR`. Rodado contra o linter antigo: 19 `SCRIPT ERROR` e vários "passou sem erro"; com a correção, verde |
| M4-02 (MÉDIO) `text_in_code` fácil de burlar | A chamada técnica só libera a linha se estiver **no código** (regex com limite de palavra, sem comentário nem strings): `print(` em comentário, em string ou em `blueprint(` não libera; `"""` de uma ou várias linhas é verificado; cópias de textos do conteúdo (falas, enunciados, explicações, dicas) em `.gd` **e `.tscn`** voltam a ser pegas; lista de funções igual no plano e no guia | `test_brechas_do_texto_no_codigo`, `test_copia_de_fala_em_cena`. Limite conhecido (frase partida em pedaços de ≤ 2 palavras) documentado no guia |
| M4-B1 | `content_version` validado no `ContentDB` (inteiro ≥ 1; senão erro e v0, sem abortar a carga) | `test_content_version_invalida` |
| M4-B2 | Região com `region` diferente do nome do arquivo não é carregada | `test_regiao_com_nome_diferente_fica_de_fora` |
| M4-B3 | `[__]` fora de `fill_blanks`, aspas sem fechar, opções/tokens/consertos com o mesmo texto e regras de código nos `fixes` | `test_regras_novas_da_auditoria` |
| M4-B4 | **Adiado para o Módulo 5c** (tokenizador entende `/* */` e strings multilinha) | — |
| M4-B5 | Bloco `# texto técnico: início` sem `fim` é erro | `test_brechas_do_texto_no_codigo` |
| M4-B6 | Texto com tipo errado gera `bad_type` (como no guia) | `test_regras_novas_da_auditoria` |
| M4-B7 | **Adiado para o Módulo 5a** (quando `start_challenge` for liberado: caso positivo e fixture só com `missing_challenge`) | — |
| M4-B8 | Ramos cobertos: `rev` 0, `\r`, `content_version` inválido, spawn e sprite inexistentes, tipos errados (fuzz) | `test_regras_novas_da_auditoria`, `test_manifesto_e_mapas_referencias` |
| M4-B9 | Teste do `ContentDB` compara com a soma dos desafios das regiões do manifesto | `test_conteudo_real_carregado_pelo_autoload` |
| M4-B10 | ARCHITECTURE cita `fixes`; guia avisa do `SCRIPT ERROR` e diz que a 3ª parte do id é livre | docs |
| M4-B11 | `RegEx` em cache (`MapData.is_valid_id`, contagem de palavras, chamadas técnicas) | — |
| M4-B12 | Fixture `bundle_completo.json` sem o nome e o sprite do Conselheiro Gabriel (usa "Guia de Teste" e `hero`) | `grep` sem ocorrências |

## Re-auditoria (2026-12-22)

> Auditor: Agente 3 (QA) · Escopo: `git diff 434779f..2d1a269` (commit `2d1a269`).
> Método:
> - leitura integral do diff (linter, `ContentDB`, `MapData`, testes, fixtures, docs);
> - `tools/build-game.ps1 -SkipAndroid -SkipWeb`: verificador OK, **GUT 82/82 (522 asserts)**, `BUILD_GAME_OK`;
> - repetição, numa cópia no scratchpad (já apagada), dos 10 casos de `SCRIPT ERROR` do M4-01 e das brechas do `text_in_code`, mais cerca de 30 casos novos.
>
> Somente leitura; só esta seção foi acrescentada.

### Veredito final

**APROVADO COM RESSALVAS.**

O ALTO (M4-01) e o MÉDIO (M4-02) estão corrigidos e com teste:
- nenhum dos casos de borda produz mais `SCRIPT ERROR` no linter;
- desafio com tipo errado nunca é aceito como válido.

As correções introduziram **um falso positivo novo de severidade média** (M4-R1): consertos que diferem só na indentação são recusados como "texto repetido". Ele não bloqueia a tag, mas deve ser corrigido antes do conteúdo do Módulo 12, porque indentação em Python é tema central. Os demais pontos novos são BAIXOS.

**Tag `m-4`: liberada** depois de o CI ficar verde com o push de `2d1a269`.

### Status de cada achado

| Achado | Status | Evidência da re-auditoria |
|---|---|---|
| M4-01 (ALTO) | ✅ **Corrigido** | Os 10 casos originais dão o código certo, sem `SCRIPT ERROR`, e nenhum desafio fica válido: `concepts [[]]`/`[[1,2]]` → `bad_type`; `answer.option []`/`[1,2]`, `answer.line []`, `answer.fix []` e `blanks [[]]` → `bad_answer`; linha sem `text` → `empty_text`; `schema_version []` no manifesto → `schema_version`; `start_challenge []` → `missing_challenge`. Também testei sem erro de script: `order`/`alternatives` aninhados, id de opção ou linha como lista, porta com `to`/`spawn` lista e `regions [[]]` no manifesto. Nenhum `"%s" % valor` sem lista restou no linter. O teste de fuzz (`test_tipos_errados_nao_derrubam_o_linter`, >500 casos) cobre `check_challenge`. Resíduo no `ContentDB`: M4-R2 |
| M4-02 (MÉDIO) | ✅ **Corrigido**, com limites conhecidos | Agora detectados: `print(` só no comentário, `blueprint(`, `is_invalid(`, `print(` dentro da string, `"""` numa linha e em várias linhas, `"" + "frase"`, `"""` sem fechar e cópia de enunciado em `.tscn`. Continuam passando (BAIXO, M4-R3): `"frase"; print("")` na mesma linha, `obj.print("frase")`, continuação com `\` e `'''` em várias linhas. A concatenação em pedaços de ≤ 2 palavras está documentada no guia. Plano e guia agora têm a mesma lista |
| M4-B1 | ✅ | `content_version: [1]` → `ERROR: ContentDB: 'content_version' inválido` e a carga segue (5 desafios, v0); `test_content_version_invalida` |
| M4-B2 | ✅ | `check_region` devolve `[]` com `region` ≠ nome do arquivo; `test_regiao_com_nome_diferente_fica_de_fora` |
| M4-B3 | ✅ (ver M4-R1, M4-R4) | `[__]` fora de `fill_blanks` → `bad_code`; `x = "abc` → `bad_code`; opções repetidas → `bad_answer`; `fixes` passam pelas regras de código |
| M4-B4 | ⏸ Adiado para o 5c | Aceito |
| M4-B5 | ✅ | Bloco sem `fim` → `text_in_code` apontando a linha de abertura |
| M4-B6 | ✅ | `"prompt": 5` → `bad_type`; guia atualizado |
| M4-B7 | ⏸ Adiado para o 5a | Aceito; RESULTS corrigido |
| M4-B8 | ✅ | Ramos novos testados (`rev` 0, `\r`, `content_version`, spawn, sprite, fuzz) |
| M4-B9 | ✅ | Teste compara com a soma das regiões do manifesto |
| M4-B10 | ✅ | ARCHITECTURE, aviso de `SCRIPT ERROR` e 3ª parte do id livre: conferidos |
| M4-B11 | ✅ | `RegEx` estáticas em `MapData.is_valid_id`, `_word_count` e `_tech_regex` |
| M4-B12 | ✅ | `bundle_completo.json` usa "Guia de Teste"/`hero`; `grep` por Gabriel/`mentor` nas fixtures: nada |

### Achados novos

#### M4-R1 (MÉDIO) — Consertos que diferem só na indentação são recusados como repetidos
- **Onde:** `content_linter.gd`, `_items`: `texts.has(text.strip_edges())`. O `strip_edges` também apaga os espaços do início.
- **Evidência:** em `find_bug`, `fixes` = `"    print(i)"` e `"        print(i)"` → `["bad_answer"]` ("texto repetido em 'fixes'"). O mesmo acontece com `"    print(i)"` × `"print(i)"`.
- **Impacto:** a escolha do recuo certo é justamente o que se ensina num `find_bug` de Python (o próprio `py.tutorial.bug.001` é sobre indentação). Hoje o tutorial passa só porque as opções também diferem em outra coisa.
- **Correção:** para `fixes` (e para qualquer texto que seja código), comparar o texto exato ou só com `rstrip`. Manter o `strip_edges` para opções e tokens de texto. Teste: duas opções que diferem só no recuo passam.

#### M4-R2 (BAIXO) — `ContentDB` ainda tem um `%` sem lista
- **Onde:** `content_db.gd:40`, `push_error("... nome de região inválido no manifesto: %s" % name)`.
- **Evidência:** com `"regions": [[], "tutorial"]`:
  ```
  SCRIPT ERROR: not enough arguments for format string in operator '%'.
      [0] load_from (res://scripts/autoload/content_db.gd:40)
  ```
  A carga aborta e nem o `tutorial` é carregado (0 desafios; o log `[content]` nem aparece). O linter pega o caso (`bad_manifest`) e o CI reprova, então só importa se o CI for contornado.
- **Correção:** `% [name]` (e, por padrão, em `:26` e `:45`, que hoje recebem `String`).

#### M4-R3 (BAIXO) — Brechas que restam no `text_in_code`
- Uma chamada técnica **no código** libera todas as strings da linha: `label.text = "Bem-vindo à vila, herói"; print("")` → 0 erros.
- A lookbehind aceita `.`, então `obj.print("Bem-vindo à vila, herói")` também passa. Isso é intencional para `MapData.invalid(...)`, mas vale para qualquer objeto.
- Não são vistas: continuação de linha com `\` dentro da string e `'''` (três aspas simples, que o GDScript também aceita) em várias linhas.

Sugestão: isentar só as strings que estão **entre os parênteses** da chamada técnica e tratar `'''` como `"""`. Pode esperar o Módulo 5a.

#### M4-R4 (BAIXO) — Regra de aspas recusa docstring de Python em várias linhas
- **Evidência:** em `predict_output` Python, `def f():\n    """Soma dois\n    numeros."""\n    return 1` → `bad_code` ("texto entre aspas sem fechar").
- **Análise:** o guia agora documenta "aspas abertas e fechadas na mesma linha", então é uma restrição declarada. Mesmo assim, ela vai pesar em desafios de funções em Python. Tratar `"""`/`'''` junto com o M4-B4, no Módulo 5c.
- **Sem falso positivo** nos casos testados: apóstrofo em comentário `#`/`//`, f-string com aspas simples internas, `char c = '"'` e `@"C:\pasta"` em C#.

#### M4-R5 (BAIXO/informativo) — Detecção de cópias também pega comentários
- `check_copies` procura o prefixo de 24 caracteres no arquivo inteiro, inclusive em comentários: um `# Comentário: Variáveis são trocadas pelo seu valor` é recusado.
- A diferença de maiúsculas escapa.
- O erro não traz número de linha.

Aceitável: é o mesmo comportamento do teste antigo do Módulo 3. Sugestão: incluir a linha no `where`.

### O que bloqueia o quê (após a re-auditoria)

| Pendência | Bloqueia a tag `m-4`? | Quando resolver |
|---|---|---|
| CI verde depois do push de `2d1a269` | **Sim** | Agora |
| M4-R1 consertos que diferem só no recuo | Não | Antes do conteúdo do Módulo 12 (de preferência no 5a) |
| M4-R2, M4-R3 | Não | Módulo 5a |
| M4-R4 e M4-B4 | Não | Módulo 5c (tokenizador) |
| M4-B7 | Não | Módulo 5a |
| M4-R5 | Não | Opcional |

## Correções após a re-auditoria (2026-12-22)

| Achado | Correção | Evidência |
|---|---|---|
| M4-R1 (MÉDIO) indentação apagada na comparação de textos repetidos | Compara o texto sem tirar o recuo do começo (só os espaços do fim), então `"    x = 1"`, `"x = 1"` e `"        x = 1"` são consertos diferentes | `test_regras_novas_da_auditoria` |
| M4-R2 (BAIXO) `% name` sem lista no `ContentDB` | Todos os `%` do `content_db.gd` com lista | Fixture `db/manifest.json` com `[]` em `regions`: erro "nome de região inválido", sem `SCRIPT ERROR` |
| M4-R3, M4-R5 (BAIXO) | Aceitos; registrados como limites conhecidos da regra (o guia já cita a frase partida em pedaços) | — |
| M4-R4 (BAIXO) docstring multilinha | **Adiado para o Módulo 5c**, junto com o B4 | — |
