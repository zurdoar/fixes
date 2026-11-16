# Estado de cada teléfono. Con -ips abre Chrome en cada uno y compara la IP de salida con su proxy.
param([switch]$ips)
. "$PSScriptRoot\comun.ps1"
Write-Output $(if ($ips) { '== Verificar IP de salida (abre Chrome)' } else { '== Estado de los teléfonos' })
$tels = @(Get-Telefonos)
$fuera = @($tels | ? { -not $_.conectado -and $_.n })
foreach ($t in $fuera) { Write-Output ("ERR  Tel {0:D2}  desconectado ({1})" -f $t.n, $t.serie) }
$bloque = {
  param($adb, $t, $ips)
  $s = $t.serie
  $o = (& $adb -P $t.port -s $s shell "ls /sys/class/net | grep -c tun; date +%Y; getprop persist.sys.timezone; settings get global private_dns_mode; grep MemAvailable /proc/meminfo | tr -s ' ' | cut -d' ' -f2" 2>$null)
  $vpn = $o[0].Trim() -ne '0'; $anio = [int]$o[1]; $zona = $o[2].Trim(); $dns = $o[3].Trim(); $ram = [int]($o[4].Trim()) / 1024
  $partes = @(
    $(if ($vpn) { 'proxy ON' } else { 'proxy APAGADO' }),
    $(if ($anio -ge 2025) { 'fecha ok' } else { "FECHA MAL ($anio)" }),
    ($zona -replace 'America/', ''),
    $(if ($dns -eq 'hostname') { 'AdGuard' } else { 'DNS normal' }),
    ('RAM libre {0:N0} MB' -f $ram)
  )
  $ok = $vpn -and $anio -ge 2025
  if ($ips) {
    & $adb -P $t.port -s $s shell "am start -a android.intent.action.VIEW -d 'https://ipv4.webshare.io/?n=$(Get-Random)' -p com.android.chrome" 2>$null | Out-Null
    $ip = $null
    for ($k = 0; $k -lt 8 -and -not $ip; $k++) {
      Start-Sleep 3
      $xml = (& $adb -P $t.port -s $s shell "timeout 10 uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; cat /sdcard/ui.xml" 2>$null) -join ''
      $m = [regex]::Match($xml, 'text="(\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})"'); if ($m.Success) { $ip = $m.Groups[1].Value }
    }
    & $adb -P $t.port -s $s shell "input keyevent 3" 2>$null | Out-Null
    if ($ip -eq $t.ip) { $partes += "sale por $ip" } else { $partes += "SALE POR $ip (esperada $($t.ip))"; $ok = $false }
  }
  @{ ok = $ok; msg = ($partes -join ' | ') }
}
$res = Invoke-Paralelo ($tels | ? conectado) $bloque ([bool]$ips)
Show-Resultado $res 'Estado'
