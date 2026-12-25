# Roadmap — Módulos de Implementação

> **Revisão 3 — 2026-12-23 (jogo de história).** Aprovada pelo usuário a partir de `docs/PLAN_REVISION_3.md`: jornada com 8 Selos, duelos de lógica, andar em grade, progressão do zero até criar a própria lógica, Python depois da 1.0 e **sem ranking nem contas na 1.0** (ADR-017 a ADR-020).
> Cada módulo termina com aprovação do Auditor (critérios **objetivos** no `PLAN_MODULE_<id>.md` de cada um), commit e tag `m-<id>`.
> Regras gerais de todo módulo:
> - CI verde.
> - Diff sem segredos (repositório **público**).
> - Checklist manual aplicável do TESTING.md preenchido (tablet e iPhone).
> - Testes novos confirmados por mutação (reprovam sem a correção).
> - Versões de ferramentas não mudam no meio do módulo.
> - Originalidade (ADR-017): nada de nomes, personagens, mapas, músicas, sprites ou textos de outros jogos.

## Visão geral

| ID | Módulo | Estado | Depende de |
|---|---|---|---|
| 0 | Preparação do ambiente | Aprovado (Docker adiado; deixa de ser necessário na 1.0) | — |
| 1 | Esqueleto + spike Web + APK | Aprovado (tag `m-1` aguarda a versão do iOS) | 0 |
| 2 | Mundo: tilemap, jogador, câmera, controles | Aprovado | 1 |
| 3 | Interação, NPCs, diálogo e flags | Aprovado | 2 |
| 4 | ContentDB, esquema de conteúdo e linter | Aprovado | 1 |
| 5a | Tela de desafio + múltipla escolha + prever saída | Aprovado | 4 |
| 5b | Lacunas, ordenar linhas, achar o bug | Aprovado | 5a |
| 6 | **Movimento em grade + D-pad** (4 direções, um tile por passo, virar sem andar, botões A/B) | Aprovado | 2 |
| 5c | Realce de sintaxe (pseudocódigo pt-BR) | Aprovado | 5a |
| 7 | Save local + tela de título + menu de pausa | Aprovado | 3 |
| 8a | Montar o programa: simulador, `andar`/`virar`/`pegar`/`repita`, avaliação por objetivo | Aprovado | 5a, 6 |
| 8b | Montar o programa: `se/senão`, `enquanto`, variáveis, comparações, e/ou/não | Aprovado | 8a |
| 8c | Montar o programa: procedimentos e listas | Aprovado | 8b |
| 9 | Duelos de lógica: energia, turnos, rivais com linha de visão, guardião, descanso, experiência e nível | Aprovado | 5b, 7 |
| 10 | Mundo da jornada: vários mapas, eventos de história em JSON, Selos, conquistas, diário | ✅ Aprovado (tags m-10a, m-10b, m-10c) | 6, 7, 9 |
| 11 | Currículo e verificador: matriz de conceitos, pré-requisitos, uma ideia nova por desafio, guia pedagógico | ✅ Aprovado (tag m-11) | 4 |
| 12 | **Capítulo 1:** Vila + Selos 1–2 (~25 desafios) → **beta para alunos** | — | 8a, 10, 11 |
| 13 | **Capítulo 2:** Selos 3–5 (~30 desafios) | — | 8b, 12 |
| 14 | **Capítulo 3:** Selos 6–8 + Torre final (~35 desafios) | — | 8c, 13 |
| 15 | Som, música (CC0) e acessibilidade (texto grande, volume, contraste) | — | 12 |
| 16 | Web/PWA de produção: botão Atualizar, ícones, carregamento, política de privacidade curta e créditos | — | 14 |
| 17 | APK de desenvolvimento + dossiê de distribuição Android | — | 16 |
| 18 | Playtest (5–10 alunos) e versão **1.0** | — | 17 |

**Os 8 Selos da 1.0** (detalhes em `PLAN_REVISION_3.md` §4.2):
- **0 Vila:** instrução;
- **1:** Sequência;
- **2:** Repetição;
- **3:** Condição;
- **4:** Variáveis;
- **5:** Repetir enquanto;
- **6:** Lógica combinada;
- **7:** Procedimentos;
- **8:** Listas;
- **★ Torre:** criar livremente.

