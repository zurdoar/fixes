# Lo que se hace cada vez que se prende la PC: fecha/hora + zona, vertical, proxies y estado.
Write-Output '== ARRANCAR: fecha, zona, vertical y proxies'
& "$PSScriptRoot\hora.ps1"
& "$PSScriptRoot\simples.ps1" -que vertical
& "$PSScriptRoot\superproxy.ps1" -accion prender
& "$PSScriptRoot\estado.ps1"
