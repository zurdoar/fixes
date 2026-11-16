# Genera y pone los fondos negros numerados (número de casillero, proxy y serie).
. "$PSScriptRoot\comun.ps1"
Add-Type -AssemblyName System.Drawing
Write-Output '== Fondos de pantalla numerados'
$dirF = Join-Path $RAIZ 'fondos'; New-Item -ItemType Directory -Force $dirF | Out-Null
$W = 1440; $H = 2960
$verde = [Drawing.Color]::FromArgb(126, 214, 160); $blanco = [Drawing.Color]::FromArgb(240, 240, 235); $gris = [Drawing.Color]::FromArgb(150, 150, 150)
function fuente($n, $px) { try { New-Object Drawing.Font($n, $px, [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel) } catch { New-Object Drawing.Font('Segoe UI', $px, [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel) } }
$centro = New-Object Drawing.StringFormat; $centro.Alignment = 'Center'
function texto($g, $t, $f, $c, $y) { $g.DrawString($t, $f, (New-Object Drawing.SolidBrush $c), (New-Object Drawing.RectangleF(0, $y, $W, 900)), $centro) }

function Nuevo-Fondo($n, $proxy, $serie, $ruta) {
  $bmp = New-Object Drawing.Bitmap $W, $H
  $g = [Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'
  $g.Clear([Drawing.Color]::FromArgb(8, 8, 10))
  # símbolo de paz con un leve brillo
  $cx = 720; $cy = 400; $r = 120
  foreach ($k in 6..1) { $pb = New-Object Drawing.Pen([Drawing.Color]::FromArgb(10, $verde), (16 + $k * 10)); $g.DrawEllipse($pb, $cx - $r, $cy - $r, 2 * $r, 2 * $r) }
  $pen = New-Object Drawing.Pen($verde, 16); $pen.StartCap = 'Round'; $pen.EndCap = 'Round'
  $g.DrawEllipse($pen, $cx - $r, $cy - $r, 2 * $r, 2 * $r)
  $ri = $r - 8
  $g.DrawLine($pen, $cx, $cy - $ri, $cx, $cy + $ri)
  $d = [Math]::Round($ri * 0.7071)
  $g.DrawLine($pen, $cx, $cy, $cx - $d, $cy + $d); $g.DrawLine($pen, $cx, $cy, $cx + $d, $cy + $d)
  texto $g ([string]$CFG.firma) (fuente 'Bahnschrift' 64) $verde 545
  texto $g ('{0:D2}' -f $n) (fuente 'Bahnschrift' 560) $blanco 700
  texto $g "TELÉFONO $n" (fuente 'Bahnschrift' 110) $blanco 1390
  $g.DrawLine((New-Object Drawing.Pen([Drawing.Color]::FromArgb(60, 60, 60), 3)), 460, 1580, 980, 1580)
  $pp = if ($proxy) { 'proxy  ' + (($proxy -split ':')[0..1] -join ':') } else { 'sin proxy' }
  texto $g $pp (fuente 'Consolas' 62) $verde 1620
  texto $g $serie (fuente 'Consolas' 52) $gris 1725
  $g.Dispose(); $bmp.Save($ruta, [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
}

$tels = @(Get-Telefonos -soloConectados | ? { $_.n -ge 1 })
foreach ($t in $tels) { Nuevo-Fondo $t.n $t.proxy $t.serie (Join-Path $dirF ('tel_{0:D2}.png' -f $t.n)) }
$bloque = {
  param($adb, $t, $dirF)
  $f = 'tel_{0:D2}.png' -f $t.n
  & $adb -P $t.port -s $t.serie push (Join-Path $dirF $f) "/sdcard/Pictures/$f" 2>$null | Out-Null
  & $adb -P $t.port -s $t.serie shell "am start -a android.intent.action.ATTACH_DATA -c android.intent.category.DEFAULT -d file:///sdcard/Pictures/$f -t 'image/*' -e mimeType 'image/*' -n org.mistkeith.setwallpaper/.MainActivity >/dev/null 2>&1" 2>$null | Out-Null
  Start-Sleep 3
  & $adb -P $t.port -s $t.serie shell "input keyevent 3" 2>$null | Out-Null
  @{ ok = $true; msg = "fondo $f" }
}
$res = Invoke-Paralelo $tels $bloque $dirF
Show-Resultado $res 'Fondos'