**Futuro, sem data:**
- capítulo de Python (tradução dos 8 Selos);
- C# e Kotlin;
- contas, nuvem e ranking (os Módulos 8a–11 da Revisão 2, guardados abaixo como referência);
- viagem rápida;
- diálogos com escolhas.

---

## Módulos concluídos e 5c (texto da Revisão 2)

## Módulo 0 — Preparação do ambiente
**Objetivo:** Windows 11 pronto para editar, exportar (Web e APK debug) e rodar o backend local.

**Parte A — Jogo/Android**
| Ferramenta | Versão | Observação |
|---|---|---|
| Git | já instalado | `user.name`/`user.email` |
| **Godot** (edição padrão) | **4.8.x estável** (fixar exata) | `C:\Tools\Godot\` |
| Export templates | mesma versão exata | Editor → Gerenciar Modelos de Exportação |
| **Eclipse Temurin 17** (JDK) | 17.x LTS | Usado **só pelo Godot** (Editor Settings → Java SDK Path). Não mudar `JAVA_HOME` global |
| Android Studio | já instalado (JBR 25) | O JBR 25 **permanece** como Java do Android Studio |
| Android SDK | Platform-Tools; build-tools **36.1.0** (36 instalado; adicionar 36.1.0 se a validação do Godot pedir); platforms **android-36** (37 instalado; adicionar 36 se pedido); **cmdline-tools (latest)** | **Sem NDK/CMake** no MVP (export sem Gradle) |

**Parte B — Backend local**
| Ferramenta | Observação |
|---|---|
| **Docker Desktop** (backend WSL2) | Grátis para uso pessoal/educacional; requer reinício |
| **Supabase CLI** | Via Scoop (`scoop install supabase`) ou binário oficial do repositório `supabase/cli` |
| VS Code (opcional) + `godot-tools` | Edição de JSON/SQL/Markdown |

**Configuração:**
- Godot → Editor Settings → Export → Android:
  - `Java SDK Path` = pasta do Temurin 17;
  - `Android SDK Path` = `%LOCALAPPDATA%\Android\Sdk`.
- Debug keystore: o Godot usa/gera automaticamente (confirmar e registrar).
- Emulador é opcional. Exige o recurso "Plataforma do Hipervisor do Windows". Prioridade: celular real.

**Ações do USUÁRIO:**
- **Celular:**
  - ativar Opções do desenvolvedor (tocar 7× em "Número da versão") → **Depuração USB**;
  - conectar o cabo e aceitar a chave RSA do PC.
- **Instaladores:** aprovar os que pedem permissão de administrador e aceitar a licença do Docker Desktop.
- **GitHub:** conta `Kael-kj` confirmada; publicação inicial pela conta pessoal (ADR-005 item 4); organização dedicada fica opcional até o Módulo 13.
- **Supabase:** criar a conta (login GitHub, sem cartão) — pode ficar para o M8a.

**Critérios de aprovação (objetivos):**
1. Godot 4.8.x abre e lista os templates da mesma versão.
2. Editor Settings mostra Java SDK Path → Temurin 17; `"<temurin>\bin\java" -version` retorna 17.x.
3. Sem erros na validação do preset Android (sem Gradle).
4. `adb devices` lista o celular como `device`.
5. Projeto vazio: APK debug **instala e abre no celular via one-click deploy/`adb install`**.
6. Projeto vazio exporta para Web e abre em `localhost` no navegador.
7. `docker run hello-world` OK; `supabase start` sobe a stack local e `supabase status` mostra as URLs. **Adiado (ADR-013, 2026-12-22):** deve estar resolvido, ou substituído por um projeto Supabase Free de desenvolvimento, antes do Módulo 8a.
8. `docs/ENVIRONMENT.md` criado com versões exatas, `min_sdk`/`target_sdk` padrão do Godot 4.8 e caminhos.

## Módulo 1 — Esqueleto + spike de plataformas
**Arquivos:** `game/project.godot`, `scenes/boot/`, `scenes/spike/`, `export_presets.cfg`, `.github/workflows/deploy-web.yml`, `.github/workflows/ci.yml`, `addons/gut/`.

**Funcionalidade:**
- Cena de teste com tilemap Kenney, personagem com joystick, botão, campo de texto, som após o 1º toque e contador de FPS.
- Export Web single-threaded + PWA publicado no GitHub Pages (conta pessoal por ora; ver ADR-005 item 4).
- APK debug via ADB.
- GUT rodando headless no CI.

**Testes:** TESTING §4.1 (resumido) no Android (Chrome + APK) e §4.2 no **iPhone do usuário** (Safari e tela de início).

**Critérios:**
1. ≥ 30 FPS na cena em Android e iPhone.
2. Áudio toca no iOS após o toque.
3. Teclado virtual abre no campo de texto no iOS, **ou** o fallback `JavaScriptBridge` foi demonstrado.
4. Tamanho do download web e versão do iOS registrados.
5. 1 teste GUT trivial passa no CI (compatibilidade do GUT com 4.8 confirmada).

**Se falhar no iOS:** acionar o critério de reversão do ADR-001.

## Módulo 2 — Mundo
**Arquivos:** `scenes/world/village/`, `scenes/actors/player/`, `scripts/autoload/event_bus.gd`, `scenes/ui/hud/`.

**Funcionalidade:**
- `TileMapLayer` com colisão.
- Câmera com limites.
- Animação em 4 direções.
- Joystick + teclado.
- Transição de mapa com fade.

**Testes:** unitário entrada → vetor de direção; manual de colisão e transição.

**Critérios:**
1. Percorrer todo o perímetro sem atravessar parede.
2. Ida e volta pela porta preserva o ponto de entrada.
3. ≥ 30 FPS no Android e no iPhone.

## Módulo 3 — Interação, NPCs, diálogo e flags
**Arquivos:** `scenes/actors/npc/`, `scenes/ui/dialogue/`, `scripts/autoload/game_state.gd`, `scripts/logic/dialogue_runner.gd`, `content/pt_BR/dialogues/village.json`.

**Testes:** unitários do `DialogueRunner`:
- seleção por flag;
- ações;
- fim do diálogo;
- referência inválida gera erro claro.

**Critérios:**
1. Testes verdes.
2. Fala muda após a flag.
3. Porta abre por ação.
4. `grep` não encontra textos de diálogo em `.gd`.

## Módulo 4 — ContentDB, esquema e linter
**Arquivos:** `scripts/autoload/content_db.gd`, `scripts/logic/content_linter.gd`, `content/pt_BR/regions/*.json` (exemplos), `tests/fixtures/content/` (incluindo **C# e Kotlin**), `docs/CONTENT_GUIDE.md`.

**Testes:** TESTING §3.

**Inclui (da auditoria do Módulo 3, M3-02):** regra do linter que reprova literais de frase de diálogo em arquivos `.gd`.

**Critérios:**
1. CI falha com cada fixture inválida e passa com as válidas.
2. `CONTENT_GUIDE.md` descreve todos os tipos com exemplo.

## Módulo 5a — Tela de desafio + múltipla escolha + prever saída
**Arquivos:** `scenes/challenges/challenge_screen/`, `widgets/choice/`, `scripts/logic/validators/choice_validator.gd`, `scripts/autoload/challenge_service.gd`.

**Funcionalidade:**
- Enunciado, código (monoespaçado, sem realce ainda) e opções.
- Feedback, explicação e dica.
- Sinal `challenge_completed(id, answer)`.

**Testes:** validador (certo, cada errado, malformado); integração abrindo um desafio de exemplo.

**Critérios:**
1. Testes verdes.
2. Alvos de toque ≥ 48 dp medidos no inspetor.
3. Texto legível sem zoom em tela de 5,5".
4. Certo/errado indicado por ícone **e** cor.

## Módulo 5b — Lacunas, ordenar linhas, achar o bug
**Arquivos:** `widgets/fill_blanks/`, `widgets/order_lines/`, `widgets/find_bug/`, validadores correspondentes.

**Testes:** TESTING §2 para os 3 tipos, incluindo `alternatives` e `fix` opcional.

**Critérios:**
1. Testes verdes.
2. Arrastar funciona com o dedo no Android e no iPhone sem rolar/zoom da página.
3. Alternativa por toque (tocar a origem → tocar o destino) disponível para acessibilidade.

## Módulo 5c — Realce de sintaxe
**Arquivos:** `scripts/logic/syntax_tokenizer.gd`, temas de cor.

**Funcionalidade:** tokenizador para pseudocódigo pt-BR e Python (MVP). Regras de C# e Kotlin cobertas só pelas fixtures de teste.

**Critérios:**
1. Testes de tokenização verdes para as 4 linguagens (C#/Kotlin via fixtures).
2. Contraste AA de cada cor de token contra o fundo.


> Nota da Revisão 3 sobre o 5c: só pseudocódigo pt-BR na 1.0. Python entra com o capítulo de Python; as fixtures de C#/Kotlin continuam como teste do tokenizador.

---

## Módulos da Revisão 3

Os critérios detalhados saem no `PLAN_MODULE_<id>.md` de cada módulo, aprovado pelo usuário antes de implementar. Abaixo ficam o objetivo e os critérios mínimos.

### Módulo 6 — Movimento em grade + D-pad
- Grade de 16 px e 4 direções, sem diagonal; um tile por passo, com animação.
- Toque rápido vira sem andar; segurar anda sem parar; vale a última direção pressionada.
- D-pad virtual + botões A (interagir) e B (segurar = correr). Teclado: setas/WASD, A = Z/Enter/Espaço/E, B = X/Backspace. Esc e o Voltar do Android fecham diálogos e desafios (os controles de toque somem neles).
- **Critérios:**
  1. Testes da fila de direções e do passo.
  2. Nunca para fora da grade.
  3. Colisão por tile, com NPCs ocupando tile.
  4. ≥ 30 FPS no tablet e no iPhone.
  5. Botões ≥ 48 pt.

### Módulo 7 — Save local + menus
- Tela de título (Novo jogo / Continuar), menu de pausa e salvar/carregar (flags, posição, Selos, experiência, desafios concluídos).
- `schema_version` com migração; arquivo corrompido gera backup e aviso.
- **Critérios:**
  1. Testes de serialização, migração e corrompido.
  2. Fechar e reabrir mantém o progresso no Android e no Safari.

### Módulos 8a–8c — Montar o programa
- Blocos por toque → toque ou arrasto, liberados por Selo.
- Simulador em grade com animação passo a passo e limite de passos.
- Avaliação **por objetivo**, em um ou mais cenários.
- **Critérios:**
  1. Vetores de programas certos e errados.
  2. Laço infinito encerrado.
  3. Duas soluções diferentes aceitas.
  4. Arrastar no iPhone sem rolar nem dar zoom na página.

### Módulo 9 — Duelos de lógica
- Programar / Dica / Fugir; energia; dano pela dificuldade; rival que vê o herói e desafia uma vez.
- Guardião que dá o Selo; derrota leva ao descanso sem perder nada; experiência sobe o nível.
- **Critérios:**
  1. Testes da regra do duelo (vitória, derrota, dica, fuga proibida contra guardião).
  2. Linha de visão.
  3. Rival não luta de novo.

### Módulo 10 — Mundo da jornada
- Eventos de história em JSON (mover NPC, falar, flag, duelo, esperar, virar), validados pelo verificador.
- Selos, conquistas e diário de conceitos.
- **Critérios:**
  1. Nenhuma frase em `.gd`.
  2. Evento inválido reprova o build.
  3. Ida e volta entre mapas preserva o ponto de entrada.

### Módulo 11 — Currículo e verificador
- Matriz de conceitos na ordem da jornada.
- Regras novas:
  - pré-requisito;
  - uma ideia nova por desafio;
  - tamanho de código por Selo;
  - queda de dificuldade.
- Guia pedagógico no CONTENT_GUIDE.
- **Critério:** um exemplo inválido por regra nova.

### Módulos 12–14 — Capítulos
- Enredo e falas aprovados pelo usuário a cada capítulo.
- Conferência de originalidade pelo Auditor.
- **Critérios:**
  1. 0 erros do verificador.
  2. Capítulo zerável.
  3. Assets em `LICENSES.md`.
- **Playtest:** com alunos no fim do Capítulo 1.

### Módulos 15–18 — Som, publicação e 1.0
- Como os Módulos 13–15 da Revisão 2, sem a parte de contas e ranking.
- Política de privacidade curta: nenhum dado sai do aparelho.

---

## Referência: módulos retirados da 1.0 (Revisão 2)
Os Módulos **6** (comandos, absorvido pelo 8a–8c), **7** (save com outbox), **8a–8c** (backend Supabase), **9a–9b** (conta e LGPD de conta), **10** (sincronização), **11** (ranking) e **12–15** (conteúdo, PWA, APK, polimento) da Revisão 2 estão no histórico do Git: `git show m-5b:docs/ROADMAP.md`.
