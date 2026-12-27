# Liten statisk testserver. Lytter bare på localhost.
$root = [IO.Path]::GetFullPath((Split-Path $PSScriptRoot -Parent))
$l = New-Object Net.HttpListener; $l.Prefixes.Add('http://localhost:8137/'); $l.Start()
Write-Host 'Klar: http://localhost:8137/'
$mime = @{ '.html'='text/html; charset=utf-8'; '.js'='text/javascript; charset=utf-8'; '.css'='text/css; charset=utf-8' }
while ($true) {
  $c = $l.GetContext()
  try {
    $n = $c.Request.Url.LocalPath.TrimStart('/'); if (-not $n) { $n = 'index.html' }
    $f = [IO.Path]::GetFullPath((Join-Path $root $n)); $m = $mime[[IO.Path]::GetExtension($f)]
    $c.Response.Headers.Add('Cache-Control', 'no-store')
    if ($m -and $f.StartsWith($root + '\') -and (Test-Path -LiteralPath $f)) {
      $b = [IO.File]::ReadAllBytes($f); $c.Response.ContentType = $m; $c.Response.OutputStream.Write($b, 0, $b.Length)
    } else { $c.Response.StatusCode = 404 }
  } catch { Write-Host $_ } finally { $c.Response.Close() }
}
