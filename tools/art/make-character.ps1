# Gera a folha de sprites de um personagem 16x16 (4 direcoes x 3 quadros) a partir
# de grades de texto, no estilo/paleta dos pacotes "Tiny" da Kenney.
# Saida: PNG 48x64. Colunas: parado, passo A, passo B. Linhas: baixo, cima, esquerda, direita.
# Arte original do projeto (CC BY 4.0, LICENSE-CONTENT.md).
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\art\make-character.ps1 -Preset mentor -Out game\assets\art\characters\mentor.png
# Presets: lia (rival da vila) e iris (Mestra Iris, guardia), Modulo 9.
# Preset: caio (rival da Rota 1, provisorio), Modulo 10a.
# Presets: hero (o aprendiz) e mentor (Conselheiro Gabriel, ADR-015: versao estilizada
# a partir de descricao; nenhuma foto e usada ou guardada).
param(
    [Parameter(Mandatory = $true)][string]$Out,
    [ValidateSet('hero', 'mentor', 'lia', 'iris', 'caio')][string]$Preset = 'hero',
    [int]$PreviewScale = 0,
    [string]$Preview = ''
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

function New-Palette([string[]]$pairs) {
    # Dicionario que diferencia maiusculas (h = cabelo, H = brilho do cabelo).
    $d = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    foreach ($p in $pairs) { $k, $v = $p -split '='; $d[$k] = $v }
    return , $d
}
# Linhas montadas a partir do "miolo", para nao errar a contagem de colunas.
function W8([string]$inner) { if ($inner.Length -ne 8) { throw "miolo de 8 com $($inner.Length): $inner" }; return "...o$inner" + 'o...' }
function W6([string]$inner) { if ($inner.Length -ne 6) { throw "miolo de 6 com $($inner.Length): $inner" }; return "....o$inner" + 'o....' }
$blank = '................'
$top = '....oooooooo....'

$legsFront = @{
    stand = @('....opo..opo....', '....ooo..ooo....', $blank)
    stepA = @('....opo..oo.....', '....ooo.........', $blank)
    stepB = @('.....oo..opo....', '.........ooo....', $blank)
}
$legsSide = @{
    stand = @('.....oppo.......', '....ooooo.......', $blank)
    stepA = @('....opo.opo.....', '...ooo..ooo.....', $blank)
    stepB = @('.....oppo.......', '....ooooo.......', $blank)
}

$presets = @{
    # o contorno (Kenney) | h/H cabelo | s pele | e olhos | t tunica | b cinto | p calca
    hero   = @{
        palette   = New-Palette @('o=3F2631', 'h=8B4A2B', 'H=B86F3C', 's=F2C49B', 'e=3F2631', 't=3E7CB1', 'b=6B3F25', 'p=5A4A6A')
        headDown  = @($blank, $blank, $top, (W8 'hhhhhhhh'), (W8 'hHhhhhhh'), (W8 'hssssssh'), (W8 'sesssses'), (W8 'ssssssss'), $top)
        headUp    = @($blank, $blank, $top, (W8 'hhhhhhhh'), (W8 'hHhhhhhh'), (W8 'hhhhhhhh'), (W8 'hhhhhhhh'), (W8 'shhhhhhs'), $top)
        headLeft  = @($blank, $blank, $top, (W8 'hhhhhhhh'), (W8 'Hhhhhhhh'), (W8 'sshhhhhh'), (W8 'esshhhhh'), (W8 'sssssssh'), $top)
        bodyFront = @((W8 'tttttttt'), (W8 'stttttts'), (W8 'sbbbbbbs'), (W6 'pppppp'))
        bodySide  = @((W6 'tttttt'), (W6 'ttsttt'), (W6 'bbbbbb'), (W6 'pppppp'))
    }
    # Conselheiro Gabriel: pele marrom-escura, cabeca raspada (com brilho), oculos de
    # armacao preta, barba cheia com fios grisalhos no queixo, sorriso, camiseta turquesa.
    # s pele | L brilho | g oculos | B barba | G grisalho | W dentes | t/T camiseta | p calca
    mentor = @{
        palette   = New-Palette @('o=3F2631', 's=7A4A32', 'L=A56A4A', 'g=1E1A1F', 'B=1C1416', 'G=D3CDCD', 'W=F4EDE4', 't=3FB8C9', 'T=2E8FA0', 'p=3B3A4A')
        headDown  = @($blank, $blank, $top, (W8 'sLssssss'), (W8 'gggssggg'), (W8 'ssssssss'), (W8 'BsWWWWsB'), (W8 'BBBBBBBB'), (W6 'BBGGBB'))
        headUp    = @($blank, $blank, $top, (W8 'sssLssss'), (W8 'gssssssg'), (W8 'ssssssss'), (W8 'BssssssB'), (W8 'BBssssBB'), (W6 'BBBBBB'))
        headLeft  = @($blank, $blank, $top, (W8 'ssLsssss'), (W8 'gggggsss'), (W8 'ssssssss'), (W8 'sWBsssss'), (W8 'BBBsssss'), (W6 'GBBsss'))
        bodyFront = @((W8 'tttttttt'), (W8 'stttttts'), (W8 'sTTTTTTs'), (W6 'pppppp'))
        bodySide  = @((W6 'tttttt'), (W6 'ttsttt'), (W6 'TTTTTT'), (W6 'pppppp'))
    }
    # Lia, rival da vila: cabelo escuro comprido dos lados, tunica laranja.
    lia    = @{
        palette   = New-Palette @('o=3F2631', 'h=2B1B17', 'H=5A3A2E', 's=E0A47A', 'e=3F2631', 't=D9563B', 'b=7A2E22', 'p=3B3A4A')
        headDown  = @($blank, $blank, $top, (W8 'hhhhhhhh'), (W8 'hHhhhhhh'), (W8 'hssssssh'), (W8 'hesssseh'), (W8 'hssssssh'), $top)
        headUp    = @($blank, $blank, $top, (W8 'hhhhhhhh'), (W8 'hHhhhhhh'), (W8 'hhhhhhhh'), (W8 'hhhhhhhh'), (W8 'hhhhhhhh'), $top)
        headLeft  = @($blank, $blank, $top, (W8 'hhhhhhhh'), (W8 'Hhhhhhhh'), (W8 'sshhhhhh'), (W8 'esshhhhh'), (W8 'sssshhhh'), $top)
        bodyFront = @((W8 'tttttttt'), (W8 'stttttts'), (W8 'sbbbbbbs'), (W6 'pppppp'))
        bodySide  = @((W6 'tttttt'), (W6 'ttsttt'), (W6 'bbbbbb'), (W6 'pppppp'))
    }
    # Caio, rival da Rota 1 (provisorio): cabelo curto castanho, tunica verde.
    caio   = @{
        palette   = New-Palette @('o=3F2631', 'h=6B4226', 'H=8E5B36', 's=D99B6C', 'e=3F2631', 't=3E8E4F', 'T=5BB06A', 'b=2B5E35', 'p=2F4A6B')
        headDown  = @($blank, $blank, $top, (W8 'hhhhhhhh'), (W8 'hHhhhhHh'), (W8 'ssssssss'), (W8 'sesssses'), (W8 'ssssssss'), $top)
        headUp    = @($blank, $blank, $top, (W8 'hhhhhhhh'), (W8 'hHhhhhHh'), (W8 'hhhhhhhh'), (W8 'hhhhhhhh'), (W8 'ssssssss'), $top)
        headLeft  = @($blank, $blank, $top, (W8 'hhhhhhhh'), (W8 'Hhhhhhhh'), (W8 'ssshhhhh'), (W8 'esssshhh'), (W8 'ssssssss'), $top)
        bodyFront = @((W8 'tTttttTt'), (W8 'stttttts'), (W8 'sbbbbbbs'), (W6 'pppppp'))
        bodySide  = @((W6 'tttttt'), (W6 'ttsttt'), (W6 'bbbbbb'), (W6 'pppppp'))
    }
    # Mestra Iris, guardia: cabelo prateado, manto roxo com faixa dourada.
    iris   = @{
        palette   = New-Palette @('o=3F2631', 'h=C9C4D6', 'H=EDEAF2', 's=C68B5E', 'e=3F2631', 't=6A4C9C', 'T=8B6CC0', 'b=E3B341', 'p=553C80')
        headDown  = @($blank, $blank, $top, (W8 'hhhhhhhh'), (W8 'hHhhhhhh'), (W8 'hssssssh'), (W8 'sesssses'), (W8 'ssssssss'), $top)
        headUp    = @($blank, $blank, $top, (W8 'hhhhhhhh'), (W8 'hHhhhhhh'), (W8 'hhhhhhhh'), (W8 'hhhhhhhh'), (W8 'shhhhhhs'), $top)
        headLeft  = @($blank, $blank, $top, (W8 'hhhhhhhh'), (W8 'Hhhhhhhh'), (W8 'sshhhhhh'), (W8 'esshhhhh'), (W8 'sssssssh'), $top)
        bodyFront = @((W8 'tTttttTt'), (W8 'stttttts'), (W8 'sbbbbbbs'), (W6 'pppppp'))
        bodySide  = @((W6 'tttttt'), (W6 'ttsttt'), (W6 'bbbbbb'), (W6 'pppppp'))
    }
}
$p = $presets[$Preset]
$pal = $p.palette

function New-Frame($head, $body, $legs) {
    $rows = @($head) + @($body) + @($legs)
    if ($rows.Count -ne 16) { throw "quadro com $($rows.Count) linhas (esperado 16)" }
    foreach ($r in $rows) { if ($r.Length -ne 16) { throw "linha com $($r.Length) colunas: '$r'" } }
    return $rows
}
function Get-Mirror($rows) { $rows | ForEach-Object { -join ($_.ToCharArray()[15..0]) } }

$frames = [ordered]@{}
foreach ($f in 'stand', 'stepA', 'stepB') {
    $frames["down_$f"] = New-Frame $p.headDown $p.bodyFront $legsFront[$f]
    $frames["up_$f"] = New-Frame $p.headUp $p.bodyFront $legsFront[$f]
    $frames["left_$f"] = New-Frame $p.headLeft $p.bodySide $legsSide[$f]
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
                if (-not $pal.ContainsKey($ch)) { throw "cor '$ch' fora da paleta '$Preset'" }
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
Write-Host "OK  $outPath (48x64, $Preset)"

if ($PreviewScale -gt 0 -and $Preview) {
    $big = New-Object Drawing.Bitmap (48 * $PreviewScale), (64 * $PreviewScale)
    $g = [Drawing.Graphics]::FromImage($big)
    $g.Clear([Drawing.Color]::FromArgb(255, 0x84, 0xC6, 0x69))
    $g.InterpolationMode = 'NearestNeighbor'; $g.PixelOffsetMode = 'Half'
    $g.DrawImage($bmp, 0, 0, 48 * $PreviewScale, 64 * $PreviewScale)
    $big.Save($Preview, [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $big.Dispose()
}
$bmp.Dispose()
