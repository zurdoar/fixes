# FIXES — panel de arreglos para una granja de teléfonos Android manejada por ADB
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$RAIZ = Split-Path -Parent $MyInvocation.MyCommand.Path
$ACC = Join-Path $RAIZ 'acciones'
# configuración de esta instalación (datos\config.json)
$cfgArchivo = Join-Path $RAIZ 'datos\config.json'
$cfg = $null; if (Test-Path $cfgArchivo) { try { $cfg = Get-Content $cfgArchivo -Raw -Encoding UTF8 | ConvertFrom-Json } catch {} }
$NOMBRE = if ($cfg -and $cfg.nombre_granja) { [string]$cfg.nombre_granja } else { 'GRANJA' }
$FIRMA = if ($cfg -and $cfg.firma) { [string]$cfg.firma } else { 'fixes' }
$PUERTO1 = if ($cfg -and $cfg.puertos_adb) { [int]@($cfg.puertos_adb)[0] } else { 5037 }
$asigArchivo = Join-Path $RAIZ 'datos\asignacion.txt'
$CANTIDAD = if (Test-Path $asigArchivo) { @(Get-Content $asigArchivo -Encoding UTF8 | ? { $_ -match '^#\d+\s' }).Count } else { 0 }
$SALIDA = Join-Path $env:TEMP 'fixes_salida.txt'
$HISTORIAL = Join-Path $RAIZ 'logs'
New-Item -ItemType Directory -Force $HISTORIAL | Out-Null
function Archivo-Historial { Join-Path $HISTORIAL ('fixes_{0}.txt' -f (Get-Date -Format 'yyyy-MM-dd')) }
function Guardar-Historial([string]$texto) {
  try { [IO.File]::AppendAllText((Archivo-Historial), $texto + "`r`n", (New-Object Text.UTF8Encoding $true)) } catch {}
}

# ---------- colores y letras ----------
$negro = [Drawing.Color]::FromArgb(14, 14, 16)
$gris = [Drawing.Color]::FromArgb(229, 229, 229)
$grisHover = [Drawing.Color]::FromArgb(210, 210, 210)
$grisBorde = [Drawing.Color]::FromArgb(190, 190, 190)
$verde = [Drawing.Color]::FromArgb(126, 214, 160)
$fBoton = New-Object Drawing.Font('Segoe UI', 10)
$fSeccion = New-Object Drawing.Font('Segoe UI Semibold', 9)
$fLog = New-Object Drawing.Font('Consolas', 10)

# ---------- ícono (símbolo de paz) ----------
function Nuevo-Icono {
  $b = New-Object Drawing.Bitmap 64, 64; $g = [Drawing.Graphics]::FromImage($b); $g.SmoothingMode = 'AntiAlias'
  $g.Clear([Drawing.Color]::Transparent); $g.FillEllipse((New-Object Drawing.SolidBrush $negro), 0, 0, 63, 63)
  $p = New-Object Drawing.Pen($verde, 5); $g.DrawEllipse($p, 10, 10, 43, 43); $g.DrawLine($p, 32, 11, 32, 52); $g.DrawLine($p, 32, 32, 17, 47); $g.DrawLine($p, 32, 32, 47, 47)
  $g.Dispose(); [Drawing.Icon]::FromHandle($b.GetHicon())
}

# ---------- ventana ----------
$form = New-Object Windows.Forms.Form
$form.Text = 'Fixes'; $form.Size = New-Object Drawing.Size(1000, 700); $form.MinimumSize = New-Object Drawing.Size(860, 600)
$form.StartPosition = 'CenterScreen'; $form.BackColor = [Drawing.Color]::White; $form.Icon = Nuevo-Icono

$izq = New-Object Windows.Forms.Panel; $izq.Dock = 'Left'; $izq.Width = 325; $izq.BackColor = [Drawing.Color]::White
$form.Controls.Add($izq)

