# Auditoria do Módulo 0 — Preparação do ambiente

> Auditor: Agente 3 (QA) · Data: 2026-12-22 · Escopo: commits `1664caa`, `4029bbb`, `56397fd` (`git diff c9b2e25..HEAD`), `tools/*.ps1`, `.claude/launch.json`, `docs/ENVIRONMENT.md`, ADR-013 em `docs/DECISIONS.md`, `docs/ROADMAP.md` (Módulo 0) e R16 em `docs/ARCHITECTURE.md`.
> Método: leitura integral, `git log`/`git grep` em busca de segredos e dados pessoais, e uma simulação somente leitura da resolução de caminhos do `serve-web.ps1`. Nada foi instalado nem editado fora deste arquivo. As evidências de execução (versões, export, `adb install`, screenshot, WebGL) foram aceitas conforme o relato do coordenador, que é coerente com o `ENVIRONMENT.md`. Não as reexecutei.

## Veredito

**APROVADO COM RESSALVAS.**

- Os critérios 1, 2, 3, 4, 5, 6 e 8 têm evidência objetiva e suficiente.
- O critério 7 foi adiado pelo ADR-013, o que é **aceitável**: decisão explícita do usuário, nada até o Módulo 7 depende do Supabase e há um gatilho obrigatório antes do Módulo 8a.
- Não há CRÍTICO nem ALTO.
- **Antes de criar a tag `m-0` e antes do primeiro push**, corrigir os achados M-01 (ROADMAP), M-02 (e-mail dos commits) e M-04 (inconsistência no `ENVIRONMENT.md`).
- M-03 (`serve-web`) e M-05/M-06 podem ser corrigidos até o fim do Módulo 1.

## Verificação dos critérios

| # | Critério (ROADMAP M0) | Resultado | Observação |
|---|---|---|---|
| 1 | Godot 4.8.x + templates | ✅ | 4.8.stable.official.6b1d9928d; templates 4.8.stable |
| 2 | Temurin 17 no Godot | ✅ | 17.0.21.1; `JAVA_HOME` global inalterado (JBR 25), conforme o plano |
| 3 | Validação do preset Android sem erros | ✅ com nota | Exigiu build-tools 36.1.0, android-36 e ETC2/ASTC. O export sem ícone "emite erro" (ENVIRONMENT.md:43): o erro não bloqueia o export, mas o M1 deve definir o ícone (B-05) |
| 4 | `adb devices` → `device` | ✅ | Tablet Android 16, arm64 |
| 5 | APK debug instala e abre | ✅ | `adb install` Success; "Godot 4.8 OK"; OpenGL ES 3.2. `minSdk 24`/`targetSdk 36` medidos com aapt2. Instalação via ADB isenta da verificação de desenvolvedor (FAQ oficial do Android) |
| 6 | Export Web em localhost | ✅ | WebGL 2.0, single-threaded, sem COOP/COEP |
| 7 | Docker + `supabase start` | ⏸️ adiado | ADR-013; ver M-01 e M-06 |
| 8 | `ENVIRONMENT.md` | ✅ com ressalvas | Ver M-04 e B-01 a B-03 |

## Achados

### CRÍTICO
Nenhum.

### ALTO
Nenhum.

### MÉDIO

#### M-01 — O ROADMAP ainda trata o critério 7 como obrigatório e o Módulo 8a não depende do gatilho do ADR-013
- **Onde:**
  - `docs/ROADMAP.md:80` (critério 7 sem menção ao adiamento);
  - `docs/ROADMAP.md:24` (o 8a depende só de "0");
  - `docs/ROADMAP.md:54` e `:69` (Docker como instalação e ação do usuário, sem nota);
  - o commit `56397fd` diz "fecha critério 7", mas não toca no ROADMAP.
- **Impacto:** a fonte oficial dos critérios fica em contradição com o ADR-013. Um desenvolvedor pode iniciar o 8a sem a decisão Docker × projeto de desenvolvimento na nuvem.
- **Correção:** marcar no ROADMAP o critério 7 como "⏸️ adiado — ADR-013" e incluir no 8a a dependência "gatilho do ADR-013 resolvido (opção 1 ou 2, aprovada pelo usuário)". O critério 7, ou o equivalente da opção 2, vira critério de entrada do 8a.

