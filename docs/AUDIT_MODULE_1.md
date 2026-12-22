# Auditoria do Módulo 1 — Esqueleto + spike de plataformas

> Auditor: Agente 3 (QA) · Data: 2026-12-22 · Escopo: `git log 8e180a8..HEAD` (`2ed8130` … `0ea8baf`).
> Método:
> - leitura integral do código, das ferramentas, dos workflows e dos docs do escopo;
> - `git grep` em busca de dados pessoais;
> - build local `tools/build-game.ps1 -SkipAndroid`, que importou, checou a sintaxe, passou no GUT (**7 testes, 11 asserts**) e exportou para Web (`BUILD_GAME_OK`);
> - inspeção do `index.pck` exportado;
> - `gh run list`: 3 execuções do `ci` e 2 do `deploy-web`, todas `success`.
>
> Nada foi editado além deste arquivo. Nenhum workflow foi disparado. O build só escreveu em `game/build/`, que é ignorado pelo Git. `git status` limpo.

## Veredito

**APROVADO COM RESSALVAS.**

A parte técnica está sólida:
- projeto limpo;
- testes no CI;
- build que reprova erro de script mesmo com exit 0;
- GUT e testes fora dos exports (verificado no `.pck`);
- workflows com permissões mínimas e sem injeção;
- versões e hashes fixos (M-05 do M0 resolvido).

A ressalva principal está na **evidência dos aparelhos**: os critérios 1 e 4 do ROADMAP estão **parcialmente atendidos** (FPS do iPhone sem número, versão do iOS não registrada). Não há CRÍTICO nem ALTO.

**Módulo 2: pode começar.** Nenhum achado bloqueia o início. Antes da tag `m-1`, porém, é preciso registrar o FPS numérico do iPhone e a versão do iOS (M1-01). Leva poucos minutos: o spike mostra os dois na tela.

## Critérios do ROADMAP (Módulo 1)

| # | Critério | Avaliação | Comentário |
|---|---|---|---|
| 1 | ≥ 30 FPS em Android e iPhone | **Parcial** | Android: 58–59 FPS, mínimo de 10 s = 58 (medido). iPhone: só o relato "funcionou certinho", sem número, embora o spike exiba "FPS / mín. 10 s" na tela |
| 2 | Áudio no iOS após o toque | **Atendido** | Corrigido em `fac822f`; relato do usuário: "agora os dois estão funcionando". Há efeito colateral: ver M1-02 |
| 3 | Teclado virtual no iOS ou fallback | **Atendido (fraco)** | Relato genérico; não está registrado se abriu o teclado do `LineEdit` ou o `prompt()` de fallback. Aceito, mas registrar qual dos dois |
| 4 | Tamanho do download e versão do iOS | **Parcial** | Tamanho: 32,7 MB / ~9,7 MB com gzip (dentro do RNF-04 ≤ 15 MB). **Versão do iOS ausente** |
| 5 | GUT trivial no CI | **Atendido** | 7/7 local e no CI; falha proposital → exit 1 |
| — | Testes do módulo (Android Chrome/PWA, Safari em aba e na tela de início) | **Incompleto** | Chrome/PWA no Android não testado; som e teclado no APK não confirmados; não está claro se o iPhone foi testado em aba **e** instalado |
| — | Reversão do ADR-001 | Não acionada | Correto, com base nos relatos |

## Achados

### CRÍTICO
Nenhum.

### ALTO
Nenhum.

### MÉDIO

#### M1-01 — Evidência incompleta nos aparelhos (critérios 1 e 4 parciais)
- **Onde:** `docs/RESULTS_MODULE_1.md:9`, `:11`, `:12` e `:18`; `docs/STATUS.md:48-51`.
- **Problema:**
  - Não há FPS numérico do iPhone, que é a plataforma de maior risco (R1).
  - A versão do iOS não foi registrada; o critério 4 a exige explicitamente.
  - O Chrome/PWA no Android, que é o **canal principal** (ADR-005), não foi testado.
  - Som e teclado no APK não foram confirmados.
  - Não está claro se o iPhone foi testado em aba e também instalado na tela de início.
