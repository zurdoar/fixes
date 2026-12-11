# Deja la granja SOLO por USB y toda en UN servidor ADB: el principal (el primero de puertos_adb en
# datos\config.json, normalmente 5037), que es el único que mira el panel del programa de la granja.
#  1) Cierra los servidores extra (ej. 5038): White Intelligence prende uno cuando un teléfono se
#     reconecta y se queda con esos teléfonos; al cerrarlo vuelven solos al principal en unos segundos.
#  2) Desconecta las conexiones por Wi-Fi (IP:5555) que abren los programas de la granja.
#  3) En el teléfono que tenga abierto el control por red (adb tcpip) lo cierra con "adb usb".
# -vigilante: modo silencioso de la tarea programada "Granja-SoloUSB" (cada 2 min, la crea instalar.ps1).
#  Solo anota en logs\vigilante_AAAA-MM-DD.txt cuando arregló algo. Nunca prende un servidor ADB.
# NO toca el Wi-Fi/internet del teléfono. Deshacer el paso 3 en uno: adb -s <serie> tcpip 5555
param([switch]$vigilante)
. "$PSScriptRoot\comun.ps1"

$hechos = New-Object System.Collections.ArrayList
function Anotar([string]$m) { [void]$hechos.Add($m); if (-not $vigilante) { Write-Output $m } }

if (-not (Test-Puerto $PRINCIPAL)) {
  if (-not $vigilante) { Write-Output "ERR el servidor ADB $PRINCIPAL no está prendido: abrí el programa de la granja y probá de nuevo." }
  return
}

# Cierra los servidores extra y espera a que sus teléfonos aparezcan en el principal
function Cerrar-Extras {
  foreach ($x in $EXTRAS) {
    if (-not (Test-Puerto $x)) { continue }
    $en = @(Get-Lista $x | ? { $_ -notmatch ':' })
    & $ADB -P $x kill-server 2>$null | Out-Null
    if (-not $en.Count) { Anotar "OK  $x cerrado (estaba vacío)"; continue }
    $faltan = $en
    for ($i = 0; $i -lt 20 -and $faltan.Count; $i++) {
      Start-Sleep 3
      $ahora = @(Get-Lista $PRINCIPAL)
      $faltan = @($en | ? { $_ -notin $ahora })
    }
    if ($faltan.Count) { Anotar ("AVISO {0} cerrado: {1} de {2} teléfonos todavía no volvieron al {3} ({4})" -f $x, $faltan.Count, $en.Count, $PRINCIPAL, ($faltan -join ', ')) }
    else { Anotar ("OK  {0} cerrado: {1} teléfono(s) volvieron al {2}" -f $x, $en.Count, $PRINCIPAL) }
  }
}

# Desconecta todas las IP:puerto de los servidores prendidos
function Cortar-Red {
  foreach ($p in Get-PuertosVivos) {
    $ips = @(& $ADB -P $p devices 2>$null | Select-Object -Skip 1 | % { ($_ -split '\s+')[0] } | ? { $_ -match ':' })
    foreach ($ip in $ips) { & $ADB -P $p disconnect $ip 2>$null | Out-Null }
    if ($ips.Count) { Anotar ("OK  {0} conexión(es) por Wi-Fi cortadas en el {1}" -f $ips.Count, $p) }
  }
}

# Teléfonos USB con el control por red abierto -> adb usb.
# En modo vigilante, como mucho una vez cada 30 min por teléfono (si un programa lo reabre a cada rato,
# no lo reiniciamos sin parar).
$estado = Join-Path $DATOS 'vigilante_usb.txt'
$ultimo = @{}
if (Test-Path $estado) { Get-Content $estado | ? { $_ -match '^(\S+)\s+(\d+)$' } | % { $ultimo[$Matches[1]] = [long]$Matches[2] } }
function Cerrar-Tcp {
  $n = 0
  foreach ($s in @(Get-Lista $PRINCIPAL | ? { $_ -notmatch ':' })) {
    $tcp = ((& $ADB -P $PRINCIPAL -s $s shell getprop service.adb.tcp.port 2>$null) -join '').Trim()
    if (-not $tcp -or $tcp -eq '0' -or $tcp -eq '-1') { continue }
    if ($vigilante -and $ultimo[$s] -and ((Get-Date).Ticks - $ultimo[$s]) -lt [TimeSpan]::FromMinutes(30).Ticks) { continue }
    & $ADB -P $PRINCIPAL -s $s usb 2>$null | Out-Null
    $ultimo[$s] = (Get-Date).Ticks; $n++
    Anotar "OK  $s tenía abierto el control por red (puerto $tcp): cerrado"
  }
  if ($n) {
    try { $ultimo.GetEnumerator() | % { "$($_.Key) $($_.Value)" } | Set-Content $estado -Encoding ASCII } catch {}
  }
  $script:reiniciados = $n
}

if (-not $vigilante) { Write-Output "== Solo USB: todo en el servidor $PRINCIPAL, sin Wi-Fi" }
$script:reiniciados = 0
Cerrar-Extras
Cortar-Red
Cerrar-Tcp
if ($script:reiniciados) {
  # al reiniciarse por USB pueden caer en un servidor extra otra vez
  Start-Sleep 15
  Cortar-Red
  Cerrar-Extras
}

$usb = @(Get-Lista $PRINCIPAL | ? { $_ -notmatch ':' }).Count
if ($vigilante) {
  if ($hechos.Count) {
    $dir = Join-Path $RAIZ 'logs'; New-Item -ItemType Directory -Force $dir | Out-Null
    $txt = ($hechos | % { '[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $_ }) + ('[{0}]   quedan {1} teléfonos USB en el {2}' -f (Get-Date -Format 'HH:mm:ss'), $usb, $PRINCIPAL)
    try { [IO.File]::AppendAllLines((Join-Path $dir ('vigilante_{0}.txt' -f (Get-Date -Format 'yyyy-MM-dd'))), [string[]]$txt, (New-Object Text.UTF8Encoding $true)) } catch {}
  }
} else {
  if (-not $hechos.Count) { Write-Output 'OK  no había nada para arreglar' }
  Write-Output "LISTO Solo USB: $usb teléfonos por USB en el servidor $PRINCIPAL"
}
