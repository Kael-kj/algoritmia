# Modulo 0 - instala as ferramentas portateis do projeto (sem admin).
# Tudo e baixado de fontes oficiais e verificado por checksum antes de extrair.
#   Godot 4.8 + export templates -> C:\Tools\Godot e %APPDATA%\Godot\export_templates\4.8.stable
#   Temurin JDK 17 (so para o Godot) -> C:\Tools\jdk-17
#   Android cmdline-tools           -> %LOCALAPPDATA%\Android\Sdk\cmdline-tools\latest
#   Supabase CLI                    -> C:\Tools\supabase (adicionado ao PATH do usuario)
# Reexecutar e seguro: etapas ja concluidas sao puladas.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$Tools    = 'C:\Tools'
$Cache    = Join-Path $Tools '_downloads'
$Sdk      = Join-Path $env:LOCALAPPDATA 'Android\Sdk'
$GodotVer = '4.8-stable'
$GodotRel = "https://github.com/godotengine/godot/releases/download/$GodotVer"
$SupaVer  = '3.7.0'
$JdkTag   = 'jdk-17.0.21.1+2'
$JdkFile  = 'OpenJDK17U-jdk_x64_windows_hotspot_17.0.21.1_2.zip'
$CltFile  = 'commandlinetools-win-17093898_latest.zip'

# Versoes e hashes FIXOS (auditoria M0, M-05). Conferidos contra as listas oficiais
# (SHA512-SUMS.txt do Godot, API Adoptium, repository2-3.xml do Google, checksums.txt
# do Supabase) na instalacao de 2026-12-21. Para atualizar uma ferramenta, troque a
# versao E o hash aqui, num commit proprio, e registre em docs/ENVIRONMENT.md.
$Pinned = @{
    "Godot_v${GodotVer}_win64.exe.zip"           = 'SHA512:77434F7784AF1CDEC189904028A8BA1FE491C101D95EED480F9FE09D960EB33C06BD1115B03F5AD70A644315973B869296EB1CC9B8BE45940B0ACCE4A0DD9B7A'
    "Godot_v${GodotVer}_export_templates.tpz"    = 'SHA512:1A9F118018565249D83751C9278940B08C1C00BF5C02951A55741A122CEFED497FE7178832EC3818B3887F7ADAB03B0E4F07B0526080325292D2A08679F7E307'
    $JdkFile                                     = 'SHA256:EAFBA0944F777ABDC74D5AAD16049C9B5A1275B6CE99E2939BA9F7F3E6F08C87'
    $CltFile                                     = 'SHA1:967EC3B35648FEC8BB5720E2745B04073767A1CE'
    "supabase_${SupaVer}_windows_amd64.zip"      = 'SHA256:5F3BB0B416EF19AC8A8EB29B7DAE003CF2CF71C5636689D209D56D6690C59621'
}

if ([string]::IsNullOrWhiteSpace($env:LOCALAPPDATA) -or [string]::IsNullOrWhiteSpace($env:APPDATA)) {
    throw 'LOCALAPPDATA/APPDATA nao definidos; rode em uma sessao normal do usuario.'
}
New-Item -ItemType Directory -Force $Tools, $Cache | Out-Null

function Get-Pinned([string]$Url, [string]$File) {
    $algo, $hash = $Pinned[$File] -split ':', 2
    return Get-Verified $Url $File $algo $hash
}

function Get-Verified([string]$Url, [string]$File, [string]$Algo, [string]$Expected) {
    if ([string]::IsNullOrWhiteSpace($Expected)) { throw "Checksum esperado vazio para $File" }
    $path = Join-Path $Cache $File
    if (-not (Test-Path $path)) {
        Write-Host "Baixando $File ..."
        Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile "$path.part"
        Move-Item "$path.part" $path
    }
    $actual = (Get-FileHash -Algorithm $Algo $path).Hash
    if ($actual -ne $Expected.ToUpper()) {
        Remove-Item $path
        throw "Checksum invalido para $File (esperado $Expected, obtido $actual). Arquivo removido."
    }
    Write-Host "OK  $File ($Algo verificado)"
    return $path
}

# --- Godot 4.8 ---

$godotDir = Join-Path $Tools 'Godot'
$godotExe = Join-Path $godotDir "Godot_v${GodotVer}_win64.exe"
if (-not (Test-Path $godotExe)) {
    $n = "Godot_v${GodotVer}_win64.exe.zip"
    $zip = Get-Pinned "$GodotRel/$n" $n
    Expand-Archive $zip $godotDir -Force
}

