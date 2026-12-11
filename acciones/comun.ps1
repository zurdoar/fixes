# Funciones compartidas por todas las acciones de Fixes.
$ErrorActionPreference = 'Continue'
$Global:RAIZ  = Split-Path -Parent $PSScriptRoot
$Global:DATOS = Join-Path $RAIZ 'datos'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

# Configuración de esta instalación (datos\config.json, la crea instalar.ps1)
function Get-Config {
  $c = $null
  $f = Join-Path $DATOS 'config.json'
  if (Test-Path $f) { try { $c = Get-Content $f -Raw -Encoding UTF8 | ConvertFrom-Json } catch {} }
  if (-not $c) { $c = [pscustomobject]@{} }
  foreach ($par in @{ adb = ''; puertos_adb = @(5037, 5038); firma = 'fixes'; nombre_granja = 'GRANJA' }.GetEnumerator()) {
    if (-not ($c.PSObject.Properties.Name -contains $par.Key)) { $c | Add-Member $par.Key $par.Value }
  }
  $c
}
# ADB: el de la configuración, o el de White Intelligence, o el que esté en el PATH
function Find-Adb($cfg) {
  $cands = @($cfg.adb, 'C:\Program Files\White Intelligence\bin\adb.exe', "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe", (Get-Command adb -EA 0).Source)
  foreach ($x in $cands) { if ($x -and (Test-Path $x)) { return $x } }
  $null
}
$Global:CFG = Get-Config
$Global:ADB = Find-Adb $CFG
if (-not $ADB) { Write-Output 'ERR no encuentro adb.exe: poné la ruta en datos\config.json ("adb")'; exit 1 }

# Algunos programas de granja (White Intelligence) usan dos servidores ADB (5037 y 5038):
# cada teléfono puede estar en cualquiera. Los puertos salen de la configuración (puertos_adb).
# El PRIMERO es el principal: el único que mira el panel del programa de la granja (White Automation).
# OJO: preguntarle algo a un servidor apagado ("adb -P 5038 ...") lo PRENDE, y después se queda con
# los teléfonos que se reconectan. Por eso a los puertos extra solo se les habla si ya están prendidos.
$Global:PRINCIPAL = [int]@($CFG.puertos_adb)[0]
$Global:EXTRAS = @(@($CFG.puertos_adb) | Select-Object -Skip 1 | % { [int]$_ })
function Test-Puerto([int]$p) { [bool](Get-NetTCPConnection -State Listen -LocalPort $p -ErrorAction SilentlyContinue) }
function Get-Lista([int]$p) { & $ADB -P $p devices 2>$null | Select-String '^\S+\s+device$' | % { ($_ -split '\s+')[0] } }
# Servidores a revisar: el principal y los extra que ya estén prendidos
function Get-PuertosVivos { @($PRINCIPAL) + @($EXTRAS | ? { Test-Puerto $_ }) }
$Global:PUERTOS = @{}
function Get-Conectados {
  $Global:PUERTOS = @{}
  foreach ($p in Get-PuertosVivos) {
    & $ADB -P $p devices 2>$null | Select-String '^\S+\s+device$' | % { ($_ -split '\s+')[0] } | ? { $_ -notmatch ':' } | % { if (-not $PUERTOS[$_]) { $PUERTOS[$_] = $p } }
  }
  $PUERTOS.Keys
}

