#!/bin/sh
# FENIX_KIT_20261218: keep the printer LAN-only. Blackholes 0.0.0.0/1 and
# 128.0.0.0/1; the LAN's own route is more specific and still works.
#   fenix-lock on | off | status
# Updates from GitHub need: fenix-lock off; (update); fenix-lock on
case "${1:-status}" in
  on)  ip route replace blackhole 0.0.0.0/1 && ip route replace blackhole 128.0.0.0/1
       echo "locked (LAN only)";;
  off) ip route del blackhole 0.0.0.0/1 2>/dev/null; ip route del blackhole 128.0.0.0/1 2>/dev/null
       echo "unlocked (internet reachable until 'fenix-lock on' or reboot)";;
  status) if ip route show type blackhole | grep -q '0.0.0.0/1'; then echo locked; else echo unlocked; fi;;
  *) echo "usage: fenix-lock on|off|status"; exit 2;;
esac
