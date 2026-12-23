#!/bin/sh
# FENIX_KIT_20261218 - finish a K2 Pro after Jacobean install.py + bootstrap.
# Run on the printer as root:   sh setup.sh PRO-4
# Every file it changes is backed up as <file>.bak-FENIX-<timestamp>.
# Order: Klipper -> our fork, overrides, screen, hub key, lock, restart; network LAST
# (changing the IP drops this SSH session).
set -eu
P="${1:-}"
KIT="$(cd "$(dirname "$0")" && pwd)"
PROF="$KIT/profiles/$P"
[ -n "$P" ] && [ -f "$PROF/profile.env" ] || { echo "usage: sh setup.sh <PROFILE>  (profiles: $(ls "$KIT/profiles"))"; exit 2; }
CONFIG=""; NETIF=eth0; CHAMBER_SENSOR="heater_generic chamber_heater"; CHAMBER_HEATER="heater_generic chamber_heater"
. "$PROF/profile.env"
TS=$(date +%Y%m%d-%H%M%S)
UD=/mnt/UDISK
CFG=$UD/printer_data/config
FORK=https://github.com/jbrown1137/kalico
BRANCH=fenix
bak() { [ -e "$1" ] && cp -a "$1" "$1.bak-FENIX-$TS" && echo "  backup $1.bak-FENIX-$TS" || true; }
say() { echo; echo "== $*"; }

say "Profile $NAME ($HOST, $IP, $MODEL)"
# Match the printer's unique ID (last part of the hostname): a plain K2 on this
# firmware may call itself K2Pro-XXXX instead of K2-XXXX.
[ "${HOST##*-}" = "$(hostname | sed 's/.*-//')" ] || { echo "hostname is $(hostname), profile expects $HOST. Wrong printer? Stopping."; exit 1; }

say "1/6 Klipper code -> $FORK ($BRANCH)"
cd $UD/klipper
SAVE=$UD/fenix_backup_$TS; mkdir -p "$SAVE"
git diff > "$SAVE/klipper_local.diff" || true
git status --porcelain | awk '/^\?\?/{print $2}' | while read -r f; do mkdir -p "$SAVE/untracked/$(dirname "$f")"; mv "$f" "$SAVE/untracked/$f"; done
git remote set-url origin "$FORK"
git fetch origin "$BRANCH"
git checkout -f -B "$BRANCH" "origin/$BRANCH"
git branch --set-upstream-to="origin/$BRANCH" "$BRANCH"
echo "  now at $(git log -1 --format='%h %s')  (local edits saved in $SAVE)"

