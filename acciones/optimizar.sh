# Optimización de la granja (corre EN el teléfono: sh /data/local/tmp/optimizar.sh)
# Todo es reversible con revertir.sh. No toca TikTok/Facebook/Instagram/Droidrun/Super Proxy/White Intelligence.
APAGAR="
com.samsung.android.app.routines
com.samsung.android.smartsuggestions
com.samsung.android.mhs.ai
com.samsung.storyservice
com.samsung.android.photoremasterservice
com.samsung.android.app.sharelive
com.samsung.android.aware.service
com.samsung.android.mdx.kit
com.sec.android.app.dexonpc
com.sec.android.desktopmode.uiservice
com.sec.android.dexsystemui
com.sec.android.app.desktoplauncher
com.samsung.android.app.dressroom
com.samsung.android.themecenter
com.samsung.android.themestore
com.samsung.android.forest
com.samsung.android.service.peoplestripe
com.samsung.android.callassistant
com.samsung.android.intellivoiceservice
com.samsung.android.da.daagent
com.samsung.android.dqagent
com.samsung.sait.sohservice
com.sec.android.diagmonagent
com.samsung.android.smartmirroring
com.samsung.android.audiomirroring
com.samsung.android.inputshare
com.samsung.android.app.ledbackcover
com.sec.android.cover.ledcover
com.sec.android.easyMover
com.sec.android.easyMover.Agent
com.samsung.android.smartswitchassistant
com.sec.android.app.samsungapps
com.samsung.android.fmm
com.hiya.star
com.samsung.android.widget.pictureframe
com.sec.android.widgetapp.easymodecontactswidget
com.sec.android.widgetapp.webmanual
com.samsung.android.smartface
com.samsung.android.smartface.overlay
com.samsung.SMT
com.sec.spp.push
com.samsung.android.privacydashboard
com.samsung.android.app.earphonetypec
com.samsung.android.bbc.bbcagent
com.samsung.android.dck.timesync
com.samsung.android.beaconmanager
com.sec.android.soagent
com.samsung.android.app.updatecenter
com.wsomacp
com.samsung.android.wifi.ai
com.sec.android.app.vepreload
com.sec.android.app.ve.vebgm
com.android.dreams.basic
com.android.dreams.phototable
com.android.egg
"
n=0
for p in $APAGAR; do
  if pm list packages -e | grep -qx "package:$p"; then
    pm disable-user --user 0 "$p" >/dev/null 2>&1 && n=$((n+1)) && echo "$p" >> /data/local/tmp/apagados.txt
  fi
done
echo "apps apagadas: $n"

# Pantalla: 60 Hz y brillo fijo bajo (siempre prendida en la granja)
settings put secure refresh_rate_mode 0
settings put system screen_brightness_mode 0
settings put system screen_brightness 40
# Sin escaneo de WiFi/Bluetooth en segundo plano
settings put global wifi_scan_always_enabled 0
settings put global ble_scan_always_enabled 0
# Animaciones apagadas (por si alguno las tiene)
settings put global window_animation_scale 0
settings put global transition_animation_scale 0
settings put global animator_duration_scale 0
# Mantenimiento del almacenamiento
sm fstrim >/dev/null 2>&1
echo "RAM libre: $(grep MemAvailable /proc/meminfo)"
