# Servidor estatico minimo para testar exports Web do Godot em http://localhost:<porta>/
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\serve-web.ps1 -Root <pasta> [-Port 8060]
# So atende conexoes da propria maquina (loopback). So para desenvolvimento.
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
        $res = $ctx.Response
        $rel = ''
        try {
            # So atende conexoes da propria maquina (o prefixo 'localhost' aceitaria Host: localhost vindo da rede).
            if (-not [Net.IPAddress]::IsLoopback($ctx.Request.RemoteEndPoint.Address)) {
                $res.StatusCode = 403
            } else {
                $rel = [Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath.TrimStart('/'))
                if ($rel -eq '') { $rel = 'index.html' }
                # Rejeita '..', '\', ':' (unidade/ADS) e caracteres invalidos em caminho antes de montar o caminho.
                $unsafe = ($rel -match '[\\:]') -or (($rel -split '/') -contains '..') -or ($rel.IndexOfAny([IO.Path]::GetInvalidPathChars() + [char[]]'<>"|?*') -ge 0)
                $path = if ($unsafe) { '' } else { [IO.Path]::GetFullPath((Join-Path $Root $rel)) }
                if ($unsafe -or -not $path.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $path -PathType Leaf)) {
                    $res.StatusCode = 404
                } else {
                    $ext = [IO.Path]::GetExtension($path).ToLower()
                    $res.ContentType = if ($mime.ContainsKey($ext)) { $mime[$ext] } else { 'application/octet-stream' }
                    $bytes = [IO.File]::ReadAllBytes($path)
                    $res.ContentLength64 = $bytes.Length
                    if ($ctx.Request.HttpMethod -ne 'HEAD') { $res.OutputStream.Write($bytes, 0, $bytes.Length) }
                }
            }
        } catch {
            # Uma requisicao com problema nunca derruba o servidor.
            Write-Host "erro em /${rel}: $($_.Exception.Message)"
            try { $res.StatusCode = 400 } catch { }
        }
        Write-Host "$($ctx.Request.HttpMethod) $($res.StatusCode) /$rel"
        try { $res.Close() } catch { }
    }
} finally {
    $listener.Stop()
}
