# Plano do Módulo 4 — ContentDB, esquema e linter de conteúdo

Autor: AGENTE 1 (Arquiteto). Data: 2026-12-22. Status: **aprovado pelo usuário em 2026-12-22** (tabela 10/20/30 → ADR-016); implementado (ver `RESULTS_MODULE_4.md`).
Base: ROADMAP §Módulo 4, ARCHITECTURE §4.3, TESTING §3, RF-11, auditoria do Módulo 3 (M3-02, M3-03).

## 1. Objetivo
Este módulo não muda o que o jogador vê. Ele prepara o terreno dos desafios (Módulos 5 e 6) e do conteúdo do MVP (Módulo 12):
1. um **formato único e documentado** para os desafios;
2. um **verificador de conteúdo (linter)** que roda no CI e reprova conteúdo quebrado **antes** de chegar ao jogador;
3. o **ContentDB**, que carrega os desafios no jogo e os entrega por id.

## 2. Arquitetura
| Peça | Arquivo | Papel |
|---|---|---|
| Manifesto | `content/pt_BR/manifest.json` | `schema_version`, `content_version` e a lista de regiões e de arquivos de diálogo. Evita listar pastas dentro do pacote exportado. |
| Regiões | `content/pt_BR/regions/*.json` | Desafios, no formato do ARCHITECTURE §4.3. |
| `ContentLinter` | `scripts/logic/content_linter.gd` | Lógica pura. Recebe dados (dicionários) e devolve uma lista de erros `{code, where, message}`. Sem cena e sem estado global. |
| `ContentDB` (autoload) | `scripts/autoload/content_db.gd` | Lê o manifesto e as regiões no boot, passa cada desafio pelo linter e indexa por id. API: `get_challenge(id)`, `has_challenge(id)`, `challenges_in_region(region)`, `content_version`. Desafio inválido não entra (erro no log). |
| Ferramenta de CI | `tests/tools/lint_content.tscn/.gd` | Roda o linter sobre todo o conteúdo real (regiões, diálogos, mapas e código `.gd`) e imprime os erros de forma legível. Falha com `CONTENT LINT FAILED`. Entra no `build-game.ps1`, no `ci.yml` e no `deploy-web.yml`. |
| Fixtures | `tests/fixtures/content/valid/` e `invalid/` | Exemplos válidos (lógica, Python, **C# e Kotlin**) e um arquivo inválido por regra. Não vão para o jogo (`tests/*` já é excluído do export). |
| Guia | `docs/CONTENT_GUIDE.md` | Como escrever cada tipo de desafio, com exemplo, e as regras do linter. |

O `DialogueRunner` e o `MapData` continuam donos da validação de diálogos e mapas; o linter **os chama** e soma as regras entre arquivos (referências cruzadas).

## 3. Formato dos desafios

**Campos comuns (todos obrigatórios, salvo indicação):**
- `id`: `<lingua>.<regiao>.<conceito>.<nnn>`, ex.: `py.intro.print.001`. **Imutável** depois de publicado; corrigir texto aumenta o `rev`.
- `rev`: inteiro ≥ 1.
- `language`: `logica` (pseudocódigo pt-BR), `python`, `csharp`, `kotlin`. O prefixo do id precisa bater: `lg`, `py`, `cs`, `kt`.
- `type`: `multiple_choice`, `predict_output`, `fill_blanks`, `order_lines`, `find_bug`, `command_sequence`.
- `difficulty`: 1, 2 ou 3; `points` segue a tabela da seção 5.
- `ranked`: booleano (`command_sequence` sempre `false` no MVP).
- `concepts`: lista não vazia de ids (`print`, `variavel`, `laco_for`...).
- `prompt`, `explanation`: texto não vazio, com limite de tamanho.
- `hints`: 1 a 3 dicas. No jogo, elas serão faladas pelo Conselheiro Gabriel (ADR-015).
- `code`: obrigatório onde o tipo usa código.
- Qualquer campo desconhecido é erro, para pegar erros de digitação (`awnser`).

**Por tipo:**
| Tipo | Campos | Regras |
|---|---|---|
| `multiple_choice` | `options` (2–4 `{id, text}`), `answer.option` | ids `a`–`d` únicos; a resposta existe |
| `predict_output` | igual + `code` | idem |
| `fill_blanks` | `code` com lacunas `[__]`, `tokens` (`{id, text}`), `answer.blanks` | nº de respostas = nº de lacunas; cada resposta existe em `tokens`; sobra ≥ 1 token como distrator |
| `order_lines` | `lines` (2–12 `{id, text}`), `answer.order`, `answer.alternatives` (opcional) | `order` e cada alternativa usam todas as linhas uma vez; alternativas diferentes entre si e da ordem principal |
| `find_bug` | `lines`, `answer.line`, `fixes` + `answer.fix` (opcionais, juntos) | a linha existe; o conserto existe entre os `fixes` |
| `command_sequence` | definido no Módulo 6 | no M4 só se exige `ranked: false`; os campos da grade entram no linter junto com o `CommandSim` |

**Regras de código (valem para as 4 linguagens):** sem tabulação, sem espaço no fim da linha, sem `\r`, parênteses/colchetes/chaves balanceados fora de strings. As fixtures de **C# e Kotlin** exercitam chaves, `;` e `val`/`var`; o realce de sintaxe dessas linguagens fica para o Módulo 5c.

## 4. Regras do linter
| Código do erro | Regra | Origem |
|---|---|---|
| `schema_version` | ausente ou diferente da suportada | TESTING §3 |
| `bad_id` / `duplicate_id` | id fora do padrão ou repetido em qualquer região | TESTING §3 |
| `unknown_type` | tipo desconhecido | TESTING §3 |
| `bad_answer` | resposta inexistente entre as opções/linhas/tokens | TESTING §3 |
| `blank_count` | nº de lacunas ≠ nº de respostas | TESTING §3 |
| `bad_points` | `points` fora da tabela de dificuldade | TESTING §3 |
| `empty_text` / `text_too_long` | texto vazio ou maior que o limite | TESTING §3, M3-03 |
| `unknown_field` / `missing_field` / `bad_type` | estrutura do JSON | novo |
| `bad_code` | regras de código da seção 3 | ARCHITECTURE §4.3 |
| `missing_challenge` | diálogo com `start_challenge` apontando para desafio inexistente | TESTING §3 |
| `bad_dialogue` / `bad_map` | erro devolvido pelo `DialogueRunner` / `MapData`; mapa apontando para diálogo, falante ou sprite inexistente (substitui `test_dialogue_content.gd`) | Módulo 3 |
| `text_in_code` | **frase em `.gd`**: string literal com 3 ou mais palavras fora de `addons/` e `tests/`. Permitida em linhas que chamam uma função de mensagem técnica (lista em `CONTENT_GUIDE.md` §7), com o comentário `# texto técnico` ou dentro de um bloco `# texto técnico: início/fim`; também pega cópias de textos do conteúdo em `.gd` e `.tscn` | **M3-02** |

Limites de tamanho iniciais (revistos no Módulo 5a, quando a tela de desafio existir): `prompt` 240, `explanation` 300, dica 180 (igual à fala do Gabriel), opção 80, linha de código 60 caracteres.

`start_challenge` continua reservado no `DialogueRunner` até o Módulo 5a; no M4 o linter já sabe conferir o id, testado com fixture.

A correspondência 1:1 com o `seed.sql` (TESTING §3) fica para o **Módulo 8b**, onde o seed é criado.

## 5. Decisão que preciso de você: pontos por dificuldade
| Dificuldade | Pontos (proposta) |
|---|---|
| 1 — fácil | 10 |
| 2 — média | 20 |
| 3 — difícil | 30 |

Tabela fixa e simples: ninguém consegue inflar o ranking escrevendo um desafio fácil que vale muito. Vira o ADR-016.

## 6. Conteúdo de exemplo
`content/pt_BR/regions/tutorial.json`, com **5 desafios curtos** (um por tipo, menos `command_sequence`), em lógica e Python, no tom épico do jogo. Servem para os Módulos 5a/5b testarem as telas; o conteúdo de verdade do MVP é o Módulo 12. Eles ainda não aparecem no jogo (a tela de desafio é o Módulo 5a).

## 7. Testes
- **`test_content_linter.gd`:**
  - cada fixture válida passa sem erros (lógica, Python, C#, Kotlin, um arquivo por tipo);
  - cada fixture inválida (`invalid/<codigo>.json`) gera **o erro com o código do nome do arquivo**;
  - existe pelo menos uma fixture inválida para cada código da tabela da seção 4 (o teste falha se alguém criar uma regra sem fixture);
  - a regra `text_in_code` com exemplos de `.gd` (frase proibida; `push_error` permitido; `# texto técnico` permitido).
- **`test_content_db.gd`:** carrega o manifesto real; `get_challenge` de id existente e inexistente; desafio inválido fica de fora com erro esperado (`assert_push_error`); `content_version` lido.
- **Conteúdo real:** a ferramenta de CI roda sobre tudo; um teste do GUT também roda o linter sobre o conteúdo real (dupla garantia).
- **Falha proposital:** antes do commit, quebro uma região de propósito e confirmo que o build local e o CI reprovam (depois desfaço).
- **Aparelhos:** smoke test no tablet (APK) e no navegador: o jogo abre, o log mostra `ContentDB: 5 desafios` e a vila funciona como antes. O iPhone fica opcional (nada muda na tela).

## 8. Critérios de aceite
1. O CI falha com cada fixture inválida e passa com as válidas (ROADMAP).
2. `CONTENT_GUIDE.md` descreve todos os tipos, com exemplo (ROADMAP).
3. A regra `text_in_code` reprova uma frase colocada num `.gd` (M3-02).
4. O pacote exportado (Android e Web) carrega o manifesto e as regiões (`include_filter` `*.json`).
5. GUT verde; vila e Gabriel funcionando como no Módulo 3. Versão 0.4.0.

## 9. Riscos
- **Números do JSON chegam como `float` no Godot:** o linter confere que `rev`, `difficulty` e `points` são inteiros de fato (`10.5` é erro).
- **Falsos positivos do `text_in_code`:** a lista de funções permitidas e o comentário `# texto técnico` resolvem; as strings atuais do código serão revistas uma a uma na implementação.
- **Escopo:** nenhuma tela nova, nenhum serviço novo, custo zero.
