# Instalador de Fixes: prepara la configuración, la lista de celulares y el acceso directo.
# Uso: powershell -ExecutionPolicy Bypass -File instalar.ps1
# Se puede correr de nuevo sin miedo: no pisa lo que ya existe.
$ErrorActionPreference = 'Continue'
$RAIZ = Split-Path -Parent $MyInvocation.MyCommand.Path
$DATOS = Join-Path $RAIZ 'datos'
New-Item -ItemType Directory -Force $DATOS, (Join-Path $RAIZ 'logs'), (Join-Path $RAIZ 'tools') | Out-Null
function Paso($t) { Write-Host "`n== $t" -ForegroundColor Cyan }
function Bien($t) { Write-Host "  OK  $t" -ForegroundColor Green }
function Ojo($t) { Write-Host "  !!  $t" -ForegroundColor Yellow }

# 1) ADB
Paso 'Buscando adb.exe'
$cands = @('C:\Program Files\White Intelligence\bin\adb.exe', "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe", (Get-Command adb -EA 0).Source)
$adb = $cands | ? { $_ -and (Test-Path $_) } | Select -First 1
if ($adb) { Bien $adb } else { Ojo 'No encontré adb.exe. Instalá Android platform-tools o poné la ruta en datos\config.json' }

# 2) Configuración
Paso 'Configuración (datos\config.json)'
$cfgF = Join-Path $DATOS 'config.json'
if (Test-Path $cfgF) { Bien 'ya existe, no la toco' }
else {
  $cfg = [ordered]@{ adb = [string]$adb; puertos_adb = @(5037, 5038); nombre_granja = 'GRANJA'; firma = 'fixes' }
  ($cfg | ConvertTo-Json) | Set-Content $cfgF -Encoding UTF8
  Bien 'creada. Podés cambiar nombre_granja y firma (aparecen en la ventana y en los fondos)'
}
$cfg = Get-Content $cfgF -Raw -Encoding UTF8 | ConvertFrom-Json

# 3) Celulares conectados
Paso 'Celulares conectados por ADB'
$series = @()
if ($adb) {
  foreach ($p in @($cfg.puertos_adb)) {
    & $adb -P $p devices 2>$null | Select-String '^\S+\s+device$' | % { ($_ -split '\s+')[0] } | ? { $_ -notmatch ':' -and $_ -notin $series } | % { $series += $_ }
  }
}
if ($series.Count) { Bien "$($series.Count) celulares: $($series -join ', ')" } else { Ojo 'No veo celulares. Revisá cables y la depuración USB, y volvé a correr el instalador.' }

# 4) Lista de celulares (número de casillero -> serie -> proxy)
Paso 'Lista de celulares (datos\asignacion.txt)'
$asigF = Join-Path $DATOS 'asignacion.txt'
if (Test-Path $asigF) { Bien 'ya existe, no la toco' }
elseif ($series.Count) {
  $l = @('# Número = casillero en tu programa de la granja. Formato: #N  serie  ->  ip:puerto del proxy (o sin-proxy)')
  for ($i = 0; $i -lt $series.Count; $i++) { $l += ('#{0}  {1}  ->  sin-proxy' -f ($i + 1), $series[$i]) }
  $l | Set-Content $asigF -Encoding UTF8
  Bien "creada con $($series.Count) celulares, en el orden en que los ve ADB"
  Ojo 'Ese orden puede no coincidir con los casilleros de tu programa: ajustalo (Claude te ayuda, ver CLAUDE.md)'
} else { Ojo 'No la creo porque no hay celulares conectados' }

# 5) Proxies
Paso 'Proxies (datos\proxies.txt)'
$proxF = Join-Path $DATOS 'proxies.txt'
if (Test-Path $proxF) { Bien 'ya existe, no la toco' } else { New-Item -ItemType File $proxF | Out-Null; Bien 'creado vacío: se llena desde Fixes con "Cargar lista de proxies"' }

# 6) Grabador de pantalla (opcional)
Paso 'Grabador de pantalla (ffmpeg, opcional)'
if ((Test-Path (Join-Path $RAIZ 'tools\ffmpeg.exe')) -or (Get-Command ffmpeg -EA 0)) { Bien 'ffmpeg encontrado' }
else { Ojo 'No hay ffmpeg: el botón Grabar pantalla no va a andar. Se instala con:  winget install Gyan.FFmpeg' }

# 7) Acceso directo
Paso 'Acceso directo en el escritorio'
$esc = [Environment]::GetFolderPath('Desktop')
$w = New-Object -ComObject WScript.Shell
$lnk = $w.CreateShortcut((Join-Path $esc 'Fixes.lnk'))
$lnk.TargetPath = 'powershell.exe'
$lnk.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$RAIZ\Fixes.ps1`""
$lnk.IconLocation = (Join-Path $RAIZ 'fixes.ico'); $lnk.WorkingDirectory = $RAIZ; $lnk.Save()
Bien (Join-Path $esc 'Fixes.lnk')

Write-Host "`nListo. Abrí Fixes desde el escritorio y tocá ESTADO para probar." -ForegroundColor Green
