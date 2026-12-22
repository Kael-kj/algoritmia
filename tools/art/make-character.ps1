# Gera a folha de sprites de um personagem 16x16 (4 direcoes x 3 quadros) a partir
# de grades de texto, no estilo/paleta dos pacotes "Tiny" da Kenney.
# Saida: PNG 48x64. Colunas: parado, passo A, passo B. Linhas: baixo, cima, esquerda, direita.
# Arte original do projeto (CC BY 4.0, LICENSE-CONTENT.md).
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\art\make-character.ps1 -Out game\assets\art\characters\hero.png [-Preset hero]
param(
    [Parameter(Mandatory = $true)][string]$Out,
    [ValidateSet('hero')][string]$Preset = 'hero',
    [int]$PreviewScale = 0,
    [string]$Preview = ''
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

function New-Palette([string[]]$pairs) {
    # Dicionario que diferencia maiusculas (h = cabelo, H = brilho do cabelo).
    $d = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    foreach ($p in $pairs) { $k, $v = $p -split '='; $d[$k] = $v }
    return ,$d
}
$palettes = @{
    # o contorno (mesmo da Kenney) | h/H cabelo | s pele | e olhos | t tunica | b cinto | p calca
    hero = New-Palette @('o=3F2631', 'h=8B4A2B', 'H=B86F3C', 's=F2C49B', 'e=3F2631', 't=3E7CB1', 'b=6B3F25', 'p=5A4A6A')
}
$pal = $palettes[$Preset]

# --- Partes (16 colunas cada linha) -----------------------------------------
$headDown = @(
    '................',
    '................',
    '....oooooooo....',
    '...ohhhhhhhho...',
    '...ohHhhhhhho...',
    '...ohssssssho...',
    '...osesssseso...',
    '...osssssssso...',
    '....oooooooo....'
)
$headUp = @(
    '................',
    '................',
    '....oooooooo....',
    '...ohhhhhhhho...',
    '...ohHhhhhhho...',
    '...ohhhhhhhho...',
    '...ohhhhhhhho...',
    '...oshhhhhhso...',
    '....oooooooo....'
)
$headLeft = @(
    '................',
    '................',
    '....oooooooo....',
    '...ohhhhhhhho...',
    '...oHhhhhhhho...',
    '...osshhhhhho...',
    '...oesshhhhho...',
    '...osssssssho...',
    '....oooooooo....'
)
$bodyFront = @(
    '...otttttttto...',
    '...osttttttso...',
    '...osbbbbbbso...',
    '....oppppppo....'
)
$bodySide = @(
    '....otttttto....',
    '....ottsttto....',
    '....obbbbbbo....',
    '....oppppppo....'
)
$legsFront = @{
    stand = @('....opo..opo....', '....ooo..ooo....', '................')
    stepA = @('....opo..oo.....', '....ooo.........', '................')
    stepB = @('.....oo..opo....', '.........ooo....', '................')
}
$legsSide = @{
    stand = @('.....oppo.......', '....ooooo.......', '................')
    stepA = @('....opo.opo.....', '...ooo..ooo.....', '................')
    stepB = @('.....oppo.......', '....ooooo.......', '................')
}

function New-Frame($head, $body, $legs) {
    $rows = @($head) + @($body) + @($legs)
    if ($rows.Count -ne 16) { throw "quadro com $($rows.Count) linhas (esperado 16)" }
    foreach ($r in $rows) { if ($r.Length -ne 16) { throw "linha com $($r.Length) colunas: '$r'" } }
    return $rows
}
function Get-Mirror($rows) { $rows | ForEach-Object { -join ($_.ToCharArray()[15..0]) } }

$frames = [ordered]@{}
foreach ($f in 'stand', 'stepA', 'stepB') {
    $frames["down_$f"]  = New-Frame $headDown $bodyFront $legsFront[$f]
    $frames["up_$f"]    = New-Frame $headUp   $bodyFront $legsFront[$f]
    $frames["left_$f"]  = New-Frame $headLeft $bodySide  $legsSide[$f]
    $frames["right_$f"] = Get-Mirror $frames["left_$f"]
}

$bmp = New-Object Drawing.Bitmap 48, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
$dirs = 'down', 'up', 'left', 'right'
$cols = 'stand', 'stepA', 'stepB'
for ($d = 0; $d -lt 4; $d++) {
    for ($c = 0; $c -lt 3; $c++) {
        $rows = $frames["$($dirs[$d])_$($cols[$c])"]
        for ($y = 0; $y -lt 16; $y++) {
            for ($x = 0; $x -lt 16; $x++) {
                $ch = [string]$rows[$y][$x]
                if ($ch -eq '.') { continue }
                if (-not $pal.ContainsKey($ch)) { throw "cor '$ch' fora da paleta" }
                $hex = $pal[$ch]
                $color = [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($hex.Substring(0, 2), 16), [Convert]::ToInt32($hex.Substring(2, 2), 16), [Convert]::ToInt32($hex.Substring(4, 2), 16))
                $bmp.SetPixel($c * 16 + $x, $d * 16 + $y, $color)
            }
        }
    }
}
$outPath = [IO.Path]::GetFullPath($Out)
New-Item -ItemType Directory -Force (Split-Path $outPath) | Out-Null
$bmp.Save($outPath, [Drawing.Imaging.ImageFormat]::Png)
Write-Host "OK  $outPath (48x64)"

if ($PreviewScale -gt 0 -and $Preview) {
    $big = New-Object Drawing.Bitmap (48 * $PreviewScale), (64 * $PreviewScale)
    $g = [Drawing.Graphics]::FromImage($big)
    $g.Clear([Drawing.Color]::FromArgb(255, 0x84, 0xC6, 0x69))
    $g.InterpolationMode = 'NearestNeighbor'; $g.PixelOffsetMode = 'Half'
    $g.DrawImage($bmp, 0, 0, 48 * $PreviewScale, 64 * $PreviewScale)
    $big.Save($Preview, [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $big.Dispose()
}
$bmp.Dispose()
