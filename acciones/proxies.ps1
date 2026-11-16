# Carga una lista de proxies (ip:puerto:usuario:clave, uno por línea) en orden de casillero.
# Línea 1 -> Tel 01, línea 2 -> Tel 02, ... Prueba cada proxy antes de cargarlo.
param([Parameter(Mandatory)][string]$archivo)
. "$PSScriptRoot\comun.ps1"
Write-Output '== Cargar lista de proxies'
$lineas = @(Get-Content $archivo -Encoding UTF8 | % { $_.Trim() } | ? { $_ -and $_ -notmatch '^#' })
$malForm = $lineas | ? { $_ -notmatch '^\d{1,3}(\.\d{1,3}){3}:\d{1,5}:[^:]+:[^:]+$' }
if ($malForm) { $malForm | % { Write-Output "ERR formato inválido: $_" }; Write-Output 'AVISO formato esperado: ip:puerto:usuario:clave'; exit 1 }
Write-Output "Lista con $($lineas.Count) proxies. Probando cada uno desde la notebook..."

# 1) probar los proxies (en paralelo con curl)
$pruebas = @{}
$jobs = for ($i = 0; $i -lt $lineas.Count; $i++) {
  $p = $lineas[$i] -split ':'
  $psi = New-Object Diagnostics.ProcessStartInfo 'curl.exe', "-s -m 15 --proxy http://$($p[2]):$($p[3])@$($p[0]):$($p[1])/ https://ipv4.webshare.io/"
  $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true; $psi.CreateNoWindow = $true
  @{ i = $i; ip = $p[0]; pr = [Diagnostics.Process]::Start($psi) }
}
foreach ($j in $jobs) { $o = $j.pr.StandardOutput.ReadToEnd().Trim(); $j.pr.WaitForExit(); $pruebas[$j.i] = ($o -match '^\d+\.\d+\.\d+\.\d+$') }
$malos = @($pruebas.Keys | ? { -not $pruebas[$_] } | Sort-Object)
foreach ($i in $malos) { Write-Output ("ERR proxy {0} ({1}) no responde: no se carga" -f ($i + 1), ($lineas[$i] -split ':')[0]) }
Write-Output "$($lineas.Count - $malos.Count) de $($lineas.Count) proxies responden."

# 2) cargar cada uno en el teléfono de su casillero
$tels = @(Get-Telefonos -soloConectados | ? { $_.n -ge 1 -and $_.n -le $lineas.Count -and $pruebas[$_.n - 1] })
Write-Output "Cargando en $($tels.Count) teléfonos (tarda 1-2 minutos)..."
$bloque = {
  param($adb, $t, $x)
  $p = $x.lineas[$t.n - 1] -split ':'
  $o = & powershell -NoProfile -ExecutionPolicy Bypass -File $x.script -s $t.serie -ip $p[0] -port $p[1] -user $p[2] -pass $p[3] -port2 $t.port 2>&1 | Out-String
  $l = ($o -split "`n" | ? { $_ -match '^(OK|ERR) ' } | Select -Last 1)
  if (-not $l) { $l = 'ERR ' + ($o.Trim() -split "`n")[0] }
  @{ ok = $l.StartsWith('OK'); msg = $l.Substring(3).Trim() }
}
$res = Invoke-Paralelo $tels $bloque @{ lineas = $lineas; script = "$PSScriptRoot\cargar_uno.ps1" } 300
Show-Resultado $res 'Cargar proxies'

# 3) guardar la lista nueva (solo las posiciones que se cargaron bien)
$actual = @(); if (Test-Path "$DATOS\proxies.txt") { $actual = @(Get-Content "$DATOS\proxies.txt") }
$n = [Math]::Max($actual.Count, $lineas.Count)
$nueva = for ($i = 0; $i -lt $n; $i++) {
  $okTel = $res | ? { $_.n -eq ($i + 1) -and $_.ok }
  if ($okTel) { $lineas[$i] } elseif ($i -lt $actual.Count) { $actual[$i] } else { '' }
}
$nueva | Set-Content "$DATOS\proxies.txt" -Encoding ascii
Write-Output 'Lista guardada. Siguen: zona horaria y fondos de pantalla...'
& "$PSScriptRoot\hora.ps1" -soloZona
& "$PSScriptRoot\fondos.ps1"
