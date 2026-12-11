# Saca el cartel "¿Permitir acceso a datos del teléfono?" que sale cada vez que el USB se reconecta.
# Apaga la app de Samsung que lo muestra (com.samsung.android.mtp) = queda siempre en "Denegar".
# El control por ADB sigue igual; solo deja de ofrecer pasar archivos por cable.
# Probado 2026-11-30: con la app prendida, "svc usb setFunctions mtp" abre MtpPopupActivity; apagada, no sale.
# -deshacer: vuelve a prender la app (vuelve el cartel).
param([switch]$deshacer)
. "$PSScriptRoot\comun.ps1"
$titulo = if ($deshacer) { 'Con cartel USB' } else { 'Sin cartel USB' }
Write-Output "== $titulo"
$bloque = {
  param($adb, $t, $x)
  $orden = if ($x) { 'pm enable --user 0 com.samsung.android.mtp' } else { 'pm disable-user --user 0 com.samsung.android.mtp' }
  $o = ((& $adb -P $t.port -s $t.serie shell $orden 2>&1) -join ' ').Trim()
  if ($o -match 'new state:\s*(\S+)') { @{ ok = $true; msg = $(if ($x) { 'cartel prendido' } else { 'sin cartel (Denegar fijo)' }) } }
  else { @{ ok = $false; msg = "no se pudo: $o" } }
}
$res = Invoke-Paralelo (Get-Telefonos -soloConectados) $bloque ([bool]$deshacer) 60
Show-Resultado $res $titulo
