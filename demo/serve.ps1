# Web server nho cho ban demo CanThoGo (chi dung PowerShell co san tren Windows).
# Phuc vu thu muc .\web tai http://localhost:<port>/ va tu mo trinh duyet.
param([int]$Port = 8080)

$root = Join-Path $PSScriptRoot 'web'
if (-not (Test-Path (Join-Path $root 'index.html'))) {
  Write-Host "Khong thay web\index.html. Hay chep thu muc build\web vao day va doi ten thanh 'web'." -ForegroundColor Red
  Read-Host 'Nhan Enter de thoat'; exit 1
}

$types = @{
  '.html'='text/html; charset=utf-8'; '.js'='application/javascript'; '.mjs'='application/javascript'
  '.json'='application/json'; '.wasm'='application/wasm'; '.css'='text/css'
  '.png'='image/png'; '.jpg'='image/jpeg'; '.jpeg'='image/jpeg'; '.svg'='image/svg+xml'
  '.ico'='image/x-icon'; '.ttf'='font/ttf'; '.otf'='font/otf'; '.woff'='font/woff'; '.woff2'='font/woff2'
  '.txt'='text/plain; charset=utf-8'; '.bin'='application/octet-stream'
}

# Tim cong trong neu cong mac dinh dang bi chiem.
$listener = $null
foreach ($p in $Port..($Port + 10)) {
  try {
    $l = New-Object System.Net.HttpListener
    $l.Prefixes.Add("http://localhost:$p/")
    $l.Start(); $listener = $l; $Port = $p; break
  } catch { }
}
if (-not $listener) { Write-Host "Khong mo duoc cong $Port-$($Port+10)." -ForegroundColor Red; Read-Host; exit 1 }

$url = "http://localhost:$Port/"
Write-Host "CanThoGo dang chay tai $url" -ForegroundColor Green
Write-Host 'Giu cua so nay mo trong luc demo. Dong cua so (hoac Ctrl+C) de tat.'
Start-Process $url

try {
  while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    $path = [Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath).TrimStart('/')
    if ($path -eq '') { $path = 'index.html' }
    $file = Join-Path $root $path
    # Duong dan cua app (/map, /chat...) khong phai file -> tra index.html
    if (-not (Test-Path $file -PathType Leaf) -or -not ([IO.Path]::GetFullPath($file).StartsWith($root))) {
      $file = Join-Path $root 'index.html'
    }
    $ext = [IO.Path]::GetExtension($file).ToLower()
    $res = $ctx.Response
    $res.ContentType = if ($types.ContainsKey($ext)) { $types[$ext] } else { 'application/octet-stream' }
    $res.Headers.Add('Cache-Control', 'no-cache')
    try {
      $bytes = [IO.File]::ReadAllBytes($file)
      $res.ContentLength64 = $bytes.Length
      $res.OutputStream.Write($bytes, 0, $bytes.Length)
    } catch { $res.StatusCode = 500 }
    $res.OutputStream.Close()
  }
} finally { $listener.Stop() }
