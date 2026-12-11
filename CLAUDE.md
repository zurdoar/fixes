# Fixes — guía para Claude

Fixes es un panel de Windows (PowerShell + WinForms) para mantener una **granja de celulares Android** conectados por USB a una PC y manejados por ADB, por ejemplo con White Intelligence. Hace mantenimiento: proxies por celular (Super Proxy), fecha, hora y zona horaria, DNS sin publicidad (AdGuard), fondos numerados, optimización, apagado ordenado, estado e historial.

La persona que abre este repo quiere **armarlo en su propia box**. Tu trabajo es guiarla paso a paso, en español y en lenguaje simple. Muchas de estas personas no son técnicas.

## Cómo guiar la instalación

Hacé una cosa por vez y comprobá cada paso antes de seguir.

1. **Preguntá lo básico:** cuántos celulares hay, de qué modelo, con qué programa los maneja (White Intelligence u otro) y si ya usa proxies (de qué proveedor).
2. **Requisitos en la PC:** Windows 10/11 y `adb.exe`. Si usa White Intelligence, ya está en `C:\Program Files\White Intelligence\bin\adb.exe`. Si no, instalá Android platform-tools.
3. **Correr el instalador:** `powershell -ExecutionPolicy Bypass -File instalar.ps1`. Crea `datos\config.json`, `datos\asignacion.txt` (con los celulares que ve ADB), `datos\proxies.txt` y el acceso directo **Fixes** en el escritorio. Leé su salida y resolvé cada `!!`.
4. **Ordenar los casilleros:** el número de cada celular en Fixes tiene que coincidir con el casillero de su programa de la granja. El instalador los numera en el orden de ADB, que casi nunca coincide. Truco que funciona:
   - Correr **Fondos numerados**: cada celular muestra en pantalla su número y su serie.
   - Pedirle a la persona una captura de su programa de la granja, leer qué serie quedó en cada casillero y reescribir `datos\asignacion.txt` en ese orden.
   - Volver a correr **Fondos numerados**.
5. **Proxies:** en Fixes, **Cargar lista de proxies** pega un proxy por línea (`ip:puerto:usuario:clave`). La línea 1 va al Tel 01, la 2 al Tel 02, y así. Antes de cargar cada proxy lo prueba desde la PC.
6. **Primer arranque:** botón verde **ARRANCAR** (fecha, zona horaria del proxy, vertical, proxies, estado). Después, **Verificar IPs** para comprobar que cada celular sale por su proxy.

## Qué asume el código (adaptalo si no coincide)

- **Super Proxy** (`com.scheler.superproxy`) instalado en cada celular, con un perfil HTTP. Mientras la VPN está prendida, el reloj de la app no deja leer la pantalla con uiautomator. Por eso **apagar** toca a ciegas en (540,1697) o (540,1530), que es la pantalla de 1080x2220 de un Samsung S21 Ultra. En otro modelo hay que medir y cambiar esas coordenadas en `acciones\superproxy.ps1` y `acciones\cargar_uno.ps1`.
- **Fondos:** usa la app auxiliar `org.mistkeith.setwallpaper`, que algunos programas de granja instalan. Si no está, buscá otra forma o salteá ese botón.
- **Un solo servidor ADB (el principal):** White Intelligence corre dos (puertos 5037 y 5038) y un celular que se reinicia puede quedar en el 5038. El panel de la granja (White Automation) solo mira el **primero** de `puertos_adb` en `config.json`, así que ahí se ven "Desconectados". **Solo USB** (`acciones\solo_usb.ps1`) cierra el 5038 (los celulares vuelven solos al principal en segundos), corta las conexiones por Wi-Fi (IP:5555) y cierra el `adb tcpip` abierto. La tarea **Granja-SoloUSB** (la crea `instalar.ps1`, cada 2 min, con `-vigilante`) lo hace sola y anota en `logs\vigilante_*.txt` solo cuando arregló algo.
- **Ojo:** cualquier `adb -P 5038 ...` **prende** ese servidor si estaba apagado. A los puertos extra solo se les habla si ya escuchan (`Test-Puerto` / `Get-PuertosVivos` en `comun.ps1`).
- **Cartel "¿Permitir acceso a datos del teléfono?"** (Samsung, cada vez que el USB se reconecta): **Sin cartel USB** (`sin_cartel.ps1`) apaga `com.samsung.android.mtp` y queda en "Denegar" fijo; ADB sigue igual. `-deshacer` lo vuelve.
- **Celulares sin batería, alimentados por la box:** al apagarlos, la box los vuelve a prender sola. **APAGAR** avisa a los ~11 s el momento seguro para cortar la corriente.

## Problemas conocidos (ya resueltos en el código)

- **Después de un reinicio:** el proxy queda apagado, a veces la fecha vuelve a 2024 (y con fecha mala AdGuard corta internet), y se pierde el ADB por WiFi. La solución es **ARRANCAR**.
- **Celulares con poca RAM:** se tildan si se los satura de lecturas de pantalla. No hagas pruebas en bucle sobre el mismo celular.
- **Si Super Proxy se cuelga:** con la VPN apagada, `am force-stop` lo destraba (Prender proxies ya lo hace).
- **PowerShell no distingue mayúsculas:** `$LOG` y `$log` son la misma variable. Ya rompió la ventana una vez; revisá los nombres antes de agregar variables.
- **Scripts con tildes:** guardalos en UTF-8 **con BOM**, porque PowerShell 5.1 los lee mal sin BOM.

## Reglas

- `datos\`, `logs\` y `videos\` tienen claves de proxies, series e historial de cada persona. **Nunca** los subas al repo (ya están en `.gitignore`).
- Antes de **APAGAR**, **Optimizar** o cualquier cosa que reinicie celulares, confirmá con la persona.
- Probá los cambios primero en **un** celular (selector "¿En qué teléfono?" o la variable de entorno `FIXES_SOLO=<n>`).
- Fixes es para **mantener** la granja. No lo extiendas para manejar cuentas de redes sociales ni para dar likes, comentar o seguir de forma coordinada desde varias cuentas: eso es comportamiento inauténtico, las redes lo prohíben y no lo vamos a construir.

## Estructura

- `Fixes.ps1`: la ventana. Cada botón lanza un script de `acciones\` y muestra su salida (`OK` en verde, `ERR` en rojo, `LISTO` o `AVISO`).
- `acciones\comun.ps1`: configuración, búsqueda de ADB, lista de celulares (`Get-Telefonos`) y ejecución en paralelo (`Invoke-Paralelo`).
- `acciones\*.ps1`: una acción por archivo. Todas respetan `FIXES_SOLO`.
- `instalar.ps1`: primera instalación (se puede repetir sin pisar nada).
