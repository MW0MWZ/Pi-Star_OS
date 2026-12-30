# Changelog

Notable changes to Pi-Star OS for the Raspberry Pi, newest first, grouped by
the day the work landed rather than by build number. Several builds can share a
day; this lists what changed, not what was published.

Supported boards: every Raspberry Pi, from the Pi 1 and Zero to the Pi 5, the
Pi 400 and 500, and the Compute Modules. Boards that are not a Raspberry Pi
have their own images: see
[Pi-Star OS for U-Boot boards](https://github.com/MW0MWZ/Pi-Star_OS_UBoot).

## 2026-12-30

- **The newest 5 releases are kept** on the downloads page, down from 10;
  older ones are removed as new ones are published.

## 2026-12-28

- **Raspberry Pi images always get the Raspberry Pi GPIO library.** Other
  boards are getting their own versions of the library the hat and display
  support uses, published alongside it. A Raspberry Pi image now asks for its
  own by name, so a new image can never pick up one meant for another board.
  Hotspots already running are not affected.

## 2026-12-22

- **Built on Alpine Linux 3.24**, for both new images and upgrades.

## 2026-12-07

- **SSH is off on a new card.** It is turned on with `enable_ssh=true`, in the
  dashboard's Security settings or in `pistar-config.txt` on the boot
  partition. Adding a key (`ssh_key=`) or allowing passwords
  (`enable_ssh_password=`) no longer turns SSH on by itself; they only say how
  it logs in once it is on. A hotspot that already had SSH keeps it after
  upgrading.

## 2026-12-01

- **The newest 10 releases are kept** on the downloads page; older ones are
  removed as new ones are published.

## 2026-11-26

- **The card's partition table matches Raspberry Pi OS's.** The boot partition
  no longer carries a "bootable" flag, which the Raspberry Pi never uses and
  Raspberry Pi OS images do not set.

## 2026-11-25

- **The Pi-Star logo, then where to connect, on an HDMI screen.** Boot is quiet,
  without scrolling text or a cursor, and the screen never blanks. Ctrl+Alt+F1
  still gives a console.
- **An upgrade can never overwrite the system that is running.** Installing a
  second upgrade before rebooting into the first used to be able to pick the
  wrong slot and wipe the running system. An upgrade now always writes to the
  slot that is not running, and is refused while one is waiting for a reboot.
- **Upgrades never install a half-published release.** A release becomes
  visible to update checks only once all its files are uploaded.
- **Upgrades check there is room for the download first**, using its real size.
- **The data partition grows to fill the card.** On some cards this was being
  skipped while reporting success, leaving most of a larger card unused. It
  now works, and tries again at the next boot if it cannot finish.

## 2026-11-23

- **A watchdog keeps the hotspot from staying hung.** The Raspberry Pi's
  hardware watchdog resets it if the system freezes, or if a shutdown or
  reboot does not finish, rather than it staying dead until someone pulls the
  power.
- **Replies leave by the connection they came in on.** With both Ethernet and
  WiFi connected, the dashboard and SSH answer on each, instead of replying
  through the other connection and timing out.
- **WiFi uses the same driver settings as Raspberry Pi OS**, for the same
  reliability on the built-in WiFi.
- **New images are fully up to date** with the latest Alpine packages when they
  are built.

## 2026-11-22

- **The clock is kept right.** It is set as soon as any network connection
  comes up, including a fixed address, keeps trying until a time server
  answers, and stays set afterwards. A single failed attempt used to leave the
  clock at the last shutdown, or at the image's build date on a new card.
- **SSH can be turned on or off, and the choice survives upgrades.**
- **Accounts with an empty password cannot log in over SSH**, on new cards and
  on systems upgraded from earlier images.
- **A `pistar-config.txt` adds to the saved settings rather than replacing
  them.** Anything the file does not mention keeps its saved value: the
  password, hostname and SSH settings, among others.

## 2026-11-20

- **Settings in `pistar-config.txt` win over a backup restored from the same
  card.** A Pi-Star 4 backup can be put on the boot partition too, for its
  settings to be imported.

## 2026-11-19

- **An encrypted backup can be restored from the boot partition.** Put the
  backup on the boot partition with its passphrase (`backup_passphrase=`) in
  `pistar-config.txt`. The passphrase is held in memory only, never saved, and
  is gone once the backup has been restored.

## 2026-11-15

- **New images always carry the newest Pi-Star MCP.** An image is no longer
  published with the previous dashboard when the package site is slow to
  update.
- **An error logged by the network service at every start is gone.**

## 2026-10-02

- **Each system slot has its own kernel.** The kernels, device trees and
  overlays used to be shared between the two slots, and an upgrade replaced
  them before rebooting, so a power cut part way through could leave neither
  slot able to start. Each slot now boots its own set, an upgrade switches
  between them with one small change, and going back to the previous version
  is just as quick.
- **A new version is only kept if the dashboard works.** After an upgrade the
  hotspot checks for up to two minutes that Pi-Star MCP is running and
  answering, and that it is on the network by any connection (a USB WiFi
  adapter or a second Ethernet port included). A hotspot with no network set
  up is not rolled back for being offline.
- **Settings survive upgrades**: a fixed IP address set from the dashboard, the
  dashboard's own state, and a password changed by hand.
- **Scheduled updates run.** The scheduler that runs the update times set in
  the dashboard was not started.
- **The MMDVM-Info settings are kept** on the data partition.
- **What the upgrade checks decided is logged**, so a rollback can be explained
  afterwards.
- **A saved empty hostname no longer blanks the hostname** at every boot.

## 2026-10-01

- **Versions are dated**, as `YYYY.MM.DD.RR`: the build's date and its number
  that day.
- **Update checks are right.** A new card always said an update was available,
  and after the first upgrade none was ever offered again. An update is now
  offered only when the published version is newer than the one running.
- **Old configuration templates are cleared** from the data partition once the
  packages that replace them are installed.

## 2026-03-26

- **WiFi follows each country's rules for channels and power**, with the
  regulatory database included in the image.
- **The kernel finds its firmware and modules**, with them installed where
  Alpine puts them.

## 2026-03-18

- **First release of Pi-Star OS:** Alpine Linux on the Raspberry Pi's own kernel
  and firmware (RasPINE), with router-style A/B upgrades and a persistent data
  partition for settings.

---

<div align="center">

*Maintained by Andy Taylor (MW0MWZ)* · Copyright 2026 Andy Taylor (MW0MWZ)

</div>
