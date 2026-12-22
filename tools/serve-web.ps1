# Servidor estatico minimo para testar exports Web do Godot em http://localhost:<porta>/
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\serve-web.ps1 -Root <pasta> [-Port 8060]
# Escuta apenas em localhost. So para desenvolvimento.
param(
    [Parameter(Mandatory = $true)][string]$Root,
    [int]$Port = 8060
)

$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path $Root).Path.TrimEnd('\')
$rootPrefix = $Root + '\'
$mime = @{
    '.html' = 'text/html; charset=utf-8'; '.js' = 'application/javascript'; '.wasm' = 'application/wasm'
    '.pck' = 'application/octet-stream'; '.png' = 'image/png'; '.json' = 'application/json'
    '.css' = 'text/css'; '.svg' = 'image/svg+xml'; '.ico' = 'image/x-icon'
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://127.0.0.1:$Port/")
$listener.Prefixes.Add("http://localhost:$Port/")
$listener.Start()
Write-Host "Servindo $Root em http://127.0.0.1:$Port/ (Ctrl+C para parar)"

try {
    while ($listener.IsListening) {
        $ctx = $listener.GetContext()
        $rel = [Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath.TrimStart('/'))
        if ($rel -eq '') { $rel = 'index.html' }
        $res = $ctx.Response
        # Rejeita segmentos '..', separador '\' e ':' (unidade/ADS) antes de montar o caminho.
        $unsafe = ($rel -match '[\\:]') -or (($rel -split '/') -contains '..')
        $path = if ($unsafe) { '' } else { [IO.Path]::GetFullPath((Join-Path $Root $rel)) }
        if ($unsafe -or -not $path.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $path -PathType Leaf)) {
            $res.StatusCode = 404
        } else {
            $ext = [IO.Path]::GetExtension($path).ToLower()
            $res.ContentType = if ($mime.ContainsKey($ext)) { $mime[$ext] } else { 'application/octet-stream' }
            $bytes = [IO.File]::ReadAllBytes($path)
            $res.ContentLength64 = $bytes.Length
            if ($ctx.Request.HttpMethod -ne 'HEAD') {
                try { $res.OutputStream.Write($bytes, 0, $bytes.Length) } catch { Write-Host "erro ao enviar /${rel}: $($_.Exception.Message)" }
            }
        }
        Write-Host "$($ctx.Request.HttpMethod) $($res.StatusCode) /$rel"
        try { $res.Close() } catch { }
    }
} finally {
    $listener.Stop()
}
