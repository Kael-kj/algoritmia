# Roadmap — Módulos de Implementação

> Revisão 2 — 2026-12-21. Cada módulo termina com aprovação do Auditor (critérios **objetivos** abaixo), commit e tag `m-<id>`. Branch: `modulo-<id>-descricao`.
> Regras gerais de todo módulo:
> - CI verde.
> - Diff sem segredos (repositório **público**).
> - Checklist manual aplicável do TESTING.md preenchido.
> - Versões de ferramentas não mudam no meio do módulo.

## Visão geral

| ID | Módulo | Depende de |
|---|---|---|
| 0 | Preparação do ambiente (Godot/Android + Docker/Supabase CLI) | — |
| 1 | Esqueleto + spike Web (Android Chrome, iPhone Safari) + APK via ADB | 0 |
| 2 | Mundo: tilemap, jogador, câmera, controles | 1 |
| 3 | Interação, NPCs, diálogo e flags | 2 |
| 4 | ContentDB, esquema de conteúdo e linter | 1 |
| 5a | Tela de desafio + múltipla escolha + prever saída | 4 |
| 5b | Lacunas, ordenar linhas, achar o bug (arrastar/tocar) | 5a |
| 5c | Realce de sintaxe (pseudocódigo + Python; fixtures C#/Kotlin) | 5a |
| 6 | Desafio de comandos (simulador em grade) | 5a |
| 7 | Save local, outbox e fluxo offline | 3, 5b |
| 8a | Backend: schema, RLS, grants e testes de acesso | 0 + gatilho do ADR-013 (Docker local ou projeto Supabase de dev) |
| 8b | Backend: RPCs de jogo, limites de taxa, apelido, ranking | 8a |
| 8c | Backend: Edge Functions (recuperação, exclusão), keepalive, backup | 8b |
| 9a | Conta: cadastro, login, refresh, logout, código de recuperação | 7, 8c |
| 9b | Perfil, consentimento LGPD/ECA, opt-in de ranking, exclusão, política | 9a |
| 10 | Sincronização em lote e migração convidado → conta | 9b |
| 11 | Ranking (tela) | 10 |
| 12 | Conteúdo do MVP (vila, lógica, dungeon Python) | 5b, 6 (escrita começa após o 4) |
| 13 | Web/PWA de produção + testes no iPhone | 11, 12 |
| 14 | APK de desenvolvimento + dossiê de distribuição Android | 13 |
| 15 | Polimento, acessibilidade e beta | 13 |

---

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

## Módulo 6 — Desafio de comandos
**Arquivos:** `scripts/logic/command_sim.gd`, `scenes/challenges/widgets/commands/`, `tests/vectors/command_sim.json`.

**Critérios:**
1. Todos os vetores passam.
2. Limite de passos encerra laços infinitos.
3. Animação ≥ 30 FPS.

## Módulo 7 — Save local, outbox e fluxo offline
**Arquivos:** `scripts/autoload/save_manager.gd`, `scripts/logic/save_migrator.gd`, `scripts/logic/outbox_queue.gd`, `scenes/menu/`.

**Testes:**
- serialização;
- migração de `schema_version`;
- arquivo corrompido (backup + aviso);
- outbox (ordem, persistência, deduplicação por `challenge_id`).

**Critérios:**
1. Testes verdes.
2. Fechar e reabrir mantém o progresso no Android e no Safari.
3. Jogo completo em modo avião até o 1º desafio da dungeon.
4. A outbox guarda a resposta de cada conclusão.

## Módulo 8a — Backend: schema, RLS e grants
**Arquivos:** `backend/supabase/config.toml`, `migrations/0001_schema.sql`, `0002_rls_grants.sql`, `tests/` (pgTAP).

**Funcionalidade:**
- Tabelas do ARCHITECTURE §4.5.
- Schema `private`.
- RLS em todas as tabelas.
- **Nenhum GRANT** de tabela para `anon`/`authenticated`.
- `unique(lower(nickname))`.
- FKs `on delete cascade`.

**Testes:** TESTING §5 S1–S4 no Supabase **local**.

**Critérios:**
1. `supabase test db` verde.
2. `supabase db reset` reproduz o banco do zero.
3. Projeto `reinos-prod` criado (região registrada) **sem** aplicar migrações ainda.

## Módulo 8b — Backend: RPCs de jogo
**Arquivos:** `migrations/0003_rpc.sql`, `seed.sql` (gerado por `scripts/tools/gerar_seed.gd`), `tests/`.

**Funcionalidade:**
- `create_profile`, `submit_answers` (lote ≤ 25), `get_leaderboard`, `get_my_rank`, `upsert_save`, `get_save`, `update_profile`, `regenerate_recovery_code`, `ping`.
- Limites de taxa (SECURITY §3).
- Filtro de apelido.
- `GRANT EXECUTE` explícito.

**Testes:**
- S5–S16;
- paridade com `tests/vectors/answers.json`;
- lote de 25 conclusões offline aceito sem `flagged`.

**Critérios:**
1. Todos os testes verdes no local.
2. Seed gerado bate 1:1 com o conteúdo (verificado pelo linter).

## Módulo 8c — Backend: Edge Functions, keepalive e backup
**Arquivos:** `functions/recover-account/`, `functions/delete-account/`, `.github/workflows/keepalive.yml`, `docs/OPERATIONS.md`.

**Funcionalidade:**
- Recuperação por código com limites (SECURITY §4).
- Exclusão via API admin.
- Keepalive (heartbeat com escrita).
- Procedimento de backup/restauração e checklist "volta às aulas".

**Testes:** S17–S22 no local (`supabase functions serve`); restauração de um dump no Supabase local.

**Critérios:**
1. Testes verdes.
2. Nenhuma chave secreta no repositório ou em logs.
3. `OPERATIONS.md` revisado pelo usuário.
4. Migrações e funções aplicadas em `reinos-prod`.
5. Security Advisor da nuvem **sem itens de nível ERROR**.

## Módulo 9a — Conta: cadastro, login, sessão, recuperação
**Arquivos:** `scripts/autoload/backend.gd`, `scenes/ui/account/` (entrar, criar, recuperar, código).

**Funcionalidade:**
- Signup/login.
- Refresh automático.
- Logout com revogação.
- Exibição única do código de recuperação com "copiar" e confirmação.
- Recuperar acesso.
- Mensagens de erro pt-BR genéricas.

**Testes:**
- unitários do parser de respostas/erros;
- token expirado → refresh;
- refresh inválido → volta ao login.
- Manual Android + iPhone.

**Critérios:**
1. Fluxos completos nas duas plataformas.
2. **40 cadastros simulados do mesmo IP em 10 min passam** com os Rate Limits configurados.
3. Código nunca registrado em log.

## Módulo 9b — Perfil, LGPD/ECA, exclusão
**Pré-condição bloqueante:** revisão do texto oficial do ECA Digital e do Decreto 12.880/2026 (SECURITY §7), com o mecanismo de ciência/consentimento do responsável definido e aprovado pelo usuário.

**Arquivos:** `scenes/ui/account/profile`, `scenes/ui/consent/`, `web/privacy.html`, `web/termos.html`.

**Funcionalidade:**
- Faixa etária com bloqueio < 13.
- Aceite de termos/política com versão.
- Ciência do responsável para 13–17.
- Opt-in de ranking desmarcado.
- Trocar apelido.
- Ranking on/off.
- Excluir conta.

**Critérios:**
1. Checklist LGPD/ECA do TESTING §6 100%.
2. Exclusão remove todos os registros (consulta no banco).
3. Política publicada com contato suportealgoritmia@gmail.com.

## Módulo 10 — Sincronização e migração convidado → conta
**Arquivos:** `scripts/autoload/sync_service.gd`.

**Funcionalidade:**
- Envio da outbox em lotes.
- Backoff.
- Erro de taxa tratado como "tentar depois".
- Idempotência.
- Sync do `save_state`.
- Indicador online/offline.

**Testes:**
- 20 conclusões offline → reconectar → 20 `completions`, sem duplicar e sem `flagged`;
- exclusão de conta com outbox pendente (outbox descartada);
- backend indisponível não trava.

**Critérios:** todos os testes verdes; nenhuma conclusão perdida/duplicada.

## Módulo 11 — Ranking
**Arquivos:** `scenes/ui/leaderboard/`.

**Critérios:**
1. Ordem correta (pontos desc; desempate por quem atingiu o total primeiro).
2. Quem não deu opt-in e quem está banido não aparecem.
3. Somente apelido + pontos.
4. Testado com 1.000 jogadores sintéticos no local.

## Módulo 12 — Conteúdo do MVP
**Arquivos:** `content/pt_BR/**`, mapas finais, `assets/**`, `assets/LICENSES.md`.

**Funcionalidade:**
- Vila (tutorial épico).
- Região da Lógica (~10 desafios).
- Dungeon Python (~10–12 + chefe).

**Testes:**
- linter;
- revisão técnica de cada trecho Python, executado **pelo autor fora do jogo** só para conferir a saída;
- playtest completo.

**Critérios:**
1. Usuário aprova o texto.
2. 0 erros de linter.
3. MVP zerável.
4. 100% dos assets em `LICENSES.md`.

## Módulo 13 — Web/PWA de produção
**Funcionalidade:**
- Deploy automático por tag.
- Manifest e ícones.
- Tela de carregamento.
- `version.json` + botão Atualizar.
- Instalação como app no Chrome Android e no Safari iOS.

**Critérios:**
1. TESTING §4.2 e §4.3 100% no iPhone do usuário e no Android.
2. Atualização de versão comprovada (o PWA instalado recebe a nova versão).
3. Download dentro da meta ou desvio justificado.

## Módulo 14 — APK de desenvolvimento + dossiê de distribuição
**Funcionalidade:**
- APK debug gerado a partir do mesmo projeto, instalado via ADB.
- `docs/ANDROID_DISTRIBUTION.md` com o estado atual da verificação de desenvolvedor e as opções (conta limitada gratuita, conta US$ 25, *advanced flow*) para **decisão futura do usuário**.

**Critérios:**
1. APK instala e atualiza por cima via ADB mantendo o progresso.
2. Nenhuma keystore ou senha no repositório.
3. Dossiê revisado.

## Módulo 15 — Polimento, acessibilidade, beta
**Critérios:**
1. Sem bugs bloqueantes.
2. Playtest com 5–10 alunos registrado.
3. Lista priorizada para V2 (Python intermediário + C# introdução).

## Pós-MVP
- **V2:** Python intermediário + Região C#.
- **V3:** Região Kotlin + comparação entre linguagens.
- **Depois:** Códex, conquistas, ranking por turma, OAuth, desafios de comandos no ranking (simulador em Edge Function com os mesmos vetores), distribuição de APK conforme decisão do usuário.