say "2/6 printer configs + overrides.cfg"
if [ -n "$CONFIG" ]; then
  SRC=$UD/klipper/config/$CONFIG
  [ -f "$SRC/printer.cfg" ] || { echo "  $SRC missing - Klipper fork not on fenix?"; exit 1; }
  # Keep this printer's SAVE_CONFIG block (cutter, mesh, PID, auto-address).
  SAVED=$(sed -n '/^#\*# <-* SAVE_CONFIG/,$p' $CFG/printer.cfg 2>/dev/null || true)
  for f in "$SRC"/*.cfg; do
    n=$(basename "$f")
    case "$n" in overrides.cfg|moonraker.conf) continue;; esac
    bak "$CFG/$n"; cp "$f" "$CFG/$n"
  done
  if [ -n "$SAVED" ]; then printf '\n%s\n' "$SAVED" >> $CFG/printer.cfg; echo "  kept SAVE_CONFIG block"; fi
  echo "  configs from $CONFIG (NEVER run bootstrap config updates on this printer: they would put the K2 Pro configs back)"
fi
# FENIX_FARM_COMMON_20261223: shared K2 + K2 Pro farm settings, included at the top of overrides.cfg
bak $CFG/fenix_farm.cfg
cp "$KIT/fenix_farm.cfg" $CFG/fenix_farm.cfg
bak $CFG/overrides.cfg
cp "$PROF/overrides.cfg" $CFG/overrides.cfg

say "3/6 touchscreen (HelixScreen) -> this printer"
HX=$UD/helixscreen/config/settings.json
if [ -f "$HX" ]; then
  bak "$HX"
  python3 - "$HX" "$NAME" "$HOST" "$MODEL" "$CHAMBER_SENSOR" "$CHAMBER_HEATER" "$KIT/helix_layout.json" <<'PY'
import json, os, sys
path, name, host, model, ch_sensor, ch_heater, layout = sys.argv[1:8]
d = json.load(open(path))
p = d.setdefault("printers", {}).setdefault("default", {})
p["moonraker_host"] = "127.0.0.1"   # never another printer (PRO-3 attached itself to K2-1 once)
p["moonraker_port"] = 7125
p["printer_name"] = name
p["hostname"] = host
p["type"] = "Creality %s (Jacobean firmware)" % model
p.setdefault("temp_sensors", {})["chamber"] = ch_sensor
if ch_heater:
    p.setdefault("heaters", {})["chamber"] = ch_heater
else:
    p.setdefault("heaters", {}).pop("chamber", None)   # plain K2: no chamber heater
# FENIX_SCREEN_20261218: same home screen on every printer (PRO-3's layout)
if os.path.exists(layout):
    lay = json.load(open(layout))
    home0 = p.setdefault("panel_widgets", {}).setdefault("home", {"grid": "12x8", "main_page_index": 0, "next_page_id": 1})
    home0["pages"] = lay["panel_widgets"]["home"]["pages"]
    for k in ("fans", "default_macros"):
        if k in lay:
            p[k] = lay[k]
home = p.get("panel_widgets", {}).get("home", {})
for page in home.get("pages", []):
    w = {x["id"]: x for x in page.get("widgets", [])}
    want = {"chamber_temperature": (8, 0), "led": (8, 2), "notifications": (10, 2)}
    for wid, (col, row) in want.items():
        x = w.get(wid)
        if x is None:
            x = {"id": wid, "colspan": 2, "rowspan": 2}
            page["widgets"].append(x)
        x.update(enabled=True, col=col, row=row)
json.dump(d, open(path, "w"), indent=2)
print("  screen ->", name, "on 127.0.0.1 with chamber + light tiles")
PY
else
  echo "  no HelixScreen settings yet - boot the screen once, then re-run"
fi
# FENIX_HELIX_ART_20261221: Fenix bird for the Bouncing Logo screensaver and
# the no-thumbnail placeholder (same sizes as the stock images).
IMG=$UD/helixscreen/assets/images
if [ -d "$IMG" ]; then
  for f in helixscreen-logo-bounce.png benchy_thumbnail_white.png; do
    bak "$IMG/$f"; cp "$KIT/helix_assets/$f" "$IMG/$f"
  done
fi

say "4/6 hub SSH key"
mkdir -p $UD/.ssh && chmod 700 $UD/.ssh
touch $UD/.ssh/authorized_keys && chmod 600 $UD/.ssh/authorized_keys
grep -qF "$(cut -d' ' -f2 "$KIT/hub_key.pub")" $UD/.ssh/authorized_keys || cat "$KIT/hub_key.pub" >> $UD/.ssh/authorized_keys
echo "  ok"

say "5/6 LAN-only lock (fenix-lock) + clock from the hub"
install -D -m 755 "$KIT/fenix-lock.sh" /usr/local/bin/fenix-lock
install -D -m 644 "$KIT/fenix-lock.service" /etc/systemd/system/fenix-lock.service
mkdir -p /etc/systemd/timesyncd.conf.d
printf '[Time]\nNTP=192.168.1.201\n' > /etc/systemd/timesyncd.conf.d/fenix.conf
systemctl daemon-reload
systemctl enable fenix-lock.service >/dev/null 2>&1 || true
systemctl start fenix-lock.service || true
# FENIX_NOZZLECAM_20261222: nozzle camera (and its LED) only while printing or in use
install -D -m 755 "$KIT/fenix-nozzlecam.sh" /usr/local/bin/fenix-nozzlecam.sh
install -D -m 644 "$KIT/fenix-nozzlecam.service" /etc/systemd/system/fenix-nozzlecam.service
systemctl daemon-reload
systemctl enable --now fenix-nozzlecam.service >/dev/null 2>&1 || true
systemctl restart systemd-timesyncd 2>/dev/null || true
# FENIX_CAMPUSH_20261223: chamber camera -> ONE H.264 stream pushed to the hub (camera encodes, ffmpeg copies).
# The hub go2rtc fans it out to every browser and makes snapshots. Needs CAM_ID in the profile and the hub RTSP
# password in $KIT/campush.secret (never committed) or an existing /etc/fenix-campush.env.
install -D -m 755 "$KIT/fenix-campush.sh" /usr/local/bin/fenix-campush.sh
install -D -m 644 "$KIT/fenix-campush.service" /etc/systemd/system/fenix-campush.service
if [ -f "$KIT/campush.secret" ] && [ -n "${CAM_ID:-}" ]; then
  umask 077; printf 'CAM_ID=%s\nHUB_HOST=192.168.1.201\nHUB_USER=fxcam\nHUB_PASS=%s\nCAM_SIZE=1280x720\nCAM_FPS=30\n' "$CAM_ID" "$(cat "$KIT/campush.secret")" > /etc/fenix-campush.env; umask 022
fi
if [ -f /etc/fenix-campush.env ]; then
  systemctl disable ustreamer@stockcam >/dev/null 2>&1 || true
  systemctl daemon-reload; systemctl enable --now fenix-campush.service >/dev/null 2>&1 || true
else
  echo "  WARNING: no /etc/fenix-campush.env (CAM_ID + hub password) - camera push not enabled"
fi
/usr/local/bin/fenix-lock status

say "6/6 restart Klipper + screen, then static IP $IP"
systemctl restart klipper
systemctl restart helixscreen 2>/dev/null || true
case "$NETIF" in wlan0) NET=/etc/systemd/network/30-wlan0.network;; *) NET=/etc/systemd/network/20-eth0.network;; esac
# FENIX_NOSTATIC_20261222: FENIX_NO_STATIC=1 keeps DHCP (Wi-Fi-only printers set up
# remotely: a bad static address there cannot be recovered without someone at the screen).
if [ "${FENIX_NO_STATIC:-0}" = 1 ]; then
  echo "  FENIX_NO_STATIC=1: keeping DHCP on $NETIF (reserve $IP on the router or set it with someone present)"
elif [ -f "$NET" ]; then
  bak "$NET"
  python3 - "$NET" "$IP" <<'PY'
import re, sys
path, ip = sys.argv[1:3]
s = open(path).read()
net = "[Network]\nDHCP=no\nAddress=%s/24\nGateway=192.168.1.1\nDNS=192.168.1.1\n" % ip
s = re.sub(r"\[Network\]\n(?:(?!\[).*\n)*?(?=LinkLocalAddressing|IPv6AcceptRA|\n\[|\Z)", net, s, count=1)
open(path, "w").write(s)
PY
  grep -E "^(DHCP|Address)" "$NET"
  echo "  restarting networking: this session will drop; printer comes back at $IP"
  (sleep 2; systemctl restart systemd-networkd) &
else
  echo "  $NET not found - set the static IP by hand"
fi
echo; echo "FENIX setup for $NAME done ($TS)."