- **Impacto:** a barreira do spike foi decidida com base em relato qualitativo. O Módulo 2 também exige ≥ 30 FPS no iPhone, e sem linha de base não há com o que comparar.
- **Correção:** antes da tag `m-1`, pedir ao usuário:
  - uma captura do spike no iPhone, que mostra FPS, mínimo de 10 s e a linha de user agent com a versão do iOS, em aba e instalado;
  - um teste rápido no Chrome do tablet (abrir a URL, "Instalar app", som e teclado).
  
  Registrar tudo no RESULTS.

#### M1-02 — `audioSession.type = 'playback'` ignora a chave de silencioso e interrompe o áudio de outros apps
- **Onde:** `game/export_presets.cfg:35` (`html/head_include`); `docs/RESULTS_MODULE_1.md:25` diz que o iOS "respeita a chave de silencioso", mas a correção existe justamente para **contornar** isso.
- **Problema:** no WebKit, o tipo `playback` faz a página tocar com o iPhone no silencioso e, como é uma categoria não misturável, **pausa a música** de outros apps ao tocar. A primeira falha de áudio relatada pode ter sido só a chave de silencioso ligada.
- **Impacto:** experiência ruim em sala de aula (som alto em celular silenciado) e interrupção do áudio pessoal do aluno. É uma decisão de produto tomada implicitamente no código.
- **Correção:**
  - Registrar como decisão (ADR curto) com o usuário.
  - Recomendação: tipo `ambient` (respeita o silencioso e mistura com outros apps), ou `auto`, com aviso no jogo "o som segue a chave de silencioso do iPhone".
  - Se o usuário preferir `playback`, transformar em opção nas Configurações (RF-60) e corrigir o texto da linha 25 do RESULTS.

#### M1-03 — Repositório público sem arquivo de licença
- **Onde:** raiz do repositório (não há `LICENSE`); `game/assets/LICENSES.md:11` diz que o `icon.svg` tem a "mesma [licença] do repositório", que não existe.
- **Problema:** sem licença, o código e o conteúdo ficam com "todos os direitos reservados", e a referência no `LICENSES.md` aponta para o vazio. O conteúdo didático, escrito pela equipe, e o código podem precisar de licenças diferentes.
- **Impacto:** situação jurídica ambígua para colaboradores e para reuso, inclusive por professores.
- **Correção:** decisão do usuário. Ex.: MIT para o código e CC BY 4.0 (ou CC BY-NC 4.0) para o conteúdo de `content/` e os textos; ou manter "todos os direitos reservados" explicitamente. Criar o `LICENSE` e ajustar o `LICENSES.md:11`. Os pacotes CC0 da Kenney e o MIT do GUT são compatíveis com qualquer escolha.

### BAIXO

- **M1-B1 — Actions fixadas por tag e Dependabot ausente.** Em `.github/workflows/ci.yml:27` e `deploy-web.yml:28`, `:32`, `:68` e `:83`, `actions/*@v3/@v4` são tags mutáveis. Mesmo sendo actions oficiais, a SECURITY §9 promete "versões fixadas" e "Dependabot". Fixar por SHA completo (com comentário `# v4.x.y`) e criar `.github/dependabot.yml` com `package-ecosystem: github-actions`. Confirmar no repositório se *secret scanning / push protection* estão ativos.
- **M1-B2 — Templates em cache não são reverificados.** Em `deploy-web.yml:30-56`, quando há acerto de cache, os templates são copiados **sem** checagem de hash, e a chave do cache (`godot-web-templates-4.8-stable`) não inclui `TEMPLATES_SHA512`. O risco de envenenamento é baixo, porque só workflows da `main` gravam esse cache, mas a cadeia de integridade do artefato publicado fica com uma lacuna. Correção: incluir o hash na chave e gravar/verificar um `sha256sum` dos arquivos extraídos depois de restaurar o cache.
- **M1-B3 — Deploy manual a partir de qualquer branch.** O `workflow_dispatch` do `deploy-web.yml:7` permite publicar uma branch não revisada. Restringir o ambiente `github-pages` (Settings → Environments) a `main` e às tags `v*`, ou adicionar `if: github.ref == 'refs/heads/main' || startsWith(github.ref, 'refs/tags/v')` no job.
- **M1-B4 — Robustez do `head_include`.** Em `export_presets.cfg:35`:
  - os listeners de `touchend/click/keydown` nunca são removidos, e cada toque cria um buffer silencioso;
  - o array `__algoAudio` mantém referências a todos os contextos;
  - `c.resume()` sem `.catch()` gera rejeição não tratada.
  
  Remover os listeners quando todos os contextos estiverem `running`, tratar a promise e, no M13, mover o script para um arquivo versionado (`web/audio-unlock.js`) com teste manual no checklist. Segurança: o script é estático, não usa entrada externa nem fontes de terceiros, e sobrepõe o construtor preservando o `prototype` (o `instanceof` continua funcionando). **Não encontrei risco de XSS.**