#### M-02 — E-mail pessoal nos metadados dos commits de um repositório que será público
- **Onde:** os 4 commits (`c9b2e25`…`56397fd`) têm autor e committer o Gmail pessoal do usuário.
- **Impacto:** no push para o GitHub público, o e-mail fica permanentemente no histórico e é coletado por raspadores. O usuário forneceu esse e-mail como contato da política de privacidade, não necessariamente como identidade de commit. Ainda não há `remote`, então a correção é barata agora e cara depois.
- **Correção (decisão do usuário):**
  - Configurar `user.email` com o endereço *noreply* do GitHub (`<id>+<login>@users.noreply.github.com`) e ativar "Block command line pushes that expose my email".
  - **Antes do primeiro push**, reescrever o autor dos 4 commits locais (ex.: `git rebase -r --root --exec "git commit --amend --no-edit --reset-author"`).
  - Se o usuário preferir manter o e-mail, registrar essa aceitação.

#### M-03 — `serve-web.ps1`: verificação de prefixo permite ler pastas irmãs
- **Onde:** `tools/serve-web.ps1:29`, `if (-not $path.StartsWith($Root, ...))`, em conjunto com o `UnescapeDataString` da linha 25.
- **Problema:** o prefixo é comparado sem separador final. Simulei a mesma lógica com `Root = C:\Tools\godot-probe\build\web`:
  - `/%2e%2e/web2/x.txt` → `C:\Tools\godot-probe\build\web2\x.txt` → **passa**;
  - `/..%5cweb-old%5cx` → `...\build\web-old\x` → **passa**.
  
  O http.sys pode normalizar parte desses casos antes de o script recebê-los (não verifiquei com o servidor rodando), mas a checagem é frágil por desenho.
