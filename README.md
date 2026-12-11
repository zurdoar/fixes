# FIXES

Panel para Windows que mantiene en orden una **granja de celulares Android** conectados por USB y manejados por ADB, por ejemplo con White Intelligence. Cada botón trabaja en todos los celulares a la vez, o en uno solo si lo elegís.

| Botón | Qué hace |
|---|---|
| **ARRANCAR** (verde) | Lo que se hace al prender la PC: solo USB, sin cartel USB, fecha y hora, zona horaria según el proxy, pantallas en vertical, proxies prendidos y estado |
| Solo USB | Deja todos los celulares por USB en **un solo servidor ADB** (el 5037): cierra el 5038 y corta las conexiones por Wi-Fi. Además, un vigilante lo revisa solo cada 2 minutos |
| Sin / Con cartel USB | Saca el cartel "¿Permitir acceso a datos del teléfono?" que Samsung muestra cada vez que se reconecta el cable |
| Ver vigilante | Lo que el vigilante tuvo que arreglar hoy |
| **APAGAR** (negro) | Apaga los celulares de forma ordenada y avisa cuándo es seguro cortar la corriente de la box |
| Prender / Apagar proxies | Super Proxy en todos los celulares |
| Cargar lista de proxies | Pegás `ip:puerto:usuario:clave`, uno por celular; prueba cada proxy y lo carga |
| Verificar IPs | Abre Chrome en cada celular y compara la IP de salida con la de su proxy |
| AdGuard ON/OFF | DNS que bloquea la publicidad en todo el celular |
| Fecha y hora / Zona EE.UU. | Hora automática y zona horaria de la ubicación de cada proxy |
| Liberar memoria | Cierra las apps olvidadas en segundo plano, sin reiniciar |
| Estado | Proxy, fecha, zona, DNS y RAM libre de cada celular |
| Fondos numerados | Fondo negro con el número del celular, su proxy y su serie |
| Vertical / Ir al inicio / Optimizar | Mantenimiento general (Optimizar se puede deshacer) |
| Grabar pantalla | Graba la PC hasta que lo detenés (necesita ffmpeg) |
| Historial | Todo lo que hizo Fixes, día por día |

## Instalación

1. Descargá el repo (botón verde **Code → Download ZIP**) y descomprimilo, por ejemplo en `C:\Fixes`.
2. Abrí **Claude Code** en esa carpeta y decile: **"ayudame a instalar Fixes en mi box"**. Claude lee `CLAUDE.md` y te guía paso a paso.

Si preferís hacerlo a mano:

```powershell
powershell -ExecutionPolicy Bypass -File instalar.ps1
```

Después abrí **Fixes** desde el escritorio y tocá **Estado**.

## Requisitos

- Windows 10 u 11.
- `adb.exe`: viene con White Intelligence, o se instala con Android platform-tools.
- En cada celular: **Super Proxy** si vas a usar proxies.
- Opcional, para grabar pantalla: `winget install Gyan.FFmpeg`.

## Tus datos

Las claves de los proxies, las series de los celulares y el historial quedan en `datos\`, `logs\` y `videos\`, solo en tu PC. **No se suben al repo.**