- **M1-B5 — Package id provisório `dev.algoritmia.game`** (`export_presets.cfg:18`). O prefixo reverso-DNS pressupõe o domínio `algoritmia.dev`, que o projeto não possui; isso pode colidir no registro de pacote da verificação Android (2027). Trocar depois equivale a um app novo (outro armazenamento). Como o APK só existe para desenvolvimento, o impacto hoje é baixo. Sugestão: decidir antes de qualquer distribuição um id num namespace controlado, como `io.github.kael_kj.algoritmia`, já que o projeto controla `kael-kj.github.io`.
- **M1-B6 — Dados pessoais e de máquina nos docs (backlog B-01 do M0, prometido para o M1 e não feito).** `docs/ENVIRONMENT.md:35` tem `C:/Users/Usuario/...`; `docs/ENVIRONMENT.md:60` e `docs/RESULTS_MODULE_1.md:9` trazem o modelo do tablet. Não há serial, IP, Gmail nem token nos arquivos novos (`git grep`). README e STATUS usam o contato do projeto. Trocar por `%LOCALAPPDATA%` e por "tablet Android 16, arm64".
- **M1-B7 — Pendências restantes do M0.** `docs/ENVIRONMENT.md:18` ainda diz "via `sdkmanager`" (B-03). Já foram resolvidos: B-02 (telemetria no script, `setup-env.ps1`), B-05 (ícone), B-06 (PATH), B-07/R0-B1 (checagem `IsLoopback`), B-08 (`launch.json` relativo), R0-B2 (caracteres inválidos) e M-05 (hashes fixos).
- **M1-B8 — Build local Web em debug × Pages em release.** `tools/build-game.ps1:57` usa `--export-debug` para Web, e `deploy-web.yml:65` usa `--export-release`. As medições de tamanho e desempenho do RESULTS precisam indicar qual variante foi medida. Sugestão: o build local exportar release para Web por padrão.
- **M1-B9 — Informativo: referência ao plugin no export.** `project.godot:27` mantém `editor_plugins/enabled = res://addons/gut/plugin.cfg`, e essa string aparece no `index.pck`. É inofensiva, porque plugins de editor não carregam em exports, e confirma que **nenhum arquivo** de `addons/gut`, `tests/` ou `.gutconfig.json` foi empacotado.

## Verificações específicas pedidas

