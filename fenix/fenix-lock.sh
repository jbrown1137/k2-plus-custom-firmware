#!/bin/sh
# FENIX_KIT_20261218: keep the printer LAN-only. Blackholes 0.0.0.0/1 and
# 128.0.0.0/1; the LAN's own route is more specific and still works.
# The routes live in a systemd-networkd drop-in, so networkd keeps them across
# network restarts and reboots (networkd deletes routes it did not create).
#   fenix-lock on | off | status
# Updates from GitHub need: fenix-lock off; (update); fenix-lock on
# One drop-in per .network file (Ethernet and Wi-Fi printers).
NETS=$(ls /etc/systemd/network/*.network 2>/dev/null)
case "${1:-status}" in
  on)  for n in $NETS; do mkdir -p $n.d
         printf '[Route]\nDestination=0.0.0.0/1\nType=blackhole\n\n[Route]\nDestination=128.0.0.0/1\nType=blackhole\n' > $n.d/fenix-lock.conf; done
       networkctl reload 2>/dev/null; networkctl reconfigure eth0 2>/dev/null; networkctl reconfigure wlan0 2>/dev/null
       ip route replace blackhole 0.0.0.0/1; ip route replace blackhole 128.0.0.0/1
       echo "locked (LAN only)";;
  off) for n in $NETS; do rm -f $n.d/fenix-lock.conf; done
       networkctl reload 2>/dev/null; networkctl reconfigure eth0 2>/dev/null; networkctl reconfigure wlan0 2>/dev/null
       ip route del blackhole 0.0.0.0/1 2>/dev/null; ip route del blackhole 128.0.0.0/1 2>/dev/null
       echo "unlocked (internet reachable until 'fenix-lock on')";;
  status) if ip route show type blackhole | grep -q '0.0.0.0/1'; then echo locked; else echo unlocked; fi;;
  *) echo "usage: fenix-lock on|off|status"; exit 2;;
esac
