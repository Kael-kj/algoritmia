# Arquitetura

> **Revisão 3 (2026-12-23):** a 1.0 não tem backend, contas nem ranking (ADR-018). As seções sobre Supabase, RLS, RPCs, anti-trapaça, autenticação, apelido, sincronização e LGPD de conta ficam **suspensas**, como referência para o futuro. Na 1.0 nenhum dado sai do aparelho. Partes novas (grade, duelos, eventos de história, Montar o programa) são detalhadas no plano de cada módulo.

> Revisão 2 — 2026-12-21 (pós-auditoria). Decisões em DECISIONS.md. Itens "a verificar" devem ser confirmados no módulo indicado.

## 1. Tecnologia do jogo

### 1.1 Comparação (mantida para registro)

| Critério | **Godot 4 (GDScript)** | Flutter + Flame | Kotlin + Compose / Compose MP Web |
|---|---|---|---|
| RPG 2D com tilemap | ✅ Nativo (`TileMapLayer`, colisão, câmera, animação) | 🟡 Flame + `flame_tiled` (Tiled externo) | ❌ Tudo escrito à mão |
| Android | ✅ | ✅ | ✅ |
| Web/PWA | ✅ Export Web com PWA embutido | ✅ | 🟡 Wasm, amadurecendo |
| Safari iOS | ✅ Single-threaded (padrão desde 4.3) sem SharedArrayBuffer/COOP/COEP. ⚠️ Particularidades do WebGL2 do Safari; áudio pode estalar com FPS baixo; relatos de perda de contexto/memória — testar | ✅ | ⚠️ Exige WasmGC (Safari 18.2+) |
| Download web | 🟡 ~8–10 MB comprimido (a medir no M1) | 🟡 ~2–4 MB | 🟡 ~3–8 MB |
| UI de formulários | 🟡 Boa, menos produtiva; teclado virtual no Web a testar | ✅ | ✅ |
| Aprendizado | 🟢 GDScript ≈ Python | 🟡 Dart + Flame | 🟢 Kotlin, mas exige motor próprio |
| Testes | 🟡 GUT/gdUnit4 headless | ✅ | ✅ |

### 1.2 Decisão (Aceita): **Godot 4.8.x**, GDScript, renderer *Compatibility*, Web single-threaded
- Godot 4.8 estável desde 10/12/2026. Usar a **edição padrão** (a edição .NET do 4.8 exige .NET 10 e não exporta para Web). Fixar a versão exata (ex.: `4.8.0-stable`) em `docs/ENVIRONMENT.md` e no CI.
- **Export Android:** usar o **template pré-compilado (sem Gradle)** no MVP, o que dispensa NDK e CMake. A versão da doc 4.8 recomenda **OpenJDK 17** (versões superiores são aceitas, mas a 17 é a recomendada) e lista `build-tools 36.1.0`, `platforms/android-36` e `cmdline-tools/latest`. O NDK 29 e o CMake 3.22.1 só são necessários para build Gradle (futuro).
- **Java:** **Temurin 17** apontado **apenas** em *Editor Settings → Export → Android → Java SDK Path*. O JBR 25 do Android Studio continua sendo o Java do Android Studio, sem mudança no `JAVA_HOME` global. Alternativa: *Project → Setup Android Build…* do 4.8, que baixa JDK/SDK num local próprio (avaliar no Módulo 0).
- Desafios sem digitação. Campos de texto existem só no login e no cadastro. Se o teclado virtual falhar no Safari, usar um `<input>` HTML sobreposto via `JavaScriptBridge` (decidido no M1).
- Alternativa registrada: Flutter + Flame (critério de reversão no ADR-001).

## 2. Backend

### 2.1 Comparação (resumo)
| | Supabase Free | Firebase Spark | Servidor próprio |
|---|---|---|---|
| Cartão | Não | Não | VPS grátis sem cartão é rara |
| Lógica no servidor | ✅ RPC SQL + Edge Functions (cota grátis mensal) | ❌ Sem Functions | — |
| Ranking/agregação | ✅ SQL | 🟡 No cliente | — |
| Pausa | ⚠️ ~7 dias sem atividade | Não pausa | — |
| Limites | 50k MAU, 500 MB DB, 5 GB egress, 2 projetos | 1 GiB, 50k leituras/dia | — |

