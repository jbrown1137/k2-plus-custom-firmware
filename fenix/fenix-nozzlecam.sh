#!/bin/sh
# FENIX_NOZZLECAM_20261222 (VIKI): the nozzle camera's LED is lit whenever its
# feed runs. Run the feed only while printing/paused, or while the printer's
# own light is on (led_idle_manager: on with use, off 5 min after). Else stop it.
U=ustreamer@crealitynozzle
while true; do
  J=$(curl -s -m5 "http://127.0.0.1:7125/printer/objects/query?print_stats=state&led_idle_manager=led_is_on")
  case "$J" in
    *'"state":"printing"'*|*'"state":"paused"'*|*'"led_is_on":true'*) want=on ;;
    *'"state":'*) want=off ;;
    *) want=on ;;   # Moonraker/Klipper not answering: leave the camera on
  esac
  if [ "$want" = on ]; then systemctl is-active -q $U || systemctl start $U
  else systemctl is-active -q $U && systemctl stop $U; fi
  sleep 20
done