| Tema | Resultado |
|---|---|
| Exclusão de `addons/gut` e `tests` dos exports | ✅ `exclude_filter` nos dois presets (`export_presets.cfg:8`, `:28`). No `index.pck` (40.536 bytes): 0 ocorrências de `tests/unit`, `test_joystick`, `GutTest` e `.gutconfig`; 1 de `addons/gut`, que é só a configuração do projeto (M1-B9) |
| Licença do GUT | ✅ MIT, tag `v9.7.1`, commit e SHA-256 registrados (`LICENSES.md:10`); `addons/gut/LICENSE.md` presente |
| Assets Kenney | ✅ CC0, origem, data e SHA-256 do zip registrados; `License.txt` ao lado dos arquivos |
| Workflows: permissões | ✅ `contents: read` no topo; `pages: write` e `id-token: write` só no job `deploy` |
| Workflows: injeção | ✅ Nenhum `github.event.*` interpolado em `run:`. A única interpolação em script é `steps.tpl.outputs.cache-hit`, que não é controlada por terceiros |
| Workflows: PRs de fork | ✅ O `ci.yml` roda com token somente leitura e sem segredos; não há `pull_request_target` |
| Workflows: supply chain | Godot e templates verificados por SHA-512 fixo ✅; actions por tag e cache sem reverificação (M1-B1, M1-B2) |
| `.github` no repositório público | ✅ Adequado: nenhum segredo, nada sensível. Falta `dependabot.yml` (M1-B1) |
| Caminhos e dados pessoais | Arquivos novos limpos. Pendências antigas no `ENVIRONMENT.md` e o modelo do tablet no RESULTS (M1-B6). Todos os commits do escopo usam o e-mail noreply |
| Package id | Provisório; ver M1-B5 |
| Reprodutibilidade | ✅ `setup-env.ps1` com versões e hashes fixos; GUT vendorizado com commit/hash; CI com Godot fixado; `build-game.ps1` reproduziu o resultado localmente. Ressalvas: M1-B2 e M1-B8 |
| ADR-005 item 4 (conta pessoal) | ✅ Agora reflete a autorização do usuário, com a regra "nenhum outro site Pages nesta conta" e a migração opcional até o M13. A contradição R-M3 da re-auditoria do planejamento está resolvida |
| Código do jogo | ✅ `JoystickMath` puro e testado; `TouchJoystick` solta o toque ao perder o foco; os `JavaScriptBridge.eval` usam só strings constantes (sem injeção); o FPS e o user agent exibidos no spike permitem coletar a evidência que falta (M1-01) |

## O que bloqueia o quê

| Pendência | Bloqueia o início do M2? | Bloqueia a tag `m-1`? |
|---|---|---|
| M1-01 FPS do iPhone + versão do iOS (+ Chrome Android) | Não | **Sim** (critérios 1 e 4) |
| M1-02 Decisão sobre `playback` × `ambient` | Não | Não; decidir até o M13, ou antes, se o usuário preferir |
| M1-03 Licença do repositório | Não | Não; decisão do usuário, recomendada antes de aceitar contribuições externas |
| M1-B1 a M1-B9 | Não | Não; tratar no M2 ou conforme indicado |

---

## Correções do Desenvolvedor — 2026-12-22

| Achado | Situação | O que foi feito |
|---|---|---|
| M1-01 | ⏳ Usuário | Faltam FPS numérico e versão do iOS (o spike mostra os dois), som e teclado no APK, e o Chrome/PWA no Android. Bloqueia só a tag `m-1`. |
| M1-02 | ✅ Decidido (ADR-014): `ambient` | `playback` (toca no silencioso, pausa outros apps) × `ambient` (respeita o silencioso) × opção nas Configurações. RESULTS:25 corrigido: não se sabe se a 1ª falha era só a chave de silencioso. |
| M1-03 | ✅ Decidido (ADR-014): MIT + CC BY 4.0 | Escolher a licença do repositório público (código, docs e arte própria). |
| B: templates do cache | ✅ | `deploy-web.yml` confere o SHA-256 de `web_nothreads_debug.zip` e `web_nothreads_release.zip` em toda execução, inclusive depois do cache. |
| B: deploy de qualquer branch | ✅ | Job `build` só roda em `refs/heads/main` ou em tag `v*`. |
| B: actions por tag / sem Dependabot | ✅ parcial | `.github/dependabot.yml` (github-actions, mensal). A fixação por SHA fica para o Módulo 13. |
| B: "via sdkmanager" | ✅ | ENVIRONMENT.md:18 corrigido. |
| B: package id | ⏳ Módulo 14 | Trocar `dev.algoritmia.game` antes de qualquer distribuição. |
| Demais B | ⏳ Backlog | Listeners de áudio sem limpeza (inofensivo no spike), build local em debug × release no Pages, plugin GUT no `project.godot`, caminho pessoal e modelo do tablet nos docs do M0. |