### 2.2 Decisão (Aceita): **Supabase**
- **Ambientes:**
  - **Local:** Supabase CLI + Docker Desktop, para desenvolvimento e testes de RLS/RPC/Edge Functions.
  - **Nuvem `reinos-prod`:** produção.
  - Um projeto `reinos-staging` é opcional (o limite Free é de 2 projetos ativos).
- **Região:** São Paulo (`sa-east-1`) se disponível no Free (**a verificar** no Módulo 8a); caso contrário, a política informa a transferência internacional.
- **Chaves:**
  - O cliente usa somente a `sb_publishable_...`.
  - As Edge Functions usam a chave secreta, injetada pelo próprio ambiente da função.
  - As chaves legadas `anon`/`service_role` não são usadas (estão em depreciação).
- **Exposição do Data API:**
  - Tabelas **sem GRANT** para `anon`/`authenticated`, com RLS ativada como defesa em profundidade.
  - Todo acesso via funções RPC com `GRANT EXECUTE ... TO authenticated` explícito e `REVOKE ... FROM public, anon`.
  - Exceção: `ping`, que é liberada para `anon`.
  - Isso está alinhado à mudança do Supabase (2026) em que tabelas novas não são expostas automaticamente.
- **Cliente:** um `Backend.gd` próprio, usando `HTTPRequest`, chama:
  - **Auth (GoTrue):** `POST /auth/v1/signup`, `/auth/v1/token?grant_type=password`, `/auth/v1/token?grant_type=refresh_token` e `/auth/v1/logout`.
  - **RPC:** `POST /rest/v1/rpc/<fn>`.
  - **Edge Functions:** `POST /functions/v1/recover-account` e `/functions/v1/delete-account`.

### 2.3 Funções do servidor
| Função | Tipo | Quem chama | Resumo |
|---|---|---|---|
| `create_profile(nickname, age_band, terms_version, guardian_ack, show_in_ranking)` | RPC | autenticado | Cria perfil e **retorna o código de recuperação** (gerado no servidor, guardado só como hash) |
| `submit_answers(items jsonb)` | RPC | autenticado | Lote ≤ 25 `{challenge_id, answer}`; valida, grava `attempts`/`completions`; retorna resultado por item |
| `get_leaderboard(limit)` / `get_my_rank()` | RPC | autenticado | Só `show_in_ranking AND NOT banned` |
| `upsert_save(data)` / `get_save()` | RPC | autenticado | Estado não competitivo (≤ 64 KB) |
| `update_profile(nickname?, show_in_ranking?)` | RPC | autenticado | Apelido moderado; opt-in/opt-out |
| `regenerate_recovery_code()` | RPC | autenticado | Invalida o anterior, retorna novo |
| `ping()` | RPC | anon | Grava heartbeat (keepalive) |
| `recover-account` | Edge Function | anon | e-mail + código + nova senha → valida hash com limite de tentativas → troca senha via API admin → encerra sessões → gera novo código |
| `delete-account` | Edge Function | autenticado (JWT) | Apaga usuário via API admin; cascata remove todos os dados |

### 2.4 Autenticação (Aceita)
- Convidado (local) → conta com e-mail + senha. **Confirmação de e-mail desativada e sem SMTP.** O e-mail funciona apenas como identificador.
- **Código de recuperação:** fluxo e segurança em SECURITY.md §4.
- **Tokens:** ficam em `user://`. No Android, isso é o armazenamento privado do app; no Web, é o IndexedDB **da origem dedicada** (ver §3).
- **Limites de taxa do Auth:** ajustar em *Auth → Rate Limits* para comportar uma turma de 40 alunos no mesmo IP (RNF-17). O padrão observado pelo Auditor é de 30 req/5 min por IP para cadastro/login, o que é insuficiente.

## 3. Hospedagem e distribuição (Aceita)