- **Impacto:** baixo hoje (servidor local, pasta de teste), mas o script será reutilizado com o jogo no M1.
- **Correção:**
  - Normalizar `Root` com separador final (`$RootSep = $Root.TrimEnd('\') + '\'`) e exigir `$path.StartsWith($RootSep, OrdinalIgnoreCase)`.
  - Rejeitar `rel` que contenha `..`, `:` ou `\`.
  - Responder 400 em vez de 404 para caminhos inválidos.
  - Teste manual: `curl "http://localhost:8060/%2e%2e/web2/x"` deve dar 404/400.

#### M-04 — `ENVIRONMENT.md` se contradiz sobre o Docker
- **Onde:** `docs/ENVIRONMENT.md:22` ("Docker Desktop — pendente, aguarda aceite da licença") × `:63` e ADR-013 (Docker Desktop 4.103.0 e WSL 3.0.5 instalados).
- **Impacto:** o registro de versões, que é o próprio critério 8, fica incorreto.
- **Correção:** linha 22 → `Docker Desktop | 4.103.0 | … | instalado; recursos do Windows pendentes (ADR-013)`. Acrescentar a linha `WSL | 3.0.5`.

#### M-05 — Reprodutibilidade e cadeia de suprimentos dos downloads
- **Onde:** `tools/setup-env.ps1:51`, `:79`, `:91-95` e `:120`.
- **Problema:**
  - Os checksums são buscados **na mesma origem e no mesmo momento** do arquivo (`SHA512-SUMS.txt` do release, API da Adoptium, `repository2-3.xml` do Google, `checksums.txt` do Supabase). Isso protege contra corrupção, mas não contra uma origem comprometida, e o resultado é TOFU.
  - O Temurin usa `latest/17`, e o cmdline-tools usa `latest` do canal 0. Uma nova execução instala versões **diferentes** das registradas (17.0.21.1, cmdline-tools 24.0).
  - O cmdline-tools só tem SHA-1 (limitação do repositório do Google).
- **Impacto:** o `ENVIRONMENT.md` deixa de corresponder ao que o script instala, o que afeta o CI e uma segunda máquina.
- **Correção:**
  - Fixar no script as versões exatas (Temurin `17.0.21.1+2`, cmdline-tools `24.0`) **e** os hashes esperados como constantes (tirados da execução verificada).
  - Manter a busca dinâmica apenas como modo `-Update` explícito.

#### M-06 — A saúde do Windows (armazenamento de componentes corrompido) não tem dono nem prazo
- **Onde:** ADR-013 em `docs/DECISIONS.md` (gatilho opção 1) e `docs/ENVIRONMENT.md:63`.
- **Problema:** 5.074 corrupções não reparadas desde 18/12 e a instalação de recursos adiada a cada reinício. Isso afeta Docker e emulador e pode afetar atualizações de segurança do Windows. O ADR trata o reparo só como caminho opcional para o Docker.
- **Impacto:** risco de manutenção e segurança da máquina de desenvolvimento, independente do projeto.
- **Correção:** recomendar ao usuário (ação com admin, que depende da aprovação dele) `DISM /Online /Cleanup-Image /RestoreHealth` + `sfc /scannow` assim que possível, e não só antes do 8a. Registrar o resultado no `ENVIRONMENT.md`.

### BAIXO

- **B-01 — Dados do aparelho e do usuário no repositório público.** `docs/ENVIRONMENT.md:60` traz marca/modelo (`Galaxy Tab A9+ SM-X216B`). Não há número de série nem ID do adb no repositório (verificado com `git grep`). O modelo é dado de baixo risco, mas desnecessário: basta "tablet Android 16, arm64, Adreno 619". `docs/ENVIRONMENT.md:35` contém o caminho absoluto `C:/Users/Usuario/...`; o nome de usuário é genérico, mas o melhor é usar `%LOCALAPPDATA%`.
- **B-02 — Telemetria do Supabase CLI não está no script.** `docs/ENVIRONMENT.md:21` afirma "telemetria desativada", mas o `setup-env.ps1:115-122` não a desativa. Numa nova máquina ela fica ligada. Incluir o comando de opt-out no script, ou documentar como foi feito.
- **B-03 — Divergência no método de instalação.** `docs/ENVIRONMENT.md:18` diz "36.1.0 via `sdkmanager`", enquanto o script e a observação da linha 68 usam `android.exe --no-metrics`. Uniformizar. O incidente de métricas (2 comandos) está corretamente divulgado.
- **B-04 — `configure-godot.ps1` não falha quando o export falha.** As linhas 118-125 imprimem `ANDROID_EXIT`/`WEB_EXIT`, mas sempre terminam com `CONFIGURE_GODOT_CONCLUIDO`. Lançar erro se `$a` ou `$w` forem diferentes de 0, para que o script sirva como evidência automática.
- **B-05 — Ícone.** `ENVIRONMENT.md:43` mostra que o export sem `application/config/icon` emite erro. Garantir o ícone no `project.godot` do M1 e manter "zero erros de validação" como critério.
- **B-06 — `setup-env.ps1:124-128`.** Altera o PATH persistente do usuário (está documentado). Se o PATH do usuário estiver vazio, `TrimEnd` sobre `$null` gera erro. Usar `"$userPath"`. O `android sdk install` pode pedir aceite de licença de forma interativa numa máquina nova: documentar ou usar o aceite explícito.
- **B-07 — `serve-web.ps1:18`.** O prefixo `http://localhost:` do HttpListener roteia pelo cabeçalho Host via http.sys; a escuta ficar restrita ao loopback depende do firewall. Para uso de desenvolvimento é aceitável. Se possível, usar `http://127.0.0.1:$Port/` e não abrir regra de firewall. O MIME não cobre `.ogg`, `.wav` e `.webmanifest` (o Godot usa `.json`); acrescentar para o M1.
- **B-08 — `.claude/launch.json:7`.** O caminho absoluto `C:/Tools/godot-probe/build/web` é específico da máquina e do projeto de teste. Atualizar no M1 para a pasta de export do jogo, que deve ser relativa e ignorada (`/game/build/` já está no `.gitignore`).

