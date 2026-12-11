# Lo que se hace cada vez que se prende la PC: fecha/hora + zona, vertical, proxies y estado.
Write-Output '== ARRANCAR: solo USB, sin cartel, fecha, zona, vertical y proxies'
& "$PSScriptRoot\solo_usb.ps1"
& "$PSScriptRoot\sin_cartel.ps1"
& "$PSScriptRoot\hora.ps1"
& "$PSScriptRoot\simples.ps1" -que vertical
& "$PSScriptRoot\superproxy.ps1" -accion prender
& "$PSScriptRoot\estado.ps1"
