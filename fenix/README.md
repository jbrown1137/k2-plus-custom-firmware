# FENIX kit for Jacobean K2 firmware

Our additions on top of Jacob10383's K2 Plus / K2 Pro firmware. The Klipper code
lives in [jbrown1137/kalico](https://github.com/jbrown1137/kalico), branch `fenix`:

- CFS 2 (CFS-Pro, device type 0x0A) protocol support
- buffer-retract slot mask, hub photo-eye retry, optional extra cutter strokes
- `fenix_dry`: CFS 2 dryer control and the dry-then-hold routine (`FENIX_DRYER`)

## Supported printers

K2 Pro and K2 Plus only. The plain K2 (model F021) is **not** supported by this
firmware: it would boot with K2 Plus hardware settings.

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