## Segredos e credenciais

- `git grep` não encontrou keystore, senha real, token, chave do Supabase nem número de série.
- A keystore de debug fica fora do repositório (`%APPDATA%\Godot\keystores`), e a senha padrão pública `android` está documentada como "só debug". Isso é adequado.
- O `.gitignore` cobre `*.keystore`, `*.jks`, `.godot/` e `.env*`.
- O projeto de teste com o APK fica fora do repositório (`C:\Tools\godot-probe`).
- O único dado pessoal relevante é o e-mail nos metadados dos commits (M-02). O README também o contém, como já apontado na re-auditoria (R-B2).

## ADR-013: é aceitável para concluir o módulo?

**Sim.** O adiamento foi decidido explicitamente pelo usuário, o bloqueio é ambiental (servicing do Windows) e não de projeto, nenhum módulo antes do 8a depende do Supabase, e há duas saídas concretas, ambas sem custo. Condições:
1. M-01: refletir o adiamento no ROADMAP e tornar o gatilho dependência formal do 8a.
2. Na opção 2, um projeto Supabase de desenvolvimento na nuvem mais o `reinos-prod` ocupam os **2 projetos Free**. O `reinos-staging` opcional (ADR-002) deixa de ser possível; registrar isso.
3. Na opção 2, os testes pgTAP e o restore apontam para a nuvem. Exigir uma trava no script de testes que recuse rodar se a URL ou o ref do projeto for o de produção.

## Ações para fechar o Módulo 0

| Prioridade | Ação | Responsável |
|---|---|---|
| Antes da tag `m-0` | M-01 (ROADMAP) e M-04 (ENVIRONMENT) | Desenvolvedor/Arquiteto |
| Antes do 1º push | M-02 (e-mail dos commits) | **Decisão do usuário** + Desenvolvedor |
| Até o fim do M1 | M-03, M-05, B-01 a B-08 | Desenvolvedor |
| Assim que possível | M-06 (DISM/SFC com admin) | **Usuário** |

---

## Correções do Desenvolvedor — 2026-12-22

| Achado | Situação | O que foi feito / evidência |
|---|---|---|
| M-01 | ✅ Corrigido | `ROADMAP.md:24`: o 8a depende de "0 + gatilho do ADR-013". `ROADMAP.md:80`: critério 7 marcado como adiado. |
| M-02 | ⏳ Decisão do usuário | Trocar o e-mail de autor pelo noreply do GitHub e reescrever os commits locais antes do 1º push (ainda não há remote). |
| M-03 | ✅ Corrigido | `serve-web.ps1`: recusa `..`, `\` e `:`; compara com `Root + '\'`; usa `-LiteralPath`. Teste com o servidor rodando: `/%2e%2e/web2/x.txt`, `/../web2/x.txt`, `/..%2ffora.txt`, `/%2e%2e%5cfora.txt` e `/..%5cweb2%5cx.txt` → 403 (o http.sys já recusa); `/C:%5cWindows%5cwin.ini` → 404 (barrado pela nova checagem); `/` e `/index.html` → 200. |
| M-04 | ✅ Corrigido | `ENVIRONMENT.md:22`: Docker 4.103.0 instalado e não funcional (ADR-013). |
| M-05 | ⏳ Adiado | Fixar versões e hashes do Temurin e da cmdline-tools no `setup-env.ps1`. Programado para o início do Módulo 1, antes de qualquer reinstalação. |
| M-06 | ⏳ Usuário | DISM RestoreHealth + `sfc /scannow` exigem admin e foram recomendados ao usuário. Também é a opção 1 do ADR-013. |
| B (bind) | ✅ Corrigido | Servidor escuta em `127.0.0.1` (e `localhost`). |
| B (exit) | ✅ Corrigido | `configure-godot.ps1` sai com código 1 se algum export falhar. |
| Demais B | ⏳ Backlog | Ícone, PATH vazio, MIME, `launch.json` absoluto, telemetria do Supabase no script e texto do `sdkmanager`: serão tratados no Módulo 1, que recria o projeto e os presets. |