| Item | Escolha | Observações |
|---|---|---|
| Web/PWA (canal principal) | **GitHub Pages**, repositório **público**, deploy por GitHub Actions | Publicar via **organização dedicada** (`https://<org>.github.io/`) para não compartilhar origem/IndexedDB com outros sites do usuário. Sem cabeçalhos customizados (não são necessários). Limites: site ≤ 1 GB, ~100 GB/mês (soft) |
| Android | PWA via Chrome ("Instalar app") | Mesmo build Web |
| APK | Só desenvolvimento, via `adb install` / *one-click deploy* | Keystore de debug. Distribuição a alunos fora do MVP (ADR-005, R7) |
| Política/termos | `web/privacy.html`, `web/termos.html` no mesmo site | Linguagem acessível para adolescentes |

**Atualização do PWA:** o build grava `version.json`; o jogo compara com a versão em cache e oferece "Atualizar" (limpa o cache do service worker do Godot). A estratégia exata de invalidação do service worker do Godot 4.8 será verificada no M13.

**Repositório público, regras:**
- Nada de `.env`, chaves secretas, keystores, dumps ou backups.
- Nenhuma senha de banco em workflows.
- O workflow de keepalive usa apenas a chave publishable, que é pública por design, guardada em *Actions variables*.

## 4. Arquitetura do jogo

### 4.1 Camadas
```
┌──────────────────────────── Cenas (UI e Mundo) ────────────────────────────┐
│ Boot · MainMenu · World(Village/LogicRegion/PyDungeon) · DialogueBox ·     │
│ ChallengeScreen(+ widgets por tipo) · Leaderboard · Account · Settings     │
├──────────────────────────── Sistemas (autoloads) ──────────────────────────┤
│ EventBus · GameState · ContentDB · ChallengeService · SaveManager ·        │
│ SyncService(outbox) · Backend(HTTP) · AudioManager · Settings              │
├──────────────────────────── Lógica pura (testável headless) ───────────────┤
│ validators/*.gd · command_sim.gd · content_linter.gd · syntax_tokenizer.gd │
│ dialogue_runner.gd · outbox_queue.gd · save_migrator.gd                    │
├──────────────────────────── Dados ─────────────────────────────────────────┤
│ content/pt_BR/*.json · user://save.json · user://outbox.json · Supabase    │
└────────────────────────────────────────────────────────────────────────────┘
```
Regra: lógica pura não depende de nós/cenas.

### 4.2 Sistemas
| Sistema | Responsabilidade |
|---|---|
| Movimento | `CharacterBody2D`, joystick virtual/tocar-para-andar, teclado no desktop |
| Interação | `Area2D` detecta `Interactable` → botão Interagir |
| Diálogo | `DialogueRunner` (JSON, condições por flag, ações `set_flag`, `open_door`, `start_challenge`) |
| Desafios | `ChallengeService` + widgets por tipo; validação local; emite `challenge_completed(id, answer)` |
| Progresso | `GameState`: flags, concluídos, posição |
| Save local | `SaveManager` + `save_migrator` (`schema_version`), backup em corrupção |
| Sincronização | `SyncService`: outbox persistente **com a resposta dada**; envia em lotes de ≤ 25; trata "limite de taxa" como *tentar depois* com backoff; idempotente |
| Áudio | `AudioManager`; desbloqueio no 1º toque (Safari) |

### 4.3 Formato de conteúdo
`game/content/pt_BR/manifest.json` (versões e lista de arquivos), `regions/*.json` e `dialogues/*.json`. IDs `<lingua>.<regiao>.<conceito>.<nnn>` **imutáveis** (`lg`, `py`, `cs`, `kt`; a 2ª parte é a região). Regras completas e exemplos de cada tipo: `docs/CONTENT_GUIDE.md`; pontos fixos por dificuldade (ADR-016).

```json
{
  "schema_version": 1,
  "region": "intro",
  "challenges": [
    {
      "id": "py.intro.print.001",
      "rev": 1,
      "language": "python",
      "type": "predict_output",
      "difficulty": 1,
      "points": 10,
      "ranked": true,
      "concepts": ["print", "concatenacao"],
      "prompt": "O guardião do selo pergunta: o que este feitiço revela?",
      "code": "nome = \"Ada\"\nprint(\"Olá, \" + nome)",
      "options": [
        {"id": "a", "text": "Olá, Ada"},
        {"id": "b", "text": "Olá, nome"},
        {"id": "c", "text": "\"Olá, \" + nome"},
        {"id": "d", "text": "Erro"}
      ],
      "answer": {"option": "a"},
      "explanation": "O operador + junta (concatena) textos; a variável é substituída pelo valor.",
      "hints": ["Variáveis são trocadas pelo seu valor quando o código roda."]
    }
  ]
}
```