# encabezado negro
$cab = New-Object Windows.Forms.Panel; $cab.Dock = 'Top'; $cab.Height = 92; $cab.BackColor = $negro
$cab.Add_Paint({
  param($s, $e); $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAlias'
  $g.DrawString('FIXES', (New-Object Drawing.Font('Bahnschrift', 34, [Drawing.FontStyle]::Bold)), [Drawing.Brushes]::White, 14, 6)
  $g.DrawString(("{0}  ·  {1} TELÉFONOS" -f $NOMBRE, $CANTIDAD), (New-Object Drawing.Font('Bahnschrift', 9)), [Drawing.Brushes]::Gainsboro, 18, 62)
  $p = New-Object Drawing.Pen($verde, 3); $g.DrawEllipse($p, 256, 22, 44, 44); $g.DrawLine($p, 278, 23, 278, 65); $g.DrawLine($p, 278, 44, 263, 59); $g.DrawLine($p, 278, 44, 293, 59)
})
$izq.Controls.Add($cab)

$botones = New-Object Windows.Forms.FlowLayoutPanel; $botones.Dock = 'Fill'; $botones.Padding = New-Object Windows.Forms.Padding(12, 8, 8, 8)
$botones.AutoScroll = $true; $botones.FlowDirection = 'LeftToRight'; $botones.WrapContents = $true
$izq.Controls.Add($botones); $botones.BringToFront()

# panel derecho: salida
$der = New-Object Windows.Forms.Panel; $der.Dock = 'Fill'; $der.Padding = New-Object Windows.Forms.Padding(0, 0, 0, 0)
$form.Controls.Add($der); $der.BringToFront()
$barra = New-Object Windows.Forms.Label; $barra.Dock = 'Top'; $barra.Height = 30; $barra.BackColor = $gris
$barra.Font = $fSeccion; $barra.TextAlign = 'MiddleLeft'; $barra.Padding = New-Object Windows.Forms.Padding(10, 0, 0, 0)
$barra.Text = 'Listo. Elegí una acción.'
$log = New-Object Windows.Forms.RichTextBox; $log.Dock = 'Fill'; $log.ReadOnly = $true; $log.BorderStyle = 'None'
$log.BackColor = [Drawing.Color]::FromArgb(20, 20, 22); $log.ForeColor = [Drawing.Color]::Gainsboro; $log.Font = $fLog
$der.Controls.Add($log); $der.Controls.Add($barra)

# aviso grande "cortá la box" (aparece cuando APAGAR termina de apagar los celulares)
$aviso = New-Object Windows.Forms.Label; $aviso.Dock = 'Top'; $aviso.Height = 90; $aviso.Visible = $false
$aviso.BackColor = [Drawing.Color]::FromArgb(205, 45, 45); $aviso.ForeColor = [Drawing.Color]::White
$aviso.Font = New-Object Drawing.Font('Bahnschrift', 18, [Drawing.FontStyle]::Bold); $aviso.TextAlign = 'MiddleCenter'
$der.Controls.Add($aviso); $aviso.BringToFront(); $barra.SendToBack()
$script:cuenta = 0
$relojAviso = New-Object Windows.Forms.Timer; $relojAviso.Interval = 1000
$relojAviso.Add_Tick({
  $script:cuenta--
  if ($script:cuenta -gt 0) { $aviso.Text = "CORTÁ LA BOX AHORA`n$($script:cuenta) s" }
  elseif ($script:cuenta -gt -12) { $aviso.BackColor = [Drawing.Color]::FromArgb(60, 60, 65); $aviso.Text = "La box ya los está arrancando.`nSi no cortaste: esperá y tocá ARRANCAR." }
  else { $relojAviso.Stop(); $aviso.Visible = $false }
})
function Mostrar-Aviso {
  $script:cuenta = 20; $aviso.BackColor = [Drawing.Color]::FromArgb(205, 45, 45)
  $aviso.Text = "CORTÁ LA BOX AHORA`n20 s"; $aviso.Visible = $true
  [Media.SystemSounds]::Exclamation.Play(); $form.Activate(); $relojAviso.Start()
}