Sintaxe dos dois scripts validada com o parser do PowerShell (0 erros).

---

## Re-auditoria 2026-12-22

> Escopo: commit `43fbd61` e a seção "Correções do Desenvolvedor". Somente leitura, sem commit, push nem instalação.
> Teste prático: rodei o `tools/serve-web.ps1` do commit em portas livres (8173 e 8174) com pastas temporárias no scratchpad:
> - `web/` com `index.html`;
> - `web2/x.txt`, pasta irmã com o mesmo prefixo;
> - `fora.txt`, na pasta pai.
>
> Usei `curl.exe --path-as-is`. Os processos que iniciei foram encerrados e as pastas temporárias, apagadas.

### Veredito final do Módulo 0

**APROVADO COM RESSALVAS.** As correções obrigatórias antes da tag `m-0` (M-01 e M-04) estão feitas, e o path traversal do M-03 está resolvido, o que confirmei com o servidor rodando. **Nenhuma pendência bloqueia o início do Módulo 1.** Uma ressalva bloqueia o **primeiro push**: M-02, o e-mail dos commits, que depende de decisão do usuário.

### Status dos achados

| Achado | Status | Evidência |
|---|---|---|
| M-01 ROADMAP × ADR-013 | **RESOLVIDO** | `ROADMAP.md:24`: o 8a depende de "0 + gatilho do ADR-013". `ROADMAP.md:80`: critério 7 marcado como adiado, com substituição prevista. As notas das linhas 54/69 sobre o Docker continuam sem menção ao adiamento, o que é cosmético |
| M-02 E-mail nos commits | **PENDENTE (usuário)** | O novo commit `43fbd61` também usa o Gmail pessoal. Agora são **5** commits a reescrever. **Bloqueia o 1º push**, não o M1 |
| M-03 Traversal no `serve-web` | **RESOLVIDO** | Resultados na tabela abaixo |
| M-04 Docker no `ENVIRONMENT` | **RESOLVIDO** | `ENVIRONMENT.md:22`: 4.103.0, instalado e não funcional (ADR-013) |
| M-05 Versões e hashes fixados | **ADIADO (aceitável)** | Programado para o início do M1, antes de qualquer reinstalação. Não afeta o ambiente já verificado |
| M-06 DISM/SFC | **PENDENTE (usuário)** | Ação com admin recomendada. Não bloqueia o M1, porque Godot, ADB e Web funcionam |
| B-04 Exit do configure-godot | **RESOLVIDO** | `configure-godot.ps1:125-128`: `exit 1` se algum export falhar |
| B-07 Bind 127.0.0.1 | **PARCIAL** | Ver R0-B1 |
| B-01/02/03/05/06/08 | **BACKLOG (aceitável)** | Previstos para o M1, que recria o projeto e os presets |

**Teste do M-03 (servidor rodando, porta 8173):**

| Requisição | Resultado | Quem barrou |
|---|---|---|
| `/` e `/index.html` | 200 | — |
| `/../web2/x.txt`, `/%2e%2e/web2/x.txt`, `/..%2ffora.txt`, `/%2e%2e%5cfora.txt`, `/..%5cweb2%5cx.txt`, `/%2e%2e%2f%2e%2e%2ffora.txt` | 403 | http.sys |
| `/C:%5cWindows%5cwin.ini` | 404 | Nova checagem do script |
| `/....//fora.txt` | 404 | Script |
| `/index.html::$DATA` | 404 | Script (ADS) |

Nenhum conteúdo de pasta irmã ou da pasta pai foi servido. Isso confirma a tabela do Desenvolvedor.

### Novos achados (re-auditoria)

#### R0-B1 — BAIXO: o prefixo `localhost` ainda aceita conexões pelo IP da rede
- **Onde:** `tools/serve-web.ps1:20`.
- **Evidência:** com o servidor na porta 8174, uma requisição ao **IP de rede da máquina** com o cabeçalho `Host: localhost` respondeu **200**. Com outros `Host`, respondeu 400. O prefixo `localhost` do http.sys roteia pelo cabeçalho Host e não restringe a interface. Na prática, a exposição na rede local depende do Firewall do Windows (o teste foi feito da própria máquina, então não passou pelo firewall). O conteúdo servido é apenas o export de teste.
- **Correção:** remover a linha 20 e manter apenas `http://127.0.0.1:$Port/`, que respondeu 400 a qualquer acesso pelo IP de rede. Atualizar também os comentários das linhas 1 e 3. Fazer no M1.