| type | answer |
|---|---|
| `multiple_choice`, `predict_output` | `{"option": "a"}` |
| `fill_blanks` | `{"blanks": ["t_for", "t_in", "t_range"]}` |
| `order_lines` | `{"order": ["l3","l1","l2"], "alternatives": [[...]]}` |
| `find_bug` | `{"line": "l2", "fix": "b"}` (`fix` opcional, junto com a lista `fixes`) |
| `build_program` | validado por simulação (`ProgramSim`, Módulos 8a a 8c: sensores, `se`, `enquanto`, variáveis, `expect`, procedimentos e listas): certo = cumpre o objetivo em todos os cenários |

Salvamento e desafios (M8B-02): a conclusão é salva na hora do acerto, com a tela de desafio ainda aberta. Todo efeito de um desafio no mundo (abrir porta, entregar item, mover o herói) deve vir da flag `done.<id>` ou do sinal `challenge_completed`, nunca do fechamento da tela; senão o save do acerto fica sem ele.

**Fixtures de C# e Kotlin** (em `game/tests/fixtures/content/`, não distribuídas) validam chaves, `;`, `val/var` e indentação no linter e no tokenizador.

### 4.4 Estrutura de pastas
```
/
├─ README.md  ·  .gitignore  ·  docs/
├─ game/                                  # projeto Godot 4.8
│  ├─ project.godot  ·  export_presets.cfg (sem senhas/caminhos pessoais)
│  ├─ addons/gut/                         # versão compatível com 4.8 (a verificar)
│  ├─ assets/ (art/, audio/, fonts/, LICENSES.md)
│  ├─ content/pt_BR/ (regions/, dialogues/)
│  ├─ scenes/ (boot/, menu/, world/, actors/, ui/, challenges/)
│  ├─ scripts/ (autoload/, logic/, logic/validators/, tools/)
│  └─ tests/ (unit/, integration/, fixtures/, vectors/)
├─ backend/supabase/                      # pasta do Supabase CLI
│  ├─ config.toml
│  ├─ migrations/ (0001_schema.sql, 0002_rls_grants.sql, 0003_rpc.sql, ...)
│  ├─ functions/ (recover-account/, delete-account/)
│  ├─ seed.sql (gerado: challenges + private.challenge_keys + blocked_words)
│  └─ tests/ (pgTAP *.sql)
├─ web/ (privacy.html, termos.html)
└─ .github/workflows/ (ci.yml, deploy-web.yml, keepalive.yml)
```

### 4.5 Modelo de dados

**Local** (`user://save.json`):
```json
{
  "schema_version": 1, "content_version": 3,
  "player": {"map": "village", "x": 120, "y": 64, "facing": "down"},
  "flags": {"intro_done": true},
  "completed": {"py.intro.print.001": {"at": "2026-12-21T10:00:00Z"}},
  "settings": {"music": 0.7, "sfx": 1.0, "text_size": "normal"},
  "account": {"user_id": null}
}
```
`user://outbox.json`: `[{"challenge_id": "...", "answer": {...}, "client_at": "..."}]`. Guarda a **resposta**, não só a conclusão, para permitir validação no servidor e migrar o convidado para uma conta.