function Escribir([string]$linea) {
  $c = [Drawing.Color]::Gainsboro; $f = $fLog
  if ($linea -match '^OK ') { $c = $verde }
  elseif ($linea -match '^ERR') { $c = [Drawing.Color]::FromArgb(255, 110, 110) }
  elseif ($linea -match '^AVISO') { $c = [Drawing.Color]::FromArgb(255, 190, 90) }
  elseif ($linea -match '^LISTO') { $c = $verde; $f = New-Object Drawing.Font('Consolas', 10, [Drawing.FontStyle]::Bold) }
  elseif ($linea -match '^CORTAR') { $c = [Drawing.Color]::FromArgb(255, 110, 110); $f = New-Object Drawing.Font('Consolas', 11, [Drawing.FontStyle]::Bold); $linea = $linea.Substring(7); Mostrar-Aviso }
  elseif ($linea -match '^==') { $c = [Drawing.Color]::White; $f = New-Object Drawing.Font('Consolas', 11, [Drawing.FontStyle]::Bold); $linea = "`n" + $linea }
  $log.SelectionStart = $log.TextLength; $log.SelectionLength = 0
  $log.SelectionColor = $c; $log.SelectionFont = $f
  $log.AppendText($linea + "`n"); $log.ScrollToCaret()
}

