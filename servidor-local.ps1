$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Port = 3000
$Prefix = "http://localhost:$Port/"
$SupabaseUrl = "https://jmcqlznwqwlwytqqdyxi.supabase.co"
$SupabaseKey = "sb_publishable_6FgxCSiAsq4ci8gGOtf4vQ_j7eG8-y_"

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($Prefix)

function Send-Text($response, $status, $text, $type = "text/plain; charset=utf-8") {
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($text)
  $response.StatusCode = $status
  $response.ContentType = $type
  $response.ContentLength64 = $bytes.Length
  $response.OutputStream.Write($bytes, 0, $bytes.Length)
  $response.OutputStream.Close()
}

function Content-Type($file) {
  switch ([IO.Path]::GetExtension($file).ToLowerInvariant()) {
    ".html" { "text/html; charset=utf-8" }
    ".js" { "text/javascript; charset=utf-8" }
    ".webmanifest" { "application/manifest+json; charset=utf-8" }
    ".png" { "image/png" }
    ".jpg" { "image/jpeg" }
    ".txt" { "text/plain; charset=utf-8" }
    ".sql" { "text/plain; charset=utf-8" }
    default { "application/octet-stream" }
  }
}

function Read-Request-Body($request) {
  if (-not $request.HasEntityBody) { return "" }
  $reader = New-Object IO.StreamReader($request.InputStream, $request.ContentEncoding)
  try { return $reader.ReadToEnd() } finally { $reader.Close() }
}

function Handle-Proxy($context) {
  $request = $context.Request
  $response = $context.Response
  $response.Headers.Add("Access-Control-Allow-Origin", "*")
  $response.Headers.Add("Access-Control-Allow-Methods", "GET,POST,PATCH,PUT,DELETE,OPTIONS")
  $response.Headers.Add("Access-Control-Allow-Headers", "authorization,apikey,content-type,prefer,x-client-info")

  if ($request.HttpMethod -eq "OPTIONS") {
    $response.StatusCode = 204
    $response.OutputStream.Close()
    return
  }

  $path = $request.QueryString["path"]
  if (-not ($path.StartsWith("/auth/v1/") -or $path.StartsWith("/rest/v1/") -or $path.StartsWith("/storage/v1/"))) {
    Send-Text $response 400 '{"error":"Caminho Supabase nao permitido"}' "application/json"
    return
  }

  $target = "$SupabaseUrl$path"
  $headers = @{
    "apikey" = $SupabaseKey
    "Authorization" = $(if ($request.Headers["Authorization"]) { $request.Headers["Authorization"] } else { "Bearer $SupabaseKey" })
    "Accept" = "application/json"
    "X-Client-Info" = "gestao-pro-powershell-proxy"
  }
  if ($request.Headers["Prefer"]) { $headers["Prefer"] = $request.Headers["Prefer"] }

  try {
    $body = Read-Request-Body $request
    $tmpBody = $null
    $args = @(
      "--resolve", "jmcqlznwqwlwytqqdyxi.supabase.co:443:104.18.38.10",
      "-sS",
      "--max-time", "25",
      "-X", $request.HttpMethod,
      $target,
      "-H", "apikey: $SupabaseKey",
      "-H", "Authorization: $($headers.Authorization)",
      "-H", "Accept: application/json",
      "-H", "X-Client-Info: gestao-pro-powershell-curl-proxy",
      "-w", "`n__GESTAO_STATUS__:%{http_code}"
    )
    if ($request.Headers["Prefer"]) { $args += @("-H", "Prefer: $($request.Headers["Prefer"])") }
    if (-not ($request.HttpMethod -in @("GET", "HEAD"))) {
      $contentType = $(if ($request.ContentType) { $request.ContentType } else { "application/json" })
      $tmpBody = Join-Path $env:TEMP ("gestao-pro-body-" + [guid]::NewGuid().ToString() + ".json")
      $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
      [IO.File]::WriteAllText($tmpBody, $(if ($body -ne "") { $body } else { "{}" }), $utf8NoBom)
      $args += @("-H", "Content-Type: $contentType", "--data-binary", "@$tmpBody")
    }
    $raw = (& curl.exe @args) -join "`n"
    if ($tmpBody -and (Test-Path -LiteralPath $tmpBody)) { Remove-Item -LiteralPath $tmpBody -Force }
    $marker = "__GESTAO_STATUS__:"
    $idx = $raw.LastIndexOf($marker)
    if ($idx -lt 0) { throw "Resposta sem status do curl" }
    $content = $raw.Substring(0, $idx).TrimEnd()
    $statusText = $raw.Substring($idx + $marker.Length).Trim()
    $status = [int]$statusText
    Send-Text $response $status $content "application/json"
  } catch {
    if ($tmpBody -and (Test-Path -LiteralPath $tmpBody)) { Remove-Item -LiteralPath $tmpBody -Force }
    $status = 502
    $detail = $_.Exception.Message.Replace('"', "'")
    if ($_.Exception.Response -and $_.Exception.Response.StatusCode) {
      $status = [int]$_.Exception.Response.StatusCode
      try {
        $stream = $_.Exception.Response.GetResponseStream()
        $reader = New-Object IO.StreamReader($stream)
        $content = $reader.ReadToEnd()
        Send-Text $response $status $content "application/json"
        return
      } catch {}
    }
    Send-Text $response $status "{""error"":""Proxy local nao conseguiu conectar ao Supabase"",""detail"":""$detail""}" "application/json"
  }
}

try {
  $listener.Start()
  Start-Process $Prefix
  Write-Host ""
  Write-Host "Gestao Pro rodando em $Prefix"
  Write-Host "Nao feche esta janela enquanto estiver usando o sistema."
  Write-Host ""

  while ($listener.IsListening) {
    $context = $listener.GetContext()
    $request = $context.Request
    $response = $context.Response

    try {
      if ($request.Url.AbsolutePath -eq "/api/supabase") {
        Handle-Proxy $context
        continue
      }

      $relative = [Uri]::UnescapeDataString($request.Url.AbsolutePath.TrimStart("/"))
      if ([string]::IsNullOrWhiteSpace($relative)) { $relative = "index.html" }
      $file = Join-Path $Root $relative
      $full = [IO.Path]::GetFullPath($file)
      if (-not $full.StartsWith($Root)) {
        Send-Text $response 403 "Forbidden"
        continue
      }
      if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
        Send-Text $response 404 "Not found"
        continue
      }
      $bytes = [IO.File]::ReadAllBytes($full)
      $response.StatusCode = 200
      $response.ContentType = Content-Type $full
      $response.ContentLength64 = $bytes.Length
      $response.OutputStream.Write($bytes, 0, $bytes.Length)
      $response.OutputStream.Close()
    } catch {
      try { Send-Text $response 500 $_.Exception.Message } catch {}
    }
  }
} finally {
  if ($listener.IsListening) { $listener.Stop() }
  $listener.Close()
}