**Nuvem:**
```mermaid
erDiagram
    AUTH_USERS ||--|| PROFILES : "on delete cascade"
    PROFILES ||--o{ COMPLETIONS : conclui
    PROFILES ||--o{ ATTEMPTS : tenta
    PROFILES ||--o| SAVE_STATES : guarda
    PROFILES ||--|| RECOVERY_CODES : "hash (private)"
    CHALLENGES ||--o{ COMPLETIONS : referencia
    CHALLENGES ||--|| CHALLENGE_KEYS : "resposta (private)"

    PROFILES {
        uuid id PK "FK auth.users"
        text nickname "unique lower(nickname)"
        text age_band "13-15 | 16-17 | 18+"
        timestamptz guardian_ack_at "obrigatorio se menor"
        text terms_version
        timestamptz terms_accepted_at
        bool show_in_ranking "default false"
        bool banned "default false"
        bool flagged "default false"
        timestamptz created_at
        timestamptz last_seen_at
    }
    CHALLENGES {
        text id PK
        text region
        text type
        int points
        bool ranked
        int rev
    }
    CHALLENGE_KEYS {
        text challenge_id PK
        jsonb answer
    }
    COMPLETIONS {
        uuid user_id PK
        text challenge_id PK
        int points_awarded
        bool via_batch
        timestamptz completed_at
    }
    ATTEMPTS {
        bigint id PK
        uuid user_id
        text challenge_id
        bool correct
        timestamptz at
    }
    SAVE_STATES {
        uuid user_id PK
        jsonb data "<= 64 KB"
        int schema_version
        timestamptz updated_at
    }
    RECOVERY_CODES {
        uuid user_id PK
        text code_hash "bcrypt"
        int failed_count
        timestamptz locked_until
        timestamptz created_at
    }
```
Schema `private` (não exposto): `challenge_keys`, `recovery_codes`, `blocked_words`, `heartbeat`, `recovery_attempts(key, at)`.
Todas as FKs de dados de usuário usam `on delete cascade` a partir de `profiles`/`auth.users`. As RPCs tratam "perfil inexistente" (JWT antigo após exclusão) com erro, **sem recriar dados**.

### 4.6 Fluxograma de navegação
```mermaid
flowchart TD
    A[Boot: conteúdo + save local] --> B{Primeira vez?}
    B -- sim --> C[Boas-vindas + aviso de privacidade]
    B -- não --> D[Menu principal]
    C --> D
    D --> E[Continuar / Novo jogo]
    D --> F[Conta]
    D --> G[Ranking]
    D --> H[Configurações]
    F --> F1{Logado?}
    F1 -- não --> F2[Entrar / Criar conta / Recuperar acesso]
    F2 -- criar --> F3[Faixa etária 13+ · termos e política · ciência do responsável se 13-17 · apelido · opt-in ranking desmarcado]
    F3 --> F3b[Exibe código de recuperação uma vez · confirmar que guardou]
    F3b --> F4[Migrar progresso e outbox do convidado]
    F2 -- recuperar --> F6[e-mail + código + nova senha] --> F3b
    F1 -- sim --> F5[Perfil: apelido · ranking on/off · novo código · sair · excluir conta]
    G --> G1{Online e logado?}
    G1 -- não --> G2[Entre e ative o ranking para aparecer]
    G1 -- sim --> G3[Top 50 + minha posição]
    E --> W[Vila Inicial]
    W <--> R[Região da Lógica]
    W <--> P[Dungeon Python]
    W & R & P --> N[NPC / objeto] --> DL[Diálogo]
    DL -- start_challenge --> CH[Desafio]
    CH --> V{Validação local}
    V -- errado --> CH2[Feedback + dica] --> CH
    V -- certo --> OK[Explicação + recompensa]
    OK --> S[Save local + outbox com a resposta]
    S --> SY{Online e logado?}
    SY -- sim --> RPC[submit_answers em lote]
    SY -- não --> Q[Fica na outbox]
    OK --> FL[Flag: porta abre] --> W
```

## 5. Arte e áudio
| Fonte | Licença | Uso |
|---|---|---|
| Kenney (*Tiny Town*, *Tiny Dungeon*, *UI Pack*, *RPG Audio*, *Interface Sounds*) | CC0 | Base visual única 16×16, SFX |
| Google Fonts (monoespaçada OFL + fonte com acentos pt-BR) | SIL OFL 1.1 | Código e UI |
| OpenGameArt/itch.io | Varia | Só CC0 ou CC-BY com crédito; evitar CC-BY-SA, GPL, NC |
| Música épica | CC0 | 2–3 faixas no MVP |

Cada asset é registrado em `assets/LICENSES.md` no mesmo commit em que entra no projeto. A tela de Créditos lista todos.

