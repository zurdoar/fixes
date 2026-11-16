param([switch]$quitar)
. "$PSScriptRoot\comun.ps1"
Write-Output $(if ($quitar) { '== Quitar AdGuard (DNS normal)' } else { '== Poner AdGuard (sin publicidad)' })
$bloque = {
  param($adb, $t, $quitar)
  $s = $t.serie
  if ($quitar) {
    & $adb -P $t.port -s $s shell "settings delete global private_dns_mode; settings delete global private_dns_specifier" 2>$null | Out-Null
    return @{ ok = $true; msg = 'DNS normal' }
  }
  $f = ((& $adb -P $t.port -s $s shell "date +%Y") -join '').Trim()
  if ([int]$f -lt 2025) { return @{ ok = $false; msg = "fecha mal ($f): usar 'Poner hora' primero" } }
  & $adb -P $t.port -s $s shell "settings put global private_dns_specifier dns.adguard-dns.com; settings put global private_dns_mode hostname" 2>$null | Out-Null
  Start-Sleep 6
  $roto = ((& $adb -P $t.port -s $s shell "dumpsys connectivity | grep -c PrivateDnsBroken") -join '').Trim()
  if ($roto -ne '0') {
    & $adb -P $t.port -s $s shell "settings delete global private_dns_mode; settings delete global private_dns_specifier" 2>$null | Out-Null
    return @{ ok = $false; msg = 'AdGuard no conecta: lo saqué para no cortar internet' }
  }
  @{ ok = $true; msg = 'AdGuard puesto' }
}
$res = Invoke-Paralelo (Get-Telefonos -soloConectados) $bloque ([bool]$quitar)
Show-Resultado $res 'AdGuard'
