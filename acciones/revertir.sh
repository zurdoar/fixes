# Deshace optimizar.sh (corre EN el teléfono: sh /data/local/tmp/revertir.sh)
if [ -f /data/local/tmp/apagados.txt ]; then
  for p in $(cat /data/local/tmp/apagados.txt); do pm enable --user 0 "$p" >/dev/null 2>&1; done
  rm /data/local/tmp/apagados.txt
fi
settings put secure refresh_rate_mode 1
settings put system screen_brightness_mode 1
settings put global wifi_scan_always_enabled 1
settings put global ble_scan_always_enabled 1
echo "revertido"