## 6. Custos
| Item | Plano | Limites relevantes | Se exceder |
|---|---|---|---|
| Godot, GUT, Android Studio, Temurin, Git, Docker Desktop, Supabase CLI | Grátis (Docker Desktop: grátis para uso pessoal/educacional/pequenas empresas) | — | — |
| GitHub (repo público, Pages, Actions) | Free | Pages: 1 GB, ~100 GB/mês; Actions ilimitado em repo público; workflows agendados desativados após 60 dias sem atividade | Banda limitada/aviso; keepalive para |
| Supabase | Free | 2 projetos, 500 MB DB, 50k MAU, 5 GB egress, cota mensal de Edge Functions, pausa ~7 dias | Sem cartão não há cobrança: serviço restringido/pausado. 1 aluno ≈ < 50 KB → ~10 mil alunos |
| Lojas, Apple, domínio, SMTP | Não usados | — | — |
| **Total** | | | **R$ 0** |

Reconfirmar limites em supabase.com/pricing no Módulo 8a.

## 7. Riscos técnicos
| # | Risco | Prob. | Impacto | Mitigação |
|---|---|---|---|---|
| R1 | Godot Web com problemas no Safari iOS (WebGL2, áudio, memória/perda de contexto, teclado) | Média | Alto | Spike no M1 com o iPhone do usuário; renderer Compatibility; sem digitação; reversão para Flutter |
| R2 | Produção de conteúdo lenta | **Alta** | Alto | MVP pequeno; templates; linter |
| R3 | Supabase pausado (férias) e keepalive desativado após 60 dias | Média | Médio | Jogo offline; heartbeat com escrita; checklist "volta às aulas"; restauração pelo painel |
| R4 | Trapaça no ranking (respostas no cliente) | Alta | Baixo/Médio | Pontos no servidor; teto; limites; `flagged` para revisão manual |
| R5 | Cadastro em massa bloqueado por limite do Auth por IP (turma no mesmo Wi-Fi) | Alta | Médio | Ajustar Rate Limits; testar com 40 cadastros; orientar o professor a cadastrar em grupos |
| R6 | Download web grande | Média | Médio | Compressão, atlas, OGG curtos, tela de carregamento |
| R7 | **Verificação de desenvolvedor Android** (Brasil desde 30/09/2026; global em 2027) bloqueia distribuição de APK | **Alta** | Médio (mitigado) | PWA como canal principal; APK só via ADB; opções futuras: conta limitada gratuita (50 aparelhos) ou conta de US$ 25 (exige decisão do usuário) |
| R8 | Perda do código de recuperação pelo aluno | Média | Médio | Tela que obriga confirmar; gerar novo código quando logado; aviso periódico |
| R9 | Não conformidade com LGPD/ECA Digital | Média | Alto | 13+, dados mínimos, opt-in, sem chat/anúncios, revisão do texto oficial antes do M9b (bloqueante) |
| R10 | Mudanças de limites/termos dos serviços | Média | Médio | Backend isolado; SQL portável |
| R11 | Incompatibilidade JDK/SDK/Godot | Baixa (após correção) | Médio | Temurin 17 só no Godot; export sem Gradle; seguir a doc 4.8 |
| R12 | Conflito de sincronização entre dispositivos | Baixa | Baixo | Conclusões monótonas (união); estado do mapa = último a gravar |
| R13 | Origem compartilhada no GitHub Pages expõe tokens | Baixa | Alto | Organização dedicada; nenhum outro site na mesma origem |
| R14 | Perda de dados do banco | Baixa | Alto | Dump mensal local cifrado; restauração testada |
| R15 | GUT incompatível com Godot 4.8 | Baixa | Baixo | Verificar no M1; alternativa gdUnit4 |
| R16 | Docker Desktop pesado/instável com Hyper-V/WSL2 (**ocorrido**, ver ADR-013) | Média | Médio | 32 GB de RAM suficientes; fallback: testar no projeto de nuvem staging |

