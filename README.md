# K2 Plus and K2 Pro Custom Firmware

**Questions, problems, or feedback? Join the [Discord](https://discord.gg/RcnUFd7dfX).**

A complete alternative firmware stack for the Creality K2 Plus and K2 Pro.

It replaces the stock software environment with a custom Linux kernel, root
filesystem, and [Kalico fork](https://github.com/Jacob10383/kalico). The
firmware includes ground-up implementations of CFS control, closed-loop motor
control, power-loss recovery, and other K2-specific systems.

This is a release repository containing the assembled firmware files and user
documentation.

This is an independent project and is not affiliated with Creality.

## Repository layout

- `install.py` — installation entrypoint
- `bootstrap` and `swap` — printer setup and firmware-slot commands
- `index` — release metadata
- `extras/` — Kalico extensions for K2-specific hardware and functionality
- `docs/` — user documentation

The firmware images, `rootfs.ext2` and `kernel.img`, are attached to each
[release](https://github.com/Jacob10383/k2-plus-custom-firmware/releases).

For installation, setup, calibration, OrcaSlicer configuration, updates, and
reference material, see the
[documentation](https://jacob10383.github.io/k2-plus-custom-firmware/).

## Fenix farm setup (branch fenix)

This branch installs the Fenix print-farm build on Creality K2 and K2 Pro printers with
CFS (v1) and CFS 2 boxes.

- Firmware: [jbrown1137/kalico](https://github.com/jbrown1137/kalico) branch `fenix`
  (one fork for K2 and K2 Pro; model differences live in its `config/k2-base` and `config/k2-pro`).
- Setup: `fenix/setup.sh <PROFILE>` on the printer. Profiles in `fenix/profiles/<NAME>/`
  (`profile.env`, `overrides.cfg`). Every `overrides.cfg` starts with `[include fenix_farm.cfg]`;
  `fenix/fenix_farm.cfg` holds every farm-wide setting (prime/purge, cut run-up, start-print vars,
  CFS 2 dryer 85 C until 6 % then 55 C). Change a farm setting once there.
- Per-printer values only in the profile: box count and dryer box address, cutter window,
  extra cut strokes, input shaper, nozzle diameter.
- CFS 2 dryer and the full RS485 command map, including the dryer frame fix of 2026-12-23:
  see `docs/fenix/CFS2_Dryer_and_Protocol.md` in the kalico fork.
- Cameras: `fenix/fenix-campush.sh` + `fenix-campush.service` push the camera's own H.264 to the
  hub's go2rtc (one stream per printer, fanned out to browsers). Needs `fenix/campush.secret`
  (not in git).
- After any Klipper restart: `FENIX_DRYER ACTION=START SIDE=1` (and `SIDE=2` when that chamber
  has spools).
