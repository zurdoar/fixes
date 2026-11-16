# Fecha y hora automáticas + zona horaria según la ubicación del proxy de cada teléfono.
param([switch]$soloZona)
. "$PSScriptRoot\comun.ps1"
Write-Output $(if ($soloZona) { '== Zona horaria según cada proxy' } else { '== Fecha, hora y zona horaria' })
$tels = @(Get-Telefonos -soloConectados)

# zona de cada proxy (se guarda en datos\zonas.txt)
$geo = Get-Geo ($tels | % ip)
$zonas = @{}
if (Test-Path "$DATOS\zonas.txt") { Get-Content "$DATOS\zonas.txt" | ? { $_ -match '^(\S+)\s+(\S+)' } | % { $zonas[$Matches[1]] = $Matches[2] } }
foreach ($t in $tels) {
  $g = $geo[$t.ip]
  if ($g -and $g.status -eq 'success' -and $g.timezone) { $zonas[$t.serie] = $g.timezone; $t.zona = $g.timezone; $t | Add-Member lugar "$($g.city), $($g.regionName) $($g.countryCode)" -Force }
  elseif (-not $t.zona) { $t.zona = 'America/New_York' }
}
$zonas.GetEnumerator() | % { "$($_.Key) $($_.Value)" } | Set-Content "$DATOS\zonas.txt" -Encoding ascii

$bloque = {
  param($adb, $t, $soloZona)
  $s = $t.serie
  function sh($c) { ((& $adb -P $t.port -s $s shell $c 2>$null) -join ' ').Trim() }
  if (-not $soloZona) {
    sh "settings put global auto_time 1; cmd network_time_update_service force_refresh" | Out-Null
  }
  sh "settings put global auto_time_zone 0; service call alarm 3 s16 $($t.zona)" | Out-Null
  $hoy = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd')
  $d = ''
  for ($i = 0; $i -lt 8; $i++) { $d = sh "TZ=UTC date +%Y-%m-%d"; if ($d -eq $hoy) { break }; Start-Sleep 3 }
  if ($d -ne $hoy) { sh "cmd alarm set-time $([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds())" | Out-Null; $d = sh "TZ=UTC date +%Y-%m-%d" }
  $z = sh "getprop persist.sys.timezone"
  $local = sh "date '+%d/%m %H:%M'"
  $lugar = if ($t.lugar) { " ($($t.lugar))" } else { '' }
  @{ ok = ($d -eq $hoy -and $z -eq $t.zona); msg = "$local  $z$lugar" }
}
$res = Invoke-Paralelo $tels $bloque ([bool]$soloZona)
Show-Resultado $res 'Fecha y zona'