# Teléfonos según asignacion.txt: número de casillero, serie, proxy completo (si hay) y zona
function Get-Telefonos([switch]$soloConectados) {
  $prox = @(); if (Test-Path "$DATOS\proxies.txt") { $prox = @(Get-Content "$DATOS\proxies.txt" | ? { $_.Trim() }) }
  $zonas = @{}; if (Test-Path "$DATOS\zonas.txt") { Get-Content "$DATOS\zonas.txt" | ? { $_ -match '^(\S+)\s+(\S+)' } | % { $zonas[$Matches[1]] = $Matches[2] } }
  $con = @(Get-Conectados)
  $asig = @(); if (Test-Path "$DATOS\asignacion.txt") { $asig = @(Get-Content "$DATOS\asignacion.txt" -Encoding UTF8) }
  $lista = $asig | ? { $_ -match '^#(\d+)\s+(\S+)' } | % {
    $n = [int]$Matches[1]; $s = $Matches[2]
    $p = if ($prox.Count -ge $n) { $prox[$n - 1].Trim() } else { '' }
    $pt = if ($PUERTOS[$s]) { $PUERTOS[$s] } else { 5037 }
    [pscustomobject]@{ n = $n; serie = $s; proxy = $p; ip = ($p -split ':')[0]; zona = $zonas[$s]; conectado = ($con -contains $s); port = $pt }
  }
  # teléfonos conectados que no están en la tabla
  $extra = $con | ? { $_ -notin $lista.serie } | % { [pscustomobject]@{ n = 0; serie = $_; proxy = ''; ip = ''; zona = $null; conectado = $true; port = $PUERTOS[$_] } }
  $todo = @($lista) + @($extra)
  if ($soloConectados) { $todo = $todo | ? conectado }
  # teléfono elegido en la ventana de Fixes (vacío = todos)
  if ($env:FIXES_SOLO) { $todo = $todo | ? { [string]$_.n -eq $env:FIXES_SOLO -or $_.serie -eq $env:FIXES_SOLO } }
  $todo | Sort-Object n
}

# Corre $bloque en paralelo para cada teléfono. El bloque recibe ($adb, $tel, $extra) y devuelve @{ ok; msg }
function Invoke-Paralelo($telefonos, [scriptblock]$bloque, $extra = $null, [int]$espera = 240) {
  $tels = @($telefonos)
  if (-not $tels.Count) { Write-Output 'ERROR no hay teléfonos conectados'; return @() }
  $pool = [RunspaceFactory]::CreateRunspacePool(1, $tels.Count); $pool.Open()
  $tareas = foreach ($t in $tels) {
    $ps = [PowerShell]::Create().AddScript($bloque).AddArgument($ADB).AddArgument($t).AddArgument($extra)
    $ps.RunspacePool = $pool
    @{ ps = $ps; h = $ps.BeginInvoke(); t = $t }
  }
  $res = foreach ($x in $tareas) {
    $r = $null
    if ($x.h.AsyncWaitHandle.WaitOne($espera * 1000)) { try { $r = $x.ps.EndInvoke($x.h) | Select -Last 1 } catch { $r = @{ ok = $false; msg = "error: $($_.Exception.Message)" } } }
    if (-not $r) { $r = @{ ok = $false; msg = 'sin respuesta' } }
    $x.ps.Dispose()
    [pscustomobject]@{ n = $x.t.n; serie = $x.t.serie; ok = [bool]$r.ok; msg = $r.msg }
  }
  $pool.Close()
  $res | Sort-Object n
}

function Show-Resultado($res, [string]$titulo) {
  foreach ($r in $res) {
    $nom = if ($r.n) { 'Tel {0:D2}' -f $r.n } else { $r.serie }
    $tag = if ($r.ok) { 'OK ' } else { 'ERR' }
    Write-Output ("{0}  {1}  {2}" -f $tag, $nom, $r.msg)
  }
  $mal = @($res | ? { -not $_.ok }).Count
  if ($mal) { Write-Output "AVISO $titulo`: $mal con problema" } else { Write-Output "LISTO $titulo`: todos OK ($(@($res).Count))" }
}

# Ubicación de IPs (ip-api, sin clave). Devuelve hashtable ip -> objeto
function Get-Geo([string[]]$ips) {
  $out = @{}
  $ips = @($ips | ? { $_ } | Select -Unique)
  for ($i = 0; $i -lt $ips.Count; $i += 100) {
    $lote = $ips[$i..([Math]::Min($i + 99, $ips.Count - 1))]
    $body = ConvertTo-Json @($lote | % { @{ query = $_; fields = 'query,status,timezone,city,regionName,countryCode' } })
    try { (Invoke-RestMethod -Method Post -Uri 'http://ip-api.com/batch' -Body $body -ContentType 'application/json' -TimeoutSec 20) | % { $out[$_.query] = $_ } } catch { Write-Output "AVISO no pude consultar ip-api: $($_.Exception.Message)" }
  }
  $out
}
