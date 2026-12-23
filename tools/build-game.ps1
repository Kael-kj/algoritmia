# Importa o projeto game/, roda os testes GUT e exporta Android (APK debug) e Web.
# Falha se QUALQUER etapa imprimir erro de script/ERROR: o Godot sai com codigo 0
# mesmo quando um script nao compila (visto no Modulo 1), entao a saida e verificada.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\build-game.ps1 [-SkipAndroid] [-SkipWeb] [-SkipTests]
param(
    [string]$Godot = 'C:\Tools\Godot\Godot_v4.8-stable_win64_console.exe',
    [switch]$SkipAndroid,
    [switch]$SkipWeb,
    [switch]$SkipTests
)

$ErrorActionPreference = 'Stop'
$Project = (Resolve-Path (Join-Path $PSScriptRoot '..\game')).Path
$Build = Join-Path $Project 'build'
New-Item -ItemType Directory -Force (Join-Path $Build 'web') | Out-Null
$ignore = Join-Path $Build '.gdignore'
if (-not (Test-Path $ignore)) { New-Item -ItemType File $ignore | Out-Null }

# Linhas que reprovam o build. "WARNING" nao reprova, mas e mostrado.
$FailPattern = 'SCRIPT ERROR|Parse Error|^\s*ERROR:|Failed to load script|SCRIPT CHECK FAILED|CONTENT LINT FAILED'
# No GUT, push_error esperado por um teste imprime "ERROR:"; o proprio GUT reprova erros
# inesperados (exit 1), entao ali so procuramos falhas de compilacao.
$GutFailPattern = 'SCRIPT ERROR|Parse Error|Failed to load script'

function Invoke-Step([string]$Name, [string[]]$GodotArgs, [string]$Pattern = $FailPattern) {
    Write-Host "`n=== $Name ==="
    $quoted = ($GodotArgs | ForEach-Object { if ($_ -match '\s') { "`"$_`"" } else { $_ } }) -join ' '
    $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    $out = cmd /c "`"$Godot`" $quoted 2>&1"
    $code = $LASTEXITCODE
    $ErrorActionPreference = $prev
    $errors = @($out | Where-Object { "$_" -match $Pattern })
    $out | Where-Object { "$_" -match 'WARNING' } | ForEach-Object { Write-Host "  aviso: $_" }
    if ($code -ne 0 -or $errors.Count -gt 0) {
        $out | Select-Object -Last 40 | ForEach-Object { Write-Host "  $_" }
        throw "$Name falhou (exit $code, $($errors.Count) linha(s) de erro)."
    }
    Write-Host "OK  $Name"
    return $out
}

Invoke-Step 'Importar projeto' @('--headless', '--editor', '--quit', '--path', $Project) | Out-Null

# A importacao so compila scripts usados por cenas; aqui todo .gd do jogo e carregado
# (com os autoloads ativos) pela cena tests/tools/check_scripts.tscn.
Invoke-Step 'Sintaxe de todos os scripts' @('--headless', '--path', $Project, 'res://tests/tools/check_scripts.tscn') | Out-Null

# Modulo 4: regioes, dialogos, mapas e frases em .gd (docs/CONTENT_GUIDE.md).
Invoke-Step 'Verificador de conteudo' @('--headless', '--path', $Project, 'res://tests/tools/lint_content.tscn') | Out-Null

if (-not $SkipTests) {
    $out = Invoke-Step 'Testes GUT' @('--headless', '--path', $Project, '-s', 'res://addons/gut/gut_cmdln.gd', '-gconfig=res://.gutconfig.json') $GutFailPattern
    $out | Where-Object { "$_" -match 'passed|Tests\s+\d|Asserts' } | ForEach-Object { Write-Host "  $_" }
    # Sem o resumo, os testes pararam no meio (ex.: quit() num teste; auditoria M5A-S1).
    if (-not ($out | Where-Object { "$_" -match '^\s*Passing Tests\s+\d+' })) { throw 'Testes GUT falhou: sem a linha de resumo (execucao interrompida).' }
}
if (-not $SkipAndroid) {
    Invoke-Step 'Export Android (debug)' @('--headless', '--path', $Project, '--export-debug', 'Android', (Join-Path $Build 'algoritmia-debug.apk')) | Out-Null
}
if (-not $SkipWeb) {
    Invoke-Step 'Export Web' @('--headless', '--path', $Project, '--export-debug', 'Web', (Join-Path $Build 'web\index.html')) | Out-Null
}

Write-Host "`n=== Artefatos ==="
Get-ChildItem $Build -Recurse -File | Where-Object Name -ne '.gdignore' | ForEach-Object {
    '{0,12:N0}  {1}' -f $_.Length, $_.FullName.Substring($Build.Length + 1)
}
Write-Host 'BUILD_GAME_OK'
