# Ambiente de desenvolvimento (Módulo 0)

Registro das versões exatas e dos caminhos usados nesta máquina (Windows 11, 2026-12-21).
Para recriar o ambiente: `tools/setup-env.ps1` e depois `tools/configure-godot.ps1` (ver "Como reproduzir").

## Ferramentas

| Ferramenta | Versão | Caminho | Como foi instalada |
|---|---|---|---|
| Git | 2.56.1 | sistema | já existia |
| Android Studio | 2026.2.3 (Rabbit 3) | `C:\Program Files\Android\Android Studio` | winget `Google.AndroidStudio` |
| JBR (Java do Android Studio) | OpenJDK 25.0.4 | `C:\Program Files\Android\Android Studio\jbr` | junto com o Android Studio; é o `JAVA_HOME` |
| **Godot** | **4.8.stable.official.6b1d9928d** | `C:\Tools\Godot\` | zip oficial (GitHub), SHA-512 verificado |
| Export templates | 4.8.stable (36 arquivos) | `%APPDATA%\Godot\export_templates\4.8.stable` | `.tpz` oficial, SHA-512 verificado |
| **Temurin JDK 17** | 17.0.21.1+2 | `C:\Tools\jdk-17` | zip oficial (Adoptium), SHA-256 verificado; **usado só pelo Godot** |
| Android SDK | — | `%LOCALAPPDATA%\Android\Sdk` | assistente do Android Studio (Standard) |
| └ platform-tools (adb) | 37.0.3 | `Sdk\platform-tools` | |
| └ build-tools | 36.0.0 e **36.1.0** (exigida pelo Godot 4.8) | `Sdk\build-tools` | 36.1.0 via `android.exe --no-metrics sdk install` |
| └ platforms | android-36 (exigida pelo Godot 4.8) e android-37.0 | `Sdk\platforms` | android-36 via `android sdk install` |
| └ cmdline-tools | 24.0 (`commandlinetools-win-17093898`) | `Sdk\cmdline-tools\latest` | zip oficial, SHA-1 fixo no script |
| **Supabase CLI** | 3.7.0 | `C:\Tools\supabase` | zip oficial (GitHub), SHA-256 verificado; telemetria **desativada** |
| Docker Desktop | 4.103.0 | instalação padrão (winget) | instalado, mas **não funcional**: recursos de virtualização do Windows pendentes (ADR-013) |

Sem NDK e sem CMake: o export Android é feito **sem Gradle** (ADR em DECISIONS.md).

## Variáveis de ambiente (usuário)

- `JAVA_HOME` = `C:\Program Files\Android\Android Studio\jbr` (JBR 25; o Godot não usa esta variável)
- `ANDROID_HOME` = `%LOCALAPPDATA%\Android\Sdk`
- `Path` += `...\jbr\bin`, `Sdk\platform-tools`, `Sdk\cmdline-tools\latest\bin`, `C:\Tools\supabase`

## Configuração do editor Godot (`%APPDATA%\Godot\editor_settings-4.8.tres`)

- `export/android/java_sdk_path` = `C:/Tools/jdk-17`
- `export/android/android_sdk_path` = `C:/Users/Usuario/AppData/Local/Android/Sdk`
- `export/android/debug_keystore` = `%APPDATA%\Godot\keystores\debug.keystore` (gerada automaticamente pelo Godot; senha padrão pública `android`, **só para debug**; nunca usar em release)

## Requisitos de projeto descobertos no Módulo 0

Estes ajustes precisam constar no `project.godot` / `export_presets.cfg` do jogo (Módulo 1):

- `rendering/textures/vram_compression/import_etc2_astc=true` — obrigatório para exportar Android.
- `application/config/icon` — sem ícone o export funciona, mas emite erro.
- Preset Android: `gradle_build/use_gradle_build=false`, apenas `arm64-v8a`.
- Preset Web: `variant/thread_support=false`, `progressive_web_app/enabled=true`.
- Pasta de saída do export dentro do projeto precisa de um arquivo `.gdignore`.

## Valores padrão do APK (Godot 4.8, sem Gradle)

Medidos com `aapt2 dump badging` no APK de teste: **minSdk 24** (Android 7.0), **targetSdk 36**, compileSdk 36.
APK debug vazio (só arm64): ~27 MB. Export Web vazio: `index.wasm` ~32 MB sem compressão.

## Resultado dos critérios do Módulo 0

| # | Critério | Situação |
|---|---|---|
| 1 | Godot 4.8 abre e tem os templates da mesma versão | ✅ `--version` = 4.8.stable; templates 4.8.stable instalados |
| 2 | Java SDK Path → Temurin 17 | ✅ `java -version` = 17.0.21.1 e configurado no editor |
| 3 | Validação do preset Android sem erros (sem Gradle) | ✅ após instalar build-tools 36.1.0, android-36 e ativar ETC2/ASTC |
| 4 | `adb devices` lista o aparelho | ✅ tablet Samsung Galaxy Tab A9+ (SM-X216B), Android 16 / API 36, arm64-v8a, estado `device` (autorizado) |
| 5 | APK debug instala e abre no aparelho | ✅ `adb install` = Success; app abre e mostra "Godot 4.8 OK" (OpenGL ES 3.2, GPU Adreno 619, renderer Compatibility) — 2026-12-22 |
| 6 | Export Web abre em `localhost` | ✅ "Godot 4.8 OK" renderizado; console: WebGL 2.0, single-threaded, sem cabeçalhos COOP/COEP |
| 7 | Docker + `supabase start` | ⏸️ **adiado (ADR-013)**. Docker Desktop 4.103.0 e WSL 3.0.5 instalados e VT-x ativo, mas a instalação dos recursos Plataforma de Máquina Virtual/WSL/Hyper-V segue pendente: o Windows adia a cada reinício. Também impede o emulador Android. Resolver antes do Módulo 8a. |
| 8 | Este documento | ✅ |

## Observações

- **Android CLI coleta métricas:** desde a cmdline-tools 24, `sdkmanager` delega para a nova `android` CLI, que coleta métricas de uso por padrão. Use sempre `android.exe --no-metrics sdk install '<pacote>'`. Dois comandos rodaram antes de percebermos isso.
- `sdkmanager.bat` chamado pelo PowerShell quebra argumentos com `;`. Use `android.exe` direto ou `cmd /c '... "pacote;versao"'`.
- O instalador MSI do Temurin falha em modo silencioso sem admin (1603); por isso usamos o zip portátil.
- **Conexão USB do aparelho:** o tablet só apareceu para o Windows depois de trocar o cabo/modo USB (a 1ª tentativa não gerou nenhum dispositivo USB). Se `adb devices` vier vazio, confira primeiro se o aparelho aparece no Explorador de Arquivos.
- No PowerShell, `adb exec-out screencap -p > arquivo.png` corrompe o PNG (o `>` reescreve como texto). Use `cmd /c "adb exec-out screencap -p > arquivo.png"`.
- Projeto de teste descartável: `C:\Tools\godot-probe` (fora do repositório).
- Servidor local para testar exports Web: `tools/serve-web.ps1` (o Python não está instalado).

## Como reproduzir

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\setup-env.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\configure-godot.ps1
```

Pré-requisitos: Android Studio instalado com o assistente concluído. Os pacotes `build-tools;36.1.0` e `platforms;android-36` são instalados com `android.exe --no-metrics sdk install`.

## Versões fixas (desde o Módulo 1)
`tools/setup-env.ps1` não consulta mais "latest" nem listas de checksum online: versões e hashes estão fixos na tabela `$Pinned` (auditoria M0, M-05). Atualizar uma ferramenta = trocar versão **e** hash num commit próprio e atualizar esta página.

## GitHub (desde o Módulo 1)
| Item | Valor |
|---|---|
| GitHub CLI | 2.108.0 em `C:\Tools\gh\bin\gh.exe` (zip oficial, SHA-256 verificado contra `gh_2.108.0_checksums.txt`) |
| Login | `gh auth login --web` feito pelo usuário; token no Cofre de Credenciais do Windows; `gh` configurado como credential helper do Git |
| Repositório | https://github.com/Kael-kj/algoritmia (público) |
| Pages | https://kael-kj.github.io/algoritmia/ (fonte: GitHub Actions, `deploy-web.yml`, manual ou tag `v*`) |
| Git local | `core.longpaths=true` (a pasta da sessão tem caminho longo) |
