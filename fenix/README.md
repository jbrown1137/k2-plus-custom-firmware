# FENIX kit for Jacobean K2 firmware

Our additions on top of Jacob10383's K2 Plus / K2 Pro firmware. The Klipper code
lives in [jbrown1137/kalico](https://github.com/jbrown1137/kalico), branch `fenix`:

- CFS 2 (CFS-Pro, device type 0x0A) protocol support
- buffer-retract slot mask, hub photo-eye retry, optional extra cutter strokes
- `fenix_dry`: CFS 2 dryer control and the dry-then-hold routine (`FENIX_DRYER`)

## Supported printers

K2 Pro and K2 Plus (Jacob's configs), and the plain K2 (model F021) through our
`config/k2-base` in the kalico fork. The plain K2 has the same SoC, screen panel,
MCUs and pin map as the K2 Pro, so the firmware boots it as a Pro; the K2-1
profile then swaps in the K2 configs (260 bed and axes, K2 bed thermistor and
PID, no chamber heater, K2 service-zone and cutter positions). Jacob's installer
warns that a K2 will run as a K2 Pro: answer yes. Never run bootstrap's config
update on a plain K2; re-run `setup.sh K2-1` instead.

First bring-up of a plain K2: check the rear service-zone moves slowly (wastebin,
pad, scrub tab, extended Y 293.5), calibrate the cutter, PID the bed and hotend.

## New printer

1. Run Jacob's `install.py`, then `bootstrap`, as in his docs.
2. Copy this `fenix` folder to the printer and run `sh setup.sh <PROFILE>`
   (profiles in `profiles/`). It switches Klipper to our fork, installs the
   printer's overrides, points the screen at itself, adds the hub key, turns on
   the LAN-only lock, and sets the static IP last.
3. Calibrate the cutter, then start the dryer: `FENIX_DRYER ACTION=START`.

## Updating

Printers are LAN-only. To update: `fenix-lock off`, update Klipper from Fluidd
(it pulls our `fenix` branch), then `fenix-lock on`. New upstream releases are
merged into `fenix` and proven on one printer first.

## Dryer routine

`FENIX_DRYER ACTION=START|HOLD|STOP|STATUS [SIDE=1|2]`
DRY at `dry_temp` (85) for up to `dry_hours`, HOLD at `hold_temp` (55), BOOST
back to 85 when humidity passes `boost_humidity`. Each command to the CFS 2 runs
only `refresh_minutes + failsafe_margin_minutes`, so if Klipper stops, the
dryer stops by itself.