# ---------- ejecutar acciones ----------
$script:proc = $null; $script:pos = 0; $script:reloj = $null
$todos = New-Object System.Collections.ArrayList
$timer = New-Object Windows.Forms.Timer; $timer.Interval = 300
$timer.Add_Tick({
  if (Test-Path $SALIDA) {
    try {
      $fs = [IO.File]::Open($SALIDA, 'Open', 'Read', 'ReadWrite')
      $fs.Seek($script:pos, 'Begin') | Out-Null
      $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8); $nuevo = $sr.ReadToEnd(); $script:pos = $fs.Position; $sr.Close()
      if ($nuevo) { $nuevo.TrimStart([char]0xFEFF) -split "`r?`n" | ? { $_.Trim() } | % { $script:lineas++; Escribir $_; Guardar-Historial ('  ' + $_) } }
    } catch {}
  }
  if ($script:proc -and $script:proc.HasExited) {
    $timer.Stop()
    if (-not $script:lineas) {
      $err = ''; try { $err = $script:proc.StandardError.ReadToEnd().Trim() } catch {}
      $m = "ERR la acción terminó sin mostrar nada (código {0}). {1}" -f $script:proc.ExitCode, $err
      Escribir $m; Guardar-Historial ('  ' + $m)
    }
    Guardar-Historial ('  -- terminó en {0:N0} s' -f $script:reloj.Elapsed.TotalSeconds)
    Guardar-Historial ''
    $script:proc = $null
    $todos | % { $_.Enabled = $true }
    $barra.Text = "Terminado en {0:N0} s." -f $script:reloj.Elapsed.TotalSeconds
  }
})
function Correr([string]$titulo, [string]$script, [string]$argumentos = '') {
  if ($script:proc) { return }
  $todos | % { $_.Enabled = $false }
  $sel = [string]$combo.SelectedItem
  $env:FIXES_SOLO = if ($sel -match '^Tel (\d+)') { [string][int]$Matches[1] } else { '' }
  $donde = if ($env:FIXES_SOLO) { $sel } else { 'todos los teléfonos' }
  $barra.Text = "Trabajando: $titulo en $donde ..."
  Escribir "== $titulo  ->  $donde"
  Guardar-Historial ('[{0}] {1}  ->  {2}' -f (Get-Date -Format 'HH:mm:ss'), $titulo, $donde)
  Remove-Item $SALIDA -ErrorAction SilentlyContinue; $script:pos = 0; $script:lineas = 0
  # PowerShell directo (sin cmd): la salida va a un archivo UTF-8 que la ventana va leyendo
  $orden = "& '$ACC\$script' $argumentos 2>&1 | Out-File -FilePath '$SALIDA' -Encoding utf8 -Width 400"
  $psi = New-Object Diagnostics.ProcessStartInfo 'powershell.exe', "-NoProfile -ExecutionPolicy Bypass -Command `"$orden`""
  $psi.CreateNoWindow = $true; $psi.UseShellExecute = $false; $psi.RedirectStandardError = $true
  $psi.WorkingDirectory = $ACC
  $script:reloj = [Diagnostics.Stopwatch]::StartNew()
  try { $script:proc = [Diagnostics.Process]::Start($psi) }
  catch { Escribir "ERR no pude arrancar la acción: $($_.Exception.Message)"; $script:proc = $null; $todos | % { $_.Enabled = $true }; return }
  $timer.Start()
}

# ---------- botones ----------
function Seccion([string]$t) {
  $l = New-Object Windows.Forms.Label; $l.Text = $t.ToUpper(); $l.Font = $fSeccion; $l.ForeColor = [Drawing.Color]::DimGray
  $l.Size = New-Object Drawing.Size(270, 26); $l.TextAlign = 'BottomLeft'; $botones.Controls.Add($l)
}
function Boton([string]$t, [scriptblock]$accion, [int]$ancho = 132) {
  $b = New-Object Windows.Forms.Button; $b.Text = $t; $b.Font = $fBoton
  $b.Size = New-Object Drawing.Size($ancho, 36); $b.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 3)
  $b.FlatStyle = 'Flat'; $b.BackColor = $gris; $b.FlatAppearance.BorderColor = $grisBorde; $b.FlatAppearance.MouseOverBackColor = $grisHover
  $b.Cursor = 'Hand'; $b.Add_Click($accion)
  $botones.Controls.Add($b); [void]$todos.Add($b)
}

function BotonGrande([string]$t, [Drawing.Color]$fondo, [Drawing.Color]$hover, [scriptblock]$accion) {
  $b = New-Object Windows.Forms.Button; $b.Text = $t
  $b.Font = New-Object Drawing.Font('Bahnschrift', 14, [Drawing.FontStyle]::Bold)
  $b.Size = New-Object Drawing.Size(276, 52); $b.Margin = New-Object Windows.Forms.Padding(0, 6, 6, 2)
  $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 0; $b.BackColor = $fondo; $b.ForeColor = [Drawing.Color]::White
  $b.FlatAppearance.MouseOverBackColor = $hover; $b.Cursor = 'Hand'; $b.Add_Click($accion)
  $botones.Controls.Add($b); [void]$todos.Add($b)
}
Seccion 'Al prender / apagar la PC'
BotonGrande '▶   ARRANCAR' ([Drawing.Color]::FromArgb(46, 160, 90)) ([Drawing.Color]::FromArgb(36, 135, 75)) {
  Correr 'ARRANCAR (fecha, zona, vertical, proxies)' 'arrancar.ps1'
}
$ayuda = New-Object Windows.Forms.Label; $ayuda.Size = New-Object Drawing.Size(276, 18); $ayuda.ForeColor = [Drawing.Color]::Gray
$ayuda.Font = New-Object Drawing.Font('Segoe UI', 8); $ayuda.Text = 'solo USB · sin cartel · hora · zona · vertical · proxies'
$botones.Controls.Add($ayuda)
BotonGrande '■   APAGAR' $negro ([Drawing.Color]::FromArgb(50, 50, 55)) {
  $sel = [string]$combo.SelectedItem
  $que = if ($sel -match '^Tel') { $sel } else { 'LOS 20 CELULARES' }
  $r = [Windows.Forms.MessageBox]::Show($form, "¿Apagar $que?`n`nSe apagan de forma ordenada. Unos 10 segundos después Fixes te avisa en rojo: ese es el momento seguro para cortar la box.`n`nSi no cortás la box, se reinician solos (después tocá ARRANCAR).", 'Apagar celulares', 'YesNo', 'Warning', 'Button2')
  if ($r -eq 'Yes') { Correr 'APAGAR celulares' 'apagar_tels.ps1' }
}

Seccion 'Grabar pantalla'
$script:grab = $null; $script:grabArchivo = ''
$grabBtn = New-Object Windows.Forms.Button; $grabBtn.Text = '●   Grabar pantalla'; $grabBtn.Font = New-Object Drawing.Font('Segoe UI Semibold', 11)
$grabBtn.Size = New-Object Drawing.Size(276, 40); $grabBtn.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 3)
$grabBtn.FlatStyle = 'Flat'; $grabBtn.BackColor = $gris; $grabBtn.FlatAppearance.BorderColor = $grisBorde; $grabBtn.Cursor = 'Hand'
function Detener-Grabacion {
  if (-not $script:grab) { return }
  try { $script:grab.StandardInput.Write('q'); $script:grab.StandardInput.Flush() } catch {}
  if (-not $script:grab.WaitForExit(15000)) { try { $script:grab.Kill() } catch {} }
  $script:grab = $null
  $grabBtn.Text = '●   Grabar pantalla'; $grabBtn.BackColor = $gris; $grabBtn.ForeColor = [Drawing.Color]::Black
  if (Test-Path $script:grabArchivo) {
    $mb = (Get-Item $script:grabArchivo).Length / 1MB
    $m = 'LISTO video guardado ({0:N1} MB): {1}' -f $mb, $script:grabArchivo
    Escribir $m; Guardar-Historial ('[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $m)
    Start-Process explorer.exe "/select,`"$script:grabArchivo`""
  } else { Escribir 'ERR la grabación no generó el video' }
}
$grabBtn.Add_Click({
  if ($script:grab) { Detener-Grabacion; return }
  $ff = Join-Path $RAIZ 'tools\ffmpeg.exe'
  if (-not (Test-Path $ff)) { $c = Get-Command ffmpeg -EA 0; if ($c) { $ff = $c.Source } }
  if (-not (Test-Path $ff)) { Escribir "ERR falta el grabador: $ff"; return }
  $dirV = Join-Path $RAIZ 'videos'; New-Item -ItemType Directory -Force $dirV | Out-Null
  $script:grabArchivo = Join-Path $dirV ('grabacion_{0}.mp4' -f (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'))
  $arg = "-y -loglevel error -nostats -f gdigrab -framerate 15 -draw_mouse 1 -i desktop -vf `"scale=trunc(iw/2)*2:trunc(ih/2)*2`" -c:v libx264 -preset veryfast -crf 24 -pix_fmt yuv420p `"$script:grabArchivo`""
  $psi = New-Object Diagnostics.ProcessStartInfo $ff, $arg
  $psi.UseShellExecute = $false; $psi.RedirectStandardInput = $true; $psi.CreateNoWindow = $true
  try { $script:grab = [Diagnostics.Process]::Start($psi) } catch { Escribir "ERR no pude empezar a grabar: $($_.Exception.Message)"; return }
  $grabBtn.Text = '■   Detener grabación'; $grabBtn.BackColor = [Drawing.Color]::FromArgb(205, 45, 45); $grabBtn.ForeColor = [Drawing.Color]::White
  Escribir '== Grabando la pantalla... tocá "Detener grabación" para terminar'
})
$botones.Controls.Add($grabBtn)   # no va en $todos: tiene que poder frenarse mientras corre otra acción
$form.Add_FormClosing({ Detener-Grabacion })

Seccion '¿En qué teléfono?'
$combo = New-Object Windows.Forms.ComboBox; $combo.DropDownStyle = 'DropDownList'; $combo.Font = $fBoton
$combo.Size = New-Object Drawing.Size(270, 30); $combo.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 3)
$combo.FlatStyle = 'Flat'; $combo.BackColor = $gris
[void]$combo.Items.Add('Todos los teléfonos')
$asig = Join-Path $RAIZ 'datos\asignacion.txt'
if (Test-Path $asig) {
  Get-Content $asig -Encoding UTF8 | ? { $_ -match '^#(\d+)\s+\S+\s+->\s+(\S+)' } | % { [void]$combo.Items.Add(('Tel {0:D2}   ({1})' -f [int]$Matches[1], $Matches[2])) }
}
$combo.SelectedIndex = 0
$botones.Controls.Add($combo); [void]$todos.Add($combo)

Seccion 'USB (la box)'
Boton "Solo USB  ·  todos en el $PUERTO1" { Correr "Solo USB (servidor $PUERTO1, sin Wi-Fi)" 'solo_usb.ps1' } 270
Boton 'Sin cartel USB' { Correr 'Sin cartel USB (Denegar fijo)' 'sin_cartel.ps1' }
Boton 'Con cartel USB' { Correr 'Con cartel USB' 'sin_cartel.ps1' '-deshacer' }
Boton 'Ver vigilante' {
  $f = Join-Path $HISTORIAL ('vigilante_{0}.txt' -f (Get-Date -Format 'yyyy-MM-dd'))
  if (-not (Test-Path $f)) { [IO.File]::WriteAllText($f, "Hoy el vigilante (tarea Granja-SoloUSB, cada 2 min) no tuvo que arreglar nada.`r`n", (New-Object Text.UTF8Encoding $true)) }
  Start-Process notepad.exe $f
} 270

Seccion 'Proxies'
Boton '▶  Prender proxies' { Correr 'Prender proxies' 'superproxy.ps1' '-accion prender' }
Boton '■  Apagar proxies' { Correr 'Apagar proxies' 'superproxy.ps1' '-accion apagar' }
Boton '＋  Cargar lista de proxies…' {
  $d = New-Object Windows.Forms.Form; $d.Text = 'Cargar lista de proxies'; $d.Size = New-Object Drawing.Size(560, 520); $d.StartPosition = 'CenterParent'; $d.Icon = $form.Icon
  $i = New-Object Windows.Forms.Label; $i.Dock = 'Top'; $i.Height = 52; $i.Padding = New-Object Windows.Forms.Padding(8)
  $i.Text = "Pegá un proxy por línea:  ip:puerto:usuario:clave`nLa línea 1 va al Tel 01, la 2 al Tel 02, y así. Se prueba cada uno antes de cargarlo."
  $tb = New-Object Windows.Forms.TextBox; $tb.Multiline = $true; $tb.ScrollBars = 'Vertical'; $tb.Dock = 'Fill'; $tb.Font = $fLog
  $ok = New-Object Windows.Forms.Button; $ok.Text = 'Cargar en los teléfonos'; $ok.Dock = 'Bottom'; $ok.Height = 40; $ok.FlatStyle = 'Flat'; $ok.BackColor = $gris
  $ok.Add_Click({ $d.Tag = $tb.Text; $d.Close() })
  $d.Controls.Add($tb); $d.Controls.Add($i); $d.Controls.Add($ok)
  [void]$d.ShowDialog($form)
  if ($d.Tag -and $d.Tag.Trim()) {
    $f = Join-Path $RAIZ 'datos\lista_nueva.txt'; [IO.File]::WriteAllText($f, $d.Tag, (New-Object Text.UTF8Encoding $false))
    Correr 'Cargar lista de proxies' 'proxies.ps1' "-archivo '$f'"
  }
} 270
Boton '✓  Verificar IPs (Chrome)' { Correr 'Verificar IPs' 'estado.ps1' '-ips' } 270

Seccion 'Red, fecha y hora'
Boton 'AdGuard ON' { Correr 'Poner AdGuard' 'adguard.ps1' }
Boton 'AdGuard OFF' { Correr 'Quitar AdGuard' 'adguard.ps1' '-quitar' }
Boton 'Fecha y hora' { Correr 'Fecha y hora' 'hora.ps1' }
Boton 'Zona EE.UU.' { Correr 'Zona horaria del proxy' 'hora.ps1' '-soloZona' }

Seccion 'Teléfonos'
Boton '♻  Liberar memoria' { Correr 'Liberar memoria' 'simples.ps1' '-que memoria' } 270
Boton 'Estado' { Correr 'Estado' 'estado.ps1' }
Boton 'Ir al inicio' { Correr 'Ir al inicio' 'simples.ps1' '-que inicio' }
Boton 'Fondos numerados' { Correr 'Fondos' 'fondos.ps1' }
Boton 'Vertical' { Correr 'Vertical' 'simples.ps1' '-que vertical' }
Boton 'Optimizar' { Correr 'Optimizar' 'simples.ps1' '-que optimizar' }
Boton 'Deshacer optim.' { Correr 'Deshacer optimización' 'simples.ps1' '-que revertir' }

Seccion 'Historial'
Boton 'Ver historial' {
  $f = Archivo-Historial
  if (-not (Test-Path $f)) { Guardar-Historial ('[{0}] (historial vacío)' -f (Get-Date -Format 'HH:mm:ss')) }
  Start-Process notepad.exe $f
}
Boton 'Carpeta' { Start-Process explorer.exe $HISTORIAL }

$pie = New-Object Windows.Forms.Label; $pie.Text = $FIRMA; $pie.ForeColor = [Drawing.Color]::Silver; $pie.Font = $fSeccion
$pie.Dock = 'Bottom'; $pie.Height = 24; $pie.TextAlign = 'MiddleCenter'; $izq.Controls.Add($pie)

Escribir '== Fixes'
Escribir 'Cada botón trabaja en todos los teléfonos conectados al mismo tiempo.'
Escribir 'Verde = salió bien · Rojo = revisar ese teléfono.'
[void]$form.ShowDialog()
