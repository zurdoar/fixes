# Acciones cortas: vertical, optimizar, revertir, inicio
param([ValidateSet('vertical','optimizar','revertir','inicio','memoria')][string]$que)
. "$PSScriptRoot\comun.ps1"
$titulos = @{ vertical = 'Pantallas en vertical'; optimizar = 'Optimizar'; revertir = 'Deshacer optimización'; inicio = 'Ir a la pantalla de inicio'; memoria = 'Liberar memoria' }
Write-Output "== $($titulos[$que])"
$bloque = {
  param($adb, $t, $x)
  $s = $t.serie; $que = $x.que
  switch ($que) {
    'vertical' { & $adb -P $t.port -s $s shell "settings put system accelerometer_rotation 0; settings put system user_rotation 0; wm fixed-to-user-rotation enabled; wm user-rotation lock 0" 2>$null | Out-Null; @{ ok = $true; msg = 'vertical' } }
    'inicio'   { & $adb -P $t.port -s $s shell "input keyevent 3" 2>$null | Out-Null; @{ ok = $true; msg = 'inicio' } }
    'memoria'  {
      # cierra solo procesos en segundo plano (no toca la app en pantalla ni servicios activos como Super Proxy o Droidrun)
      $antes = [int](((& $adb -P $t.port -s $s shell "grep MemAvailable /proc/meminfo" 2>$null) -join '') -replace '\D', '') / 1024
      & $adb -P $t.port -s $s shell "am kill-all" 2>$null | Out-Null
      Start-Sleep 3
      $desp = [int](((& $adb -P $t.port -s $s shell "grep MemAvailable /proc/meminfo" 2>$null) -join '') -replace '\D', '') / 1024
      $vpn = ((& $adb -P $t.port -s $s shell "ls /sys/class/net | grep -c tun" 2>$null) -join '').Trim() -ne '0'
      @{ ok = $vpn; msg = ('RAM libre {0:N0} -> {1:N0} MB{2}' -f $antes, $desp, $(if ($vpn) { '' } else { ' | OJO: proxy apagado' })) }
    }
    default {
      $f = Join-Path $x.dir "$que.sh"
      & $adb -P $t.port -s $s push $f "/data/local/tmp/$que.sh" 2>$null | Out-Null
      $o = ((& $adb -P $t.port -s $s shell "sh /data/local/tmp/$que.sh" 2>$null) -join ' | ') -replace '\s+', ' '
      @{ ok = $true; msg = $o }
    }
  }
}
$res = Invoke-Paralelo (Get-Telefonos -soloConectados) $bloque @{ que = $que; dir = $PSScriptRoot }
Show-Resultado $res $titulos[$que]