#### R0-B2 — BAIXO: uma única requisição derruba o servidor
- **Onde:** `tools/serve-web.ps1:32`.
- **Evidência:** `GET /a%3Cb` (caractere `<`, inválido em caminho) fez o `GetFullPath` lançar "Caracteres inválidos no caminho". Como o script usa `ErrorActionPreference = Stop` e não há `try` no laço, o processo **terminou**, e as requisições seguintes receberam conexão recusada.
- **Impacto:** só no desenvolvimento local, sem risco de dados.
- **Correção:** tratar como inseguro qualquer `rel` com caracteres de `[IO.Path]::GetInvalidPathChars()` ou `[<>|"?*]` e caractere de controle, ou envolver o tratamento de cada requisição em `try/catch` que responda 400 e continue o laço. Fazer no M1.

### O que bloqueia o quê

| Pendência | Bloqueia o M1? | Bloqueia o 1º push? | Bloqueia o 8a? |
|---|---|---|---|
| M-02 E-mail nos commits | Não | **Sim** (decisão do usuário; reescrever os 5 commits locais) | — |
| M-05 Fixar versões e hashes | Não (fazer no início do M1) | Não | — |
| M-06 DISM/SFC | Não | Não | Só se o usuário escolher a opção 1 do ADR-013 |
| Gatilho do ADR-013 | Não | Não | **Sim** |
| R0-B1, R0-B2 e BAIXOS de backlog | Não (corrigir durante o M1) | Não | — |

### Correções após a re-auditoria — 2026-12-22

| Achado | Situação | Evidência |
|---|---|---|
| R0-B1 | ✅ Corrigido | O prefixo `localhost` foi mantido, porque o painel de preview usa `http://localhost:<porta>`. Em vez de removê-lo, toda conexão com `RemoteEndPoint` que não seja loopback recebe **403**. Teste pelo IP de rede com `Host: localhost`: 403. Por `127.0.0.1` e `localhost`: 200. |
| R0-B2 | ✅ Corrigido | Caracteres inválidos (`<>"\|?*` e controles) são recusados antes do `GetFullPath`, e há `try/catch` por requisição. `/a%3Cb`, `/a%22b` e `/a%7Cb` → 404; o processo continua vivo. Traversal (`%2e%2e`, `C:\`, `....//`, `::$DATA`) segue barrado. |

### M-02 — resolvido em 2026-12-22 (aprovado pelo usuário)
- E-mail do repositório (`git config --local`) passou a ser o noreply do GitHub.
- Os 6 commits foram regravados com `git filter-branch --env-filter`, mudando só o e-mail de autor e committer. Datas, mensagens e árvore de arquivos não mudaram (árvore final idêntica à do backup).
- `git log --format='%ae %ce'` não mostra mais nenhum Gmail.
- **Ainda pendente (decisão do usuário):** o Gmail aparece no *conteúdo* dos docs como contato público da política de privacidade (README.md:26, PROJECT_OVERVIEW.md:84, ROADMAP.md:295, SECURITY.md:105, TESTING.md:118). Isso foi definido no planejamento; confirmar antes do 1º push.
- **Atualização 2026-12-22:** o contato público passou a ser `suportealgoritmia@gmail.com` (conta só do jogo) nos 5 documentos. O Gmail pessoal ainda existe no *conteúdo* de versões antigas desses arquivos no histórico; removê-lo exige regravar o histórico com aprovação do usuário antes do 1º push.
- **Decisão do usuário (2026-12-22):** manter o histórico como está. O Gmail pessoal continua apenas no conteúdo de versões antigas (4 commits). Risco aceito pelo usuário; pendência encerrada.