$tplDir = Join-Path $env:APPDATA 'Godot\export_templates\4.8.stable'
if (-not (Test-Path (Join-Path $tplDir 'version.txt'))) {
    $n = "Godot_v${GodotVer}_export_templates.tpz"
    $tpz = Get-Pinned "$GodotRel/$n" $n
    $tmp = Join-Path $Cache 'tpl_extract'
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
    Copy-Item $tpz "$tpz.zip"
    Expand-Archive "$tpz.zip" $tmp -Force
    Remove-Item "$tpz.zip"
    New-Item -ItemType Directory -Force $tplDir | Out-Null
    Copy-Item (Join-Path $tmp 'templates\*') $tplDir -Recurse -Force
    Remove-Item $tmp -Recurse -Force
}

# --- Temurin JDK 17 ---
$jdkDir = Join-Path $Tools 'jdk-17'
if (-not (Test-Path (Join-Path $jdkDir 'bin\java.exe'))) {
    $url = "https://github.com/adoptium/temurin17-binaries/releases/download/$([uri]::EscapeDataString($JdkTag))/$JdkFile"
    $zip = Get-Pinned $url $JdkFile
    $tmp = Join-Path $Cache 'jdk_extract'
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
    Expand-Archive $zip $tmp -Force
    Move-Item (Get-ChildItem $tmp -Directory | Select-Object -First 1).FullName $jdkDir
    Remove-Item $tmp -Recurse -Force
}

# --- Android cmdline-tools (versao fixa) ---
$cltDir = Join-Path $Sdk 'cmdline-tools\latest'
if (-not (Test-Path (Join-Path $cltDir 'bin\sdkmanager.bat'))) {
    $zip = Get-Pinned "https://dl.google.com/android/repository/$CltFile" $CltFile
    $tmp = Join-Path $Cache 'clt_extract'
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
    Expand-Archive $zip $tmp -Force
    New-Item -ItemType Directory -Force (Split-Path $cltDir) | Out-Null
    Move-Item (Join-Path $tmp 'cmdline-tools') $cltDir
    Remove-Item $tmp -Recurse -Force
}

# --- Pacotes do SDK exigidos pelo Godot 4.8 (sem coleta de metricas) ---
$android = Join-Path $cltDir 'bin\android.exe'
foreach ($pkgName in @('build-tools;36.1.0', 'platforms;android-36')) {
    $dir = Join-Path $Sdk ($pkgName -replace ';', '\')
    if (-not (Test-Path $dir)) {
        Write-Host "Instalando $pkgName ..."
        & $android --no-metrics sdk install $pkgName
        if ($LASTEXITCODE -ne 0) { throw "Falha ao instalar $pkgName" }
    }
}

# --- Supabase CLI ---
$supaDir = Join-Path $Tools 'supabase'
if (-not (Test-Path (Join-Path $supaDir 'supabase.exe'))) {
    $rel = "https://github.com/supabase/cli/releases/download/v$SupaVer"
    $n = "supabase_${SupaVer}_windows_amd64.zip"
    $zip = Get-Pinned "$rel/$n" $n
    Expand-Archive $zip $supaDir -Force
}
# Telemetria do Supabase CLI desligada (auditoria M0, baixo)
cmd /c "`"$(Join-Path $supaDir 'supabase.exe')`" telemetry disable >nul 2>&1" | Out-Null

$userPath = [string][Environment]::GetEnvironmentVariable('Path', 'User')
foreach ($p in @($supaDir, (Join-Path $cltDir 'bin'))) {
    if (($userPath -split ';') -notcontains $p) { $userPath = (($userPath.TrimEnd(';'), $p) | Where-Object { $_ }) -join ';' }
}
[Environment]::SetEnvironmentVariable('Path', $userPath, 'User')

Write-Host ''
Write-Host '=== Versoes instaladas ==='
$ErrorActionPreference = 'Continue'
cmd /c "`"$(Join-Path $jdkDir 'bin\java.exe')`" -version 2>&1" | Select-Object -First 1
& $godotExe --version
& (Join-Path $supaDir 'supabase.exe') --version
Get-ChildItem $tplDir -Name | Measure-Object | ForEach-Object { "export templates: $($_.Count) arquivos em $tplDir" }
Test-Path (Join-Path $cltDir 'bin\sdkmanager.bat') | ForEach-Object { "cmdline-tools: $_" }
Write-Host 'MODULO0_SETUP_CONCLUIDO'
