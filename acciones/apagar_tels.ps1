# Apaga los celulares de forma ordenada y avisa el momento seguro para cortar la box.
# Medido en la granja: la conexión se corta a los 1-2 s, el celular termina de apagarse ~10 s
# y la box lo vuelve a arrancar (Android aparece por USB ~38 s). Ventana segura: 10 a 30 s.
. "$PSScriptRoot\comun.ps1"
Write-Output '== APAGAR celulares'
$t0 = Get-Date
$bloque = {
  param($adb, $t, $x)
  $s = $t.serie
  & $adb -P $t.port -s $s shell "input keyevent 3; sync; reboot -p" 2>$null | Out-Null
  for ($i = 0; $i -lt 20; $i++) {
    Start-Sleep 1
    $sigue = $false
    foreach ($p in $x) { if ((& $adb -P $p devices 2>$null) -match "$s\s+device") { $sigue = $true } }
    if (-not $sigue) { return @{ ok = $true; msg = "apagándose ($($i + 1) s)" } }
  }
  @{ ok = $false; msg = 'sigue prendido: no respondió al apagado' }
}
# servidores ADB a revisar: el principal y los extra que ya estén prendidos (preguntarle a uno apagado lo prende)
$res = Invoke-Paralelo (Get-Telefonos -soloConectados) $bloque @(Get-PuertosVivos)
Show-Resultado $res 'Apagar celulares'
# esperar a que terminen de apagarse (unos 10 s desde la orden)
$falta = 10 - [int]((Get-Date) - $t0).TotalSeconds
if ($falta -gt 0) { Start-Sleep $falta }
Write-Output 'CORTAR Ahora podés cortar la box: los celulares están apagados. Tenés unos 20 segundos antes de que la box los vuelva a arrancar.'
Write-Output 'Si no cortás, se reinician solos: cuando vuelvan, tocá ARRANCAR.'
