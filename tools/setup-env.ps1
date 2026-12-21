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

New-Item -ItemType Directory -Force $Tools, $Cache | Out-Null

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
function Get-SumsFile([string]$Url) {
    $f = Join-Path $Cache ([guid]::NewGuid().ToString() + '.txt')
    Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $f
    $lines = Get-Content $f | ForEach-Object { $_.Trim() } | Where-Object { $_ }
    Remove-Item $f
    return $lines
}
function Find-Sum($lines, [string]$name) {
    $line = $lines | Where-Object { ($_ -split '\s+')[-1].TrimStart('*') -eq $name } | Select-Object -First 1
    if (-not $line) { throw "Checksum nao encontrado para $name" }
    return ($line -split '\s+')[0]
}
$sums = Get-SumsFile "$GodotRel/SHA512-SUMS.txt"
function Get-GodotSum([string]$name) { Find-Sum $sums $name }

$godotDir = Join-Path $Tools 'Godot'
$godotExe = Join-Path $godotDir "Godot_v${GodotVer}_win64.exe"
if (-not (Test-Path $godotExe)) {
    $n = "Godot_v${GodotVer}_win64.exe.zip"
    $zip = Get-Verified "$GodotRel/$n" $n 'SHA512' (Get-GodotSum $n)
    Expand-Archive $zip $godotDir -Force
}

$tplDir = Join-Path $env:APPDATA 'Godot\export_templates\4.8.stable'
if (-not (Test-Path (Join-Path $tplDir 'version.txt'))) {
    $n = "Godot_v${GodotVer}_export_templates.tpz"
    $tpz = Get-Verified "$GodotRel/$n" $n 'SHA512' (Get-GodotSum $n)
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
    $meta = (Invoke-RestMethod 'https://api.adoptium.net/v3/assets/latest/17/hotspot?architecture=x64&image_type=jdk&os=windows&vendor=eclipse')[0].binary.package
    $zip = Get-Verified $meta.link $meta.name 'SHA256' $meta.checksum
    $tmp = Join-Path $Cache 'jdk_extract'
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
    Expand-Archive $zip $tmp -Force
    Move-Item (Get-ChildItem $tmp -Directory | Select-Object -First 1).FullName $jdkDir
    Remove-Item $tmp -Recurse -Force
}

# --- Android cmdline-tools (latest) ---
$cltDir = Join-Path $Sdk 'cmdline-tools\latest'
if (-not (Test-Path (Join-Path $cltDir 'bin\sdkmanager.bat'))) {
    [xml]$repo = (Invoke-WebRequest -UseBasicParsing 'https://dl.google.com/android/repository/repository2-3.xml').Content
    $pkg = $repo.SelectNodes("//remotePackage[@path='cmdline-tools;latest']") | Where-Object { $_.channelRef.ref -eq 'channel-0' } | Select-Object -First 1
    $arc = $pkg.archives.archive | Where-Object { $_.'host-os' -eq 'windows' }
    $file = $arc.complete.url
    $zip = Get-Verified "https://dl.google.com/android/repository/$file" $file 'SHA1' $arc.complete.checksum.'#text'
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
    $zip = Get-Verified "$rel/$n" $n 'SHA256' (Find-Sum (Get-SumsFile "$rel/checksums.txt") $n)
    Expand-Archive $zip $supaDir -Force
}

$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
foreach ($p in @($supaDir, (Join-Path $cltDir 'bin'))) {
    if (($userPath -split ';') -notcontains $p) { $userPath = $userPath.TrimEnd(';') + ';' + $p }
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
