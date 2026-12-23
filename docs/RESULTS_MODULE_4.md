# Resultados do Módulo 4 — ContentDB, esquema e linter de conteúdo

Data: 2026-12-22. Versão 0.4.0. Plano: `PLAN_MODULE_4.md` (aprovado; tabela de pontos no ADR-016).

## Critérios (ROADMAP + plano)
| # | Critério | Resultado | Evidência |
|---|---|---|---|
| 1 | CI falha com cada fixture inválida e passa com as válidas | ✅ | `test_cada_fixture_invalida_reprova_com_seu_codigo` (19 fixtures; cada uma gera só o seu código, exceto `missing_challenge`, que vem com `bad_dialogue` até o Módulo 5a), `test_fixtures_validas_passam` (lógica, Python, C#, Kotlin e conjunto completo), `test_todo_codigo_tem_fixture`. Falha proposital: `points` 15 → `[bad_points]` e exit 1 em `tools/ci-lint-content.sh` (o mesmo do CI) |
| 2 | `CONTENT_GUIDE.md` descreve todos os tipos com exemplo | ✅ | `docs/CONTENT_GUIDE.md` §4 (6 tipos; `command_sequence` com os campos no Módulo 6) e §7 (códigos de erro) |
| 3 | `text_in_code` reprova frase num `.gd` (M3-02) | ✅ | Falha proposital em `world.gd` → `CONTENT LINT FAILED: [text_in_code] ...world.gd:304` e o build reprova; `test_texto_no_codigo` |
| 4 | Pacote exportado carrega o conteúdo | ✅ | `index.pck` contém manifesto, região e diálogo e **não** contém `fixtures`; tablet (APK) e navegador: `[content] ContentDB: 5 desafios (conteúdo v1)` |
| 5 | GUT verde; vila como no Módulo 3 | ✅ | GUT 82/82 (524 asserts) após as correções da auditoria e da re-auditoria (75/75 antes); tablet: vila com o Gabriel, 60 FPS |

## Observações
- `test_dialogue_content.gd` (Módulo 3) foi substituído pelo linter: as mesmas verificações (diálogos válidos, mapas com diálogos e sprites existentes) e a regra `text_in_code` no lugar da busca por trechos de falas.
- Segunda barreira: o `ContentDB` também valida ao abrir o jogo. Com um desafio quebrado, o build já reprova na etapa de sintaxe (que roda com os autoloads), antes do verificador.
- Os JavaScripts do spike do Módulo 1 ficam entre `# texto técnico: início/fim`.
- iPhone não testado: nada muda na tela.
- Auditoria: APROVADO COM RESSALVAS; correções na seção "Correções do Desenvolvedor" de `AUDIT_MODULE_4.md` (M4-01 ALTO e M4-02 MÉDIO corrigidos).