## Duelos (Módulo 9)
- **Regra pura:** `DuelRules` (energia, golpes, dica, fuga, fim), `Progression` (experiência → nível → energia máxima) e `SightMath` (linha de visão em linha reta, cortada pelo primeiro tile bloqueado). Sem tela nem estado global: testadas em `test_duel_rules.gd`.
- **Conteúdo:** `DuelData` lê e confere `duels.json`; o `ContentDB` guarda os duelos válidos; o verificador liga duelo e NPC do mapa.
- **Tela:** `DuelScreen` (camada 5) mostra o duelo; cada Programar abre a `ChallengeScreen` (camada 6) em **modo duelo**: uma tentativa, sem Dica, sem concluir o desafio. O Voltar vai para a tela da frente.
- **Mundo:** o `World` para o herói no tile em que um rival o vê (`stops_at`), mostra o alerta, faz o rival andar até ele e conduz desafio → duelo → fala final. Vitória liga `duel.won.<id>` (e `seal.<n>`), soma a experiência e roda o `on_win`; derrota leva ao descanso; fuga deixa o rival esperar o herói sair da vista. Durante o duelo não se salva.
- **Save (schema 2):** `xp`, `rest_map` e `rest_spawn`; o nível sai da experiência. Migração 1 → 2 em `SaveMigrator`.
- **Desafios próprios (Módulo 10c):** errar não avança (`DuelRules.answer`); `DuelRules.start(d, nível, first)` começa no índice sorteado pela `DuelScreen` (`start_index` fixa a ordem nos testes). O verificador (`_check_duel_challenges`) recusa desafio de duelo em terminal ou em dois duelos e um conjunto menor que `DuelRules.min_challenges`.

## Eventos de história e rotas (Módulo 10a)
- **Regra pura:** `EventData` lê e confere `events.json` (gatilhos, condições e passos; o caminho do `move` é simulado contra o terreno do mapa). Testado em `test_event_data.gd`.
- **Execução:** o `World` cria um `EventPlayer`, que roda o primeiro evento que vale ao entrar no mapa (`check_enter`) ou ao pisar num tile (`check_step`). Cada passo usa peças do mundo (`event_dialogue`, `npc`, `move_thing`, `event_duel` e o sinal `duel_ended`). Durante a cena: sem andar, menu, interação, rival nem save.
- **Bloqueio de tiles:** `MapData.blocks_terrain` (só terreno) + os NPCs e objetos montados no mapa agora (`World.blocked`). Assim um NPC com condição que não está no mapa não bloqueia, e o NPC que anda numa cena leva o bloqueio junto.
- **Rota 1:** `scenes/world/route_1/`; a passagem da vila é uma porta trancada que o `on_win` da Mestra Íris abre (`open_door: route_1`).

## Menu da jornada (Módulo 10b)
- **Conteúdo:** `journey.json` (8 Selos), `achievements.json` e `journal.json`, lidos por `JourneyData` (puro). O `ContentDB` carrega só o formato; o `ContentLinter` confere também as referências e o exemplo do diário (código `bad_journey`).
- **Regras:** `Achievements` (puro) tira o estado das flags (`seal.*`, `done.*`, `duel.won.*`) e do nível, e diz o que foi ganho agora (`ach.<id>`, `journal.<id>`).
- **No mundo:** `JourneyWatcher` confere tudo no quadro seguinte a cada mudança de flag ou de nível, e também logo antes de gravar o save, para a conquista ir junto. Os avisos esperam o herói livre (`World.can_show_notice`) e o letreiro do HUD parado. Ao carregar um save, o progresso antigo é ganho **sem aviso**.
- **Telas:** `scenes/ui/journey/` (`JourneyScreen` e as telas de Selos, Conquistas e Diário), abertas pelo `PauseMenu` em grade de 2 colunas. O Voltar e o Esc voltam da entrada do diário para a lista, da tela para o menu e do menu para o jogo. Um intervalo mínimo entre dois Voltar evita que o Voltar duplo do Android feche o menu junto com a tela.

## Currículo (Módulo 11)
- **Conteúdo:** `content/pt_BR/curriculum.json` (8 Selos com conceitos, blocos, condições, palavras-chave e tamanho máximo, mais a ordem da jornada). Só o verificador lê: o jogo não carrega o currículo.
- **Regra pura:** `CurriculumData` confere o formato (`parse`), tira os conceitos de um desafio (`concepts_of`: declarados, blocos da paleta e da solução, condições compostas e palavras-chave do código pelo `SyntaxTokenizer`), mede a solução (`size_of`) e aplica as regras pedagógicas na ordem (`check`). O `ContentLinter` liga tudo (`_check_curriculum`, código `bad_curriculum`).
