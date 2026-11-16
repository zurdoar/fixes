# Carga un proxy en Super Proxy de UN teléfono y lo prende. Imprime una línea: OK ... / ERR ...
param([string]$s, [string]$ip, [string]$port, [string]$user, [string]$pass, [string]$proto = 'HTTP', [int]$port2 = 5037)
$ErrorActionPreference = 'Continue'
. "$PSScriptRoot\comun.ps1"; $adb = $ADB
function sh($c, $ms = 500) { & $adb -P $port2 -s $s shell $c 2>$null | Out-Null; Start-Sleep -Milliseconds $ms }
function vpn { ((& $adb -P $port2 -s $s shell "ls /sys/class/net | grep -c tun") -join '').Trim() -ne '0' }
function nodos {
  $txt = (& $adb -P $port2 -s $s shell "timeout 12 uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; cat /sdcard/ui.xml" 2>$null) -join ''
  try { [xml]$x = $txt; @($x.SelectNodes('//node')) } catch { @() }
}
function caja($n) { $b = [regex]::Matches($n.bounds, '\d+') | % { [int]$_.Value }; @{ x1 = $b[0]; y1 = $b[1]; x2 = $b[2]; y2 = $b[3]; cx = [int](($b[0] + $b[2]) / 2); cy = [int](($b[1] + $b[3]) / 2) } }
function tocar($n) { $b = caja $n; sh "input tap $($b.cx) $($b.cy)" 900 }
function porDesc($ns, $d) { $ns | ? { $_.'content-desc' -eq $d } | Select -First 1 }
function botonArribaDerecha($ns) { $ns | ? { $_.class -eq 'android.widget.Button' -and $_.clickable -eq 'true' } | ? { $b = caja $_; $b.y2 -le 220 -and $b.x1 -gt 800 } | Select -First 1 }
function editables { @(nodos | ? { $_.class -eq 'android.widget.EditText' }) }
function fin($ok, $msg) {
  if (-not $ok) { & $adb -P $port2 -s $s shell "screencap -p /sdcard/fixes_error.png" 2>$null | Out-Null }
  sh "input keyevent 3" 200; if ($ok) { "OK $msg" } else { "ERR $msg" }; exit
}

# 1) abrir la app, apagar si está prendido, entrar al perfil
sh "am start -n com.scheler.superproxy/.activity.MainActivity" 1500
if (vpn) {
  # prendido: el reloj de la app no deja leer la pantalla, se toca Stop a ciegas (sin y con publicidad)
  sh "input tap 540 310" 1200
  foreach ($y in 1697, 1530) {
    if (-not (vpn)) { break }
    sh "input tap 540 $y" 400
    for ($i = 0; $i -lt 8 -and (vpn); $i++) { Start-Sleep -Milliseconds 500 }
  }
  if (vpn) { fin $false 'no pude apagarlo para editar' }
  Start-Sleep 1
}
$ns = nodos
if (-not (porDesc $ns 'Start')) {
  $perfil = $ns | ? { $_.'content-desc' -match ':\d+' } | Select -First 1
  if ($perfil) { tocar $perfil; $ns = nodos }
}
# 2) modo edición (lápiz)
$lapiz = botonArribaDerecha $ns
if (-not $lapiz) { fin $false 'no encuentro el botón de editar' }
tocar $lapiz
$eds = editables
if ($eds.Count -lt 5) { tocar $lapiz; $eds = editables }
if ($eds.Count -lt 5) { fin $false "no entra en edición (veo $($eds.Count) campos)" }

# 3) campos por orden: 0 nombre, 1 servidor, 2 puerto, 3 usuario, 4 clave
$valores = @{ 1 = $ip; 2 = $port; 3 = $user; 4 = $pass }
foreach ($i in 1, 2, 3, 4) {
  $eds = editables
  if ($eds.Count -lt 5) { fin $false "se perdieron los campos en el $i" }
  $b = caja $eds[$i]
  sh "input tap $($b.cx) $($b.y1 + 50)"
  sh "input keycombination 113 29"
  sh "input keyevent 67"
  $v = $valores[$i] -replace "'", ''
  sh "input text '$v'" 700
  sh "input keyevent 111"
}
# 4) comprobar lo escrito (la clave se ve como puntos: se cuenta el largo)
$eds = editables
$leido = @($eds | % { $_.text })
if ($leido[1] -ne $ip -or $leido[2] -ne $port -or $leido[3] -ne $user -or $leido[4].Length -ne $pass.Length) {
  fin $false ("quedó mal escrito: {0}:{1} {2}" -f $leido[1], $leido[2], $leido[3])
}
# 5) guardar y prender
tocar (botonArribaDerecha (nodos))
Start-Sleep 1
sh "appops set com.scheler.superproxy ACTIVATE_VPN allow"
$ns = nodos
$start = porDesc $ns 'Start'
if ($start) { tocar $start }
else {
  # sin lectura de pantalla: Start está en 1697 (sin publicidad) o en 1530 (con publicidad)
  if (porDesc $ns 'Stop') { fin $false 'quedó prendido sin guardar?' }
  sh "input tap 540 1697" 1500
  if (-not (vpn)) { sh "input tap 540 1530" 1500 }
}
for ($i = 0; $i -lt 16 -and -not (vpn); $i++) { Start-Sleep -Milliseconds 500 }
if (vpn) { fin $true "$ip`:$port cargado y prendido" } else { fin $false "$ip`:$port cargado pero no prende" }
