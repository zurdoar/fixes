param([ValidateSet('prender','apagar')][string]$accion = 'prender', [string]$solo = '')
. "$PSScriptRoot\comun.ps1"
Write-Output "== $($accion.ToUpper()) Super Proxy"
$bloque = {
  param($adb, $t, $accion)
  $s = $t.serie
  function sh($c) { (& $adb -P $t.port -s $s shell $c 2>$null) -join "`n" }
  function vpn { (sh "ls /sys/class/net | grep -c tun").Trim() -ne '0' }
  function esperar($quiero, $seg) { for ($i = 0; $i -lt $seg * 2; $i++) { if ((vpn) -eq $quiero) { return $true }; Start-Sleep -Milliseconds 500 }; $false }
  function tocarDesc($xml, $desc) {
    $m = [regex]::Match($xml, "content-desc=`"$desc`"[^>]*bounds=`"\[(\d+),(\d+)\]\[(\d+),(\d+)\]")
    if ($m.Success) { $g = $m.Groups; sh "input tap $([int](([int]$g[1].Value+[int]$g[3].Value)/2)) $([int](([int]$g[2].Value+[int]$g[4].Value)/2))" | Out-Null; return $true }
    $false
  }
  $quiero = ($accion -eq 'prender')
  if ((vpn) -eq $quiero) { return @{ ok = $true; msg = 'ya estaba' } }
  if ($quiero) {
    # está apagado: cerrar la app a la fuerza no corta nada y destraba si quedó colgada
    sh "am force-stop com.scheler.superproxy; appops set com.scheler.superproxy ACTIVATE_VPN allow" | Out-Null
  }
  $boton = if ($quiero) { 'Start' } else { 'Stop' }
  $ok = $false
  if (-not $quiero) {
    # prendido: el reloj de la app no deja leer la pantalla, se toca Stop a ciegas (sin y con publicidad)
    sh "am start -n com.scheler.superproxy/.activity.MainActivity" | Out-Null
    Start-Sleep -Milliseconds 1500
    sh "input tap 540 310" | Out-Null; Start-Sleep -Milliseconds 1200
    foreach ($y in 1697, 1530) { if (-not $ok) { sh "input tap 540 $y" | Out-Null; $ok = esperar $false 4 } }
  }
  for ($i = 0; $i -lt 4 -and -not $ok; $i++) {
    sh "am start -n com.scheler.superproxy/.activity.MainActivity" | Out-Null
    Start-Sleep -Milliseconds 1500
    $xml = sh "timeout 12 uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; cat /sdcard/ui.xml"
    if (tocarDesc $xml $boton) { $ok = esperar $quiero 8; continue }
    # lista de perfiles (después de reiniciar): entrar al perfil
    $m = [regex]::Match($xml, 'content-desc="[^"]*:\d+[^"]*(HTTP|SOCKS)[^"]*"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]')
    if ($m.Success) { $g = $m.Groups; sh "input tap $([int](([int]$g[2].Value+[int]$g[4].Value)/2)) $([int](([int]$g[3].Value+[int]$g[5].Value)/2))" | Out-Null; continue }
    if (-not $xml) { sh "input tap 540 310" | Out-Null; Start-Sleep 1; sh "input tap 540 1530" | Out-Null; $ok = esperar $quiero 6; continue }
    sh "input keyevent 4" | Out-Null
  }
  sh "input keyevent 3" | Out-Null
  if ($ok) { @{ ok = $true; msg = 'listo' } } else { @{ ok = $false; msg = 'no respondió, revisar a mano' } }
}
$tels = Get-Telefonos -soloConectados; if ($solo) { $tels = $tels | ? { $_.serie -eq $solo -or $_.n -eq $solo } }
$res = Invoke-Paralelo $tels $bloque $accion
Show-Resultado $res "Super Proxy $accion"
