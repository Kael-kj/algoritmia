# Modulo 0 - configura o editor Godot 4.8 para exportar Android (sem Gradle) e Web,
# e valida com um projeto de teste descartavel em C:\Tools\godot-probe.
# Pre-requisito: tools\setup-env.ps1 ja executado.

$ErrorActionPreference = 'Stop'

$Godot   = 'C:\Tools\Godot\Godot_v4.8-stable_win64_console.exe'
if (-not (Test-Path $Godot)) { $Godot = 'C:\Tools\Godot\Godot_v4.8-stable_win64.exe' }
$Jdk     = 'C:/Tools/jdk-17'
$Sdk     = (Join-Path $env:LOCALAPPDATA 'Android\Sdk') -replace '\\', '/'
$Probe   = 'C:\Tools\godot-probe'
$Out     = Join-Path $Probe 'build'
$Settings = Join-Path $env:APPDATA 'Godot\editor_settings-4.8.tres'

function Write-NoBom([string]$Path, $Text) {
    if ($Text -is [array]) { $Text = ($Text -join "`n") + "`n" }
    [IO.File]::WriteAllText($Path, $Text, (New-Object Text.UTF8Encoding $false))
}

function Invoke-Godot([string[]]$GodotArgs) {
    $ErrorActionPreference = 'Continue'
    & $Godot @GodotArgs 2>&1 | ForEach-Object { Write-Host "$_" }
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    return $code
}

# --- Projeto de teste ---
New-Item -ItemType Directory -Force $Probe, $Out, (Join-Path $Out 'web') | Out-Null
Write-NoBom (Join-Path $Out '.gdignore') ''   # impede o Godot de importar os arquivos exportados
Write-NoBom (Join-Path $Probe 'project.godot') @'
config_version=5

[application]
config/name="Probe"
run/main_scene="res://main.tscn"
config/features=PackedStringArray("4.8")

[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
'@
Write-NoBom (Join-Path $Probe 'main.tscn') @'
[gd_scene format=3]

[node name="Main" type="Node2D"]

[node name="Label" type="Label" parent="."]
offset_left = 40.0
offset_top = 40.0
offset_right = 600.0
offset_bottom = 120.0
theme_override_font_sizes/font_size = 48
text = "Godot 4.8 OK"
'@
Write-NoBom (Join-Path $Probe 'export_presets.cfg') @'
[preset.0]

name="Android"
platform="Android"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="build/probe.apk"

[preset.0.options]

gradle_build/use_gradle_build=false
architectures/armeabi-v7a=false
architectures/arm64-v8a=true
architectures/x86=false
architectures/x86_64=false
package/unique_name="dev.probe.godot"
package/name="Probe"

[preset.1]

name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="build/web/index.html"

[preset.1.options]

variant/thread_support=false
progressive_web_app/enabled=true
'@

# --- Gera editor_settings na primeira execucao ---
if (-not (Test-Path $Settings)) {
    Write-Host 'Gerando configuracoes do editor...'
    $null = Invoke-Godot @('--headless', '--editor', '--quit', '--path', $Probe)
}
if (-not (Test-Path $Settings)) { throw "Arquivo de configuracoes do editor nao foi criado: $Settings" }

# --- Ajusta caminhos Java/Android ---
$lines = Get-Content $Settings | Where-Object { $_ -notmatch '^export/android/(java_sdk_path|android_sdk_path) = ' }
$idx = [array]::IndexOf($lines, '[resource]')
if ($idx -lt 0) { throw 'Secao [resource] nao encontrada em editor_settings' }
$new = @($lines[0..$idx]) + @(
    "export/android/java_sdk_path = `"$Jdk`"",
    "export/android/android_sdk_path = `"$Sdk`""
) + @($lines[($idx + 1)..($lines.Count - 1)])
Write-NoBom $Settings $new
Write-Host "Editor Settings: java_sdk_path=$Jdk  android_sdk_path=$Sdk"

# Reabre o editor para gerar a debug keystore com o JDK configurado
$null = Invoke-Godot @('--headless', '--editor', '--quit', '--path', $Probe)
Get-Content $Settings | Where-Object { $_ -match '^export/android/' } | ForEach-Object { "  $_" }

# --- Exporta ---
Write-Host "`n=== Export Android (debug, sem Gradle) ==="
$a = Invoke-Godot @('--headless', '--path', $Probe, '--export-debug', 'Android', (Join-Path $Out 'probe.apk'))
Write-Host "ANDROID_EXIT=$a"
Write-Host "`n=== Export Web (single-thread + PWA) ==="
$w = Invoke-Godot @('--headless', '--path', $Probe, '--export-debug', 'Web', (Join-Path $Out 'web\index.html'))
Write-Host "WEB_EXIT=$w"

Get-ChildItem $Out -Recurse -File | ForEach-Object { '{0,10:N0}  {1}' -f $_.Length, $_.FullName.Substring($Out.Length + 1) }
if ($a -ne 0 -or $w -ne 0) {
    Write-Host "FALHA: export Android=$a, Web=$w"
    exit 1
}
Write-Host 'CONFIGURE_GODOT_CONCLUIDO'
