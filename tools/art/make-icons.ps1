# Gera os icones de certo, errado e da alca de arrastar (10x10) da tela de desafio, a partir de grades
# de texto. O formato (visto e X) ja diferencia certo de errado sem depender da cor
# (RNF-12); a cor reforca. Arte original do projeto (CC BY 4.0, LICENSE-CONTENT.md).
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\art\make-icons.ps1 -OutDir game\assets\art\ui
param([Parameter(Mandatory = $true)][string]$OutDir)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

# o = contorno escuro, x = cor do icone, . = transparente
$icons = @{
    check = @{ color = '3FBF5F'; rows = @(
        '..........',
        '.......ooo',
        '......oxxo',
        'ooo..oxxo.',
        'oxxooxxo..',
        'oxxxxxo...',
        '.oxxxo....',
        '..oxo.....',
        '...o......',
        '..........') }
    cross = @{ color = 'E5484D'; rows = @(
        'ooo....ooo',
        'oxxo..oxxo',
        '.oxxooxxo.',
        '..oxxxxo..',
        '...oxxo...',
        '..oxxxxo..',
        '.oxxooxxo.',
        'oxxo..oxxo',
        'ooo....ooo',
        '..........') }
    grip = @{ color = 'C8C2D6'; rows = @(
        '..........',
        'oooooooooo',
        'oxxxxxxxxo',
        'oooooooooo',
        'oxxxxxxxxo',
        'oooooooooo',
        'oxxxxxxxxo',
        'oooooooooo',
        '..........',
        '..........') }
}
$outline = [Drawing.ColorTranslator]::FromHtml('#2B1E26')
New-Item -ItemType Directory -Force $OutDir | Out-Null
foreach ($name in $icons.Keys) {
    $icon = $icons[$name]
    $fill = [Drawing.ColorTranslator]::FromHtml('#' + $icon.color)
    $bmp = New-Object Drawing.Bitmap 10, 10, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt 10; $y++) {
        $row = $icon.rows[$y]
        if ($row.Length -ne 10) { throw "$name linha $y com $($row.Length) colunas" }
        for ($x = 0; $x -lt 10; $x++) {
            switch ($row[$x]) {
                'o' { $bmp.SetPixel($x, $y, $outline) }
                'x' { $bmp.SetPixel($x, $y, $fill) }
            }
        }
    }
    $path = Join-Path (Resolve-Path $OutDir) "$name.png"
    $bmp.Save($path, [Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "ok $path"
}
