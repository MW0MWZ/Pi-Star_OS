# Pi-Star OS - Next-Generation Pi-Star Platform

[![Build Status](https://github.com/MW0MWZ/Pi-Star_OS/actions/workflows/build.yml/badge.svg)](https://github.com/MW0MWZ/Pi-Star_OS/actions/workflows/build.yml)
[![Latest Release](https://img.shields.io/github/v/release/MW0MWZ/Pi-Star_OS)](https://github.com/MW0MWZ/Pi-Star_OS/releases/latest)
[![Downloads](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/MW0MWZ/Pi-Star_OS/badges/images.json)](https://github.com/MW0MWZ/Pi-Star_OS/releases)
[![Upgrades](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/MW0MWZ/Pi-Star_OS/badges/upgrades.json)](https://github.com/MW0MWZ/Pi-Star_OS/releases)
[![Alpine Version](https://img.shields.io/badge/Alpine-v3.23-0D597F)](https://alpinelinux.org)
[![Kernel](https://img.shields.io/badge/dynamic/json?url=https://raspine.pistar.uk/packages.json&query=$.kernel_version&label=Kernel&color=c51a4a)](https://www.raspberrypi.org)

> **Router-style upgrades for Pi-Star.** Raspberry Pi OS kernel with Alpine Linux userland, A/B root partitions for safe over-the-air updates, and zero-touch configuration from the boot partition.

## Key Features

| Feature | Description |
|---------|-------------|
| **A/B Root Partitions** | Safe upgrades with automatic rollback — if a new version fails, the system reverts itself |
| **Zero-Touch Configuration** | Drop `pistar-config.txt` on the boot partition to configure WiFi, SSH, hostname — works for first boot AND recovery |
| **Minimal Footprint** | Alpine Linux userland with musl libc — fits on a 4GB SD card with room to spare |
| **Persistent /data** | User data, SSH keys, and WiFi config survive upgrades via bind mounts from a dedicated partition |
| **Secure by Default** | SSH off until turned on (then key-only unless passwords are allowed), locked root account, minimal attack surface |
| **SD Card Friendly** | Logs on tmpfs to reduce write wear |
| **Full Pi Compatibility** | Official Raspberry Pi OS kernel and firmware for perfect hardware support |

## Quick Start

### 1. Download the Latest Image

<div align="center">

**[Download Latest Release](https://github.com/MW0MWZ/Pi-Star_OS/releases/latest)**

[All Releases](https://github.com/MW0MWZ/Pi-Star_OS/releases) |
[SHA256 Checksum](https://github.com/MW0MWZ/Pi-Star_OS/releases/latest)

</div>

### 2. Write to SD Card

Use an imaging tool that writes the compressed image as it is:

- **[Raspberry Pi Imager](https://www.raspberrypi.com/software/)**: *Choose OS* → *Use custom*, and pick the `.img.xz`
- **[balenaEtcher](https://etcher.balena.io/)**: *Flash from file*, and pick the `.img.xz`

Do **not** use Win32DiskImager: it cannot read `.xz`, and writing the compressed file leaves a card with no boot partition (Windows then offers to format it). If your tool only takes a plain `.img`, decompress it first (7-Zip on Windows, `xz -d` on Linux or macOS).

On Linux, without an imaging tool:

```bash
# Write to SD card (replace /dev/sdX with your SD card device)
xz -dc Pi-Star_OS-YYYY.MM.DD.RR.img.xz | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
```

### 3. Configure Before First Boot (Optional)

Mount the boot partition and set up WiFi, SSH, etc. without ever needing a monitor or keyboard:

```bash
# Mount the boot partition
mount /dev/sdX1 /mnt

# Copy and edit the configuration template
cp /mnt/pistar-config.txt.sample /mnt/pistar-config.txt
nano /mnt/pistar-config.txt

# Unmount when done
umount /mnt
```

See [Boot Configuration](#boot-configuration) for all available options.

### 4. First Boot

Insert the SD card and power on your Raspberry Pi, and open the dashboard
(`http://pi-star.local`), or log in on the console:

- **Username:** `pi-star`
- **Password:** `raspberry` (or your configured password)

SSH is off on a new card: turn it on in the dashboard's Security settings,
or with `enable_ssh=true` in `pistar-config.txt` (see below).

> **Security Note:** Change the password at the dashboard's first setup (or with `passwd`)

## Boot Configuration

Pi-Star OS includes a zero-touch configuration system. Drop a file on the boot partition to configure the system — no monitor, no keyboard, no network required.

### How It Works

1. On the boot partition, you'll find `pistar-config.txt.sample`
2. Copy it to `pistar-config.txt` and edit with your settings
3. On boot, the system processes the file and applies your configuration
4. **The config file is automatically deleted after processing for security**

This works for **first boot** and **recovery**. If your WiFi config breaks, pop the SD card into a PC, drop a new `pistar-config.txt` on the boot partition, put it back, and reboot. No reflashing required.

### Configuration Options

#### WiFi Networks

Configure multiple WiFi networks with priority ordering:

```ini
# Networks are numbered 1-10; when more than one is in range, the highest
# number wins. wifi_ssid (no number) is network 1, the lowest priority.
wifi_ssid=HomeNetwork
wifi_password=HomePassword

# Preferred over network 1
wifi_ssid_2=WorkNetwork
wifi_password_2=WorkPassword

wifi_ssid_3=MobileHotspot
wifi_password_3=HotspotPassword

# WiFi country code (affects available channels)
wifi_country=GB
```

#### User Security

```ini
# Set password for pi-star user (default: raspberry)
user_password=MySecurePassword

# Turn SSH on (default: off)
enable_ssh=true

# Allow SSH password logins too (default: keys only)
#enable_ssh_password=true

# Add an SSH public key (used once SSH is on)
ssh_key=ssh-rsa AAAAB3NzaC1yc2EAAAA... user@example.com
```

SSH runs only when `enable_ssh=true` is set, here or with Pi-Star MCP's
Security settings; anything else (`enable_ssh=false`, or not set at all)
leaves it off. Nothing else turns it on: `ssh_key=` only adds the key, for
when SSH is on, and `enable_ssh_password=true` only chooses how SSH logs
in once on (keys only otherwise). Dropping the file on the card for other
reasons (WiFi, hostname) leaves SSH as it was. A key already in
`authorized_keys` is not added again.

A new card starts with SSH off. A hotspot set up under an earlier release
(before 2026-12-07, when SSH was on from the start) that never chose
otherwise keeps SSH on when it is upgraded: with no `enable_ssh` saved, a
hotspot that has saved settings (`/data/etc/pistar-user.conf`, written at
every first boot since the 2026-10-02 images) is taken as set up already
and keeps it on, and a card with none as new. Either way `enable_ssh` is
saved from then on.

Settings the file leaves out keep their saved values: the file is merged
into `/data/etc/pistar-user.conf`, which is applied at every boot (and
kept in step by Pi-Star MCP), so they survive A/B upgrades. dropbear's
`-B` (blank password logins) is never used, and is taken out of
`/etc/conf.d/dropbear` at boot if found.

#### System Settings

```ini
hostname=my-pistar
timezone=Europe/London
locale=en_GB.UTF-8
```

### Complete Example

```ini
# Pi-Star OS Boot Configuration
# WARNING: This file will be DELETED after processing for security!

# WiFi
wifi_ssid=MyHomeNetwork
wifi_password=MyHomePassword
wifi_ssid_2=WorkNetwork
wifi_password_2=WorkPassword
wifi_country=GB

# Security
user_password=MySecurePassword123!
enable_ssh=true
enable_ssh_password=false
ssh_key=ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDEx... user@example.com

# System
hostname=pistar-shack
timezone=Europe/London
locale=en_GB.UTF-8
```

## A/B Upgrade System

Pi-Star OS uses an A/B root partition scheme for safe, router-style upgrades. The system can update itself over the air and automatically roll back if something goes wrong.

### How It Works

```
Boot Partition (FAT32)
  slot.conf          - tracks active slot, pending state, boot counter
  cmdline.txt        - kernel command line (root= points to active slot)
  kernel*.img, *.dtb - kernel and device tree files (shared, updated on upgrade)

Slot A (ext4)        - root filesystem (active or inactive)
Slot B (ext4)        - root filesystem (active or inactive)
Data   (ext4)        - persistent user data, bind-mounted into rootfs
```

### Upgrade Flow

```
pistar-upgrade --install
  1. Downloads new rootfs to inactive slot
  2. Builds the inactive slot's boot directory (slotA/ or slotB/) on the
     boot partition; the running slot's boot files are never touched
  3. Points config.txt's os_prefix at the new slot and marks it PENDING
  4. User reboots to activate it

Boot watchdog (pistar-boot-watchdog)
  5. Increments boot counter each boot while PENDING
  6. If counter exceeds 3, rolls back automatically

Health check (pistar-health-check)
  7. Polls for up to 2 minutes: Pi-Star MCP running and answering, and
     an address on any interface (skipped if no network is configured)
  8. If healthy, clears PENDING — upgrade confirmed
  9. If not, watchdog handles rollback on next reboot
```

### Commands

```bash
# Check for updates
sudo pistar-upgrade --check

# Download and install update to inactive slot
sudo pistar-upgrade --install

# View current slot status
pistar-slot-info

# Manual rollback to previous slot
sudo pistar-rollback
```

`pistar-upgrade --check` exits `0` if an update is available, `1` if up to date, and `2` on error.

### Versioning

Releases are tagged `YYYY.MM.DD.RR`, where `RR` is the release number for that day starting at 1 (e.g. `2026.10.01.1`). The same string is used for the image and rootfs filenames, `manifest.txt`, `/etc/pistar-os-release` and `slot.conf`. An update is offered only when the published version is newer than the running one, compared field by field. Older images reporting `5.0.0` are treated as older than any date-based release. Each build, once its release is published, keeps the newest 10 releases and the newest 10 tags by version and deletes the rest (`.github/scripts/prune-releases.sh`; a kept release's tag is always kept, drafts and tags of any other form are never touched, and nothing is deleted unless the release just published is the latest and the newest). Run it with `--dry-run` to see what it would keep and delete. It then deletes old workflow runs, with their artifacts and logs (`.github/scripts/prune-runs.sh`), keeping the build run behind every release left (its artifact, kept 14 days, is the way back for a release deleted by mistake), any run not finished and the newest 5 of each workflow; it too prints its lists first, stops on any surprise and has `--dry-run`.

## Partition Layout

| Partition | Size | Format | Mount Point | Purpose |
|-----------|------|--------|-------------|---------|
| P1 | 256 MB | FAT32 | `/boot/firmware` | GPU firmware, `config.txt`, `slot.conf`; each slot's kernels, device trees, overlays and `cmdline.txt` in `slotA/` and `slotB/` |
| P2 | 1.5 GB | ext4 | `/` (slot A) | Root filesystem A |
| P3 | 1.5 GB | ext4 | `/` (slot B) | Root filesystem B |
| P4 | Remaining | ext4 | `/data` | Persistent user data (expands on first boot) |

### Boot Slots

Each root slot has its own directory on the boot partition, `slotA/` (root on P2) and `slotB/` (root on P3), holding its kernels, device trees, overlays and `cmdline.txt`. The Raspberry Pi firmware loads the slot named by `os_prefix` in `config.txt`. Switching slots, for an upgrade or a rollback, rewrites that one line; an upgrade never touches the running slot's boot files. GPU firmware (`start*.elf`, `fixup*.dat`, `bootcode.bin`) is shared at the root of the partition, because the firmware loads it before reading `config.txt`.

Images from before this layout are migrated automatically on first boot by `pistar-boot-layout`, which builds both slot directories and leaves the old root-level files in place as a fallback.

**If a slot won't boot:** put the SD card in a PC, open `config.txt` on the boot partition, and change `os_prefix=slotA/` to `os_prefix=slotB/` (or the other way round). The block at the end of `config.txt` explains this too.

### What Persists Across Upgrades

The `/data` partition provides persistence. `/data/home` is bind-mounted via fstab. All `/data/etc/*/` and `/data/var/lib/*/` directories are automatically bind-mounted over their `/etc/` and `/var/lib/` counterparts by the `pistar-bindmounts` init script at boot — empty directories are seeded from rootfs defaults on first use. `/data/etc/dhcpcd`, `/data/var/lib/pistar-mcp` and `/data/var/lib/raspine-watchdog` (the watchdog's boot record and events) are created at boot if missing, so older installs gain them too.

| Path | Bind Mount Source | Contents |
|------|-------------------|----------|
| `/home` | `/data/home` | User home directories |
| `/etc/dropbear` | `/data/etc/dropbear` | SSH host keys |
| `/etc/wpa_supplicant` | `/data/etc/wpa_supplicant` | WiFi configuration |
| `/etc/dhcpcd` | `/data/etc/dhcpcd` | `dhcpcd.conf` (static addressing); `/etc/dhcpcd.conf` is a symlink to it |
| `/etc/mmdvmhost` | `/data/etc/mmdvmhost` | MMDVM-Host, MMDVM-Display and MMDVM-Info configuration |
| `/etc/dmrclients` | `/data/etc/dmrclients` | DMR gateway/client configs |
| `/etc/dstarclients` | `/data/etc/dstarclients` | D-Star gateway/client configs |
| `/etc/ysfclients` | `/data/etc/ysfclients` | YSF gateway/client configs |
| `/etc/nxdnclients` | `/data/etc/nxdnclients` | NXDN gateway/client configs |
| `/etc/p25clients` | `/data/etc/p25clients` | P25 gateway/client configs |
| `/etc/fmclients` | `/data/etc/fmclients` | FM gateway/client configs |
| `/etc/aprsclients` | `/data/etc/aprsclients` | APRS gateway configs |
| `/etc/pocsagclients` | `/data/etc/pocsagclients` | POCSAG gateway configs |
| `/etc/dstarrepeater` | `/data/etc/dstarrepeater` | D-Star repeater configs |
| `/var/lib/pistar-mcp` | `/data/var/lib/pistar-mcp` | Pi-Star MCP state (host file updates, backups) |

The `pi-star` password hash is kept in `/data/etc/pistar-user.conf`, created at boot if missing. Each newly installed slot restores it on its first boot; on later boots the saved copy is updated from `/etc/shadow`, so changes made with `passwd` or from the dashboard survive upgrades.

Adding persistence for a new package is as simple as creating its `/data/etc/<name>/` directory.

Only user state lives in these directories: packages install their configuration templates to `/usr/share/<name>/`, which belongs to the slot and is replaced by every upgrade. At boot, `pistar-bindmounts` removes templates that older packages left in `/data/etc/<name>/` once the active slot provides a replacement in `/usr/share/<name>/`, so stale templates never outlive the packages that shipped them.

## Boot Order

```
boot runlevel:
  localmount            mounts /boot/firmware, /data, /home bind mount
  pistar-bindmounts     bind mounts /data/etc/*/ and /data/var/lib/*/ over the rootfs
  pistar-config         processes config file if present; keeps the saved password hash in step
  pistar-boot-watchdog  increments boot counter if PENDING
  pistar-data-resize    expands /data on first boot
  raspine-watchdog      feeds the Pi's hardware watchdog (raspine-watchdog package)
  raspine-watchdog-health  restarts Pi-Star MCP when it stops answering, reboots
                        when that does not help (never into a loop), records
                        how each boot ended
  wpa_supplicant        connects to WiFi
  dhcpcd                gets IP address

default runlevel:
  pistar-health-check   checks MCP and network, clears PENDING
  dropbear              SSH server (only when enable_ssh=true)
  crond                 runs scheduled updates set up by Pi-Star MCP
  ntpd                  keeps the clock set by NTP (pool.ntp.org, time.cloudflare.com)
```

There is no real-time clock: each boot starts at the last shutdown time
(`swclock`), and a new or replaced system at the image's date. `ntpd`
retries until a server answers and steps the clock however far it is out;
whenever an address comes up (DHCP or static, IPv4 or IPv6) dhcpcd's
`30-time-sync` hook restarts it, so the clock is set straight away.

## Compatibility

Pi-Star OS works with **all** Raspberry Pi models:

| Series | Models |
|--------|--------|
| **Classic** | Pi 1 Model A/B/B+ |
| **Zero** | Pi Zero, Zero W, Zero 2 W |
| **Standard** | Pi 2B, 3A+/B/B+, 4B, 5 |
| **Compute** | CM1, CM3, CM3+, CM4, CM4S |
| **Special** | Pi 400, Pi 500 |

## Network Configuration

### Ethernet
DHCP is enabled by default on `eth0`. No configuration needed. A USB Ethernet adapter works the same way: its driver loads when it is plugged in and it comes up as `eth0` (or `eth1` beside a built-in port).

### Wired and WiFi Together
With more than one interface up (wired and WiFi, or a USB Ethernet adapter), the `raspine-netroute` package's dhcpcd hook gives each interface a routing table of its own, and each of its addresses (IPv4 and IPv6) a rule using it: a reply always leaves by the interface its address belongs to, so the hotspot answers on both. New connections still go out by the preferred interface (wired first). The tables and rules follow dhcpcd as interfaces come and go; with one interface they change nothing.

### WiFi

**Method 1: Boot Configuration (Recommended)**
Use `pistar-config.txt` as described in [Boot Configuration](#boot-configuration).

**Method 2: Manual Configuration**
```bash
# Edit wpa_supplicant config (persists via /data bind mount)
sudo nano /etc/wpa_supplicant/wpa_supplicant.conf

# Add a network block:
# network={
#     ssid="YourNetwork"
#     psk="YourPassword"
# }

# Restart wpa_supplicant
sudo rc-service wpa_supplicant restart
```

## Package Management

Pi-Star OS uses Alpine's `apk` package manager:

```bash
# Update package index
apk update

# Install packages
apk add nano htop git

# Search for packages
apk search nginx

# Remove packages
apk del package-name
```

## Service Management (OpenRC)

```bash
# List all services
rc-status

# Start/stop/restart services
rc-service dropbear restart

# Enable/disable at boot
rc-update add myservice default
rc-update del myservice default
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| **No network** | Check cable/WiFi config, verify with `ip addr show` |
| **WiFi not connecting** | Check country code and password, inspect with `wpa_cli status` |
| **SSH refused** | SSH is off unless turned on (dashboard Security settings, or `enable_ssh=true`); then check `rc-service dropbear status` |
| **Config not applied** | File must be named exactly `pistar-config.txt` on the boot partition |
| **Boot loop** | Watchdog will auto-rollback after 3 failed boots |
| **Hangs, or Pi-Star MCP stops answering** | RasPINE's watchdog (`raspine-watchdog` package, installed in every image): the Pi's hardware watchdog resets a system frozen for 2 minutes, or a shutdown or reboot that has not finished in 2 minutes; Pi-Star MCP is restarted when its heartbeat stops, the hotspot rebooted after 3 restarts that do not help (at most 3 such reboots in 6 hours, none after two that never got healthy). Events: `/var/lib/raspine-watchdog/events` |
| **Recovery** | Pop SD card out, mount boot partition on PC, drop `pistar-config.txt`, reboot |

## Technical Details

### What Comes From Where

**From Raspberry Pi OS:** Kernel images, device tree blobs, kernel modules (`/usr/lib/modules/*`), firmware blobs (`/usr/lib/firmware/*`), boot configuration files

**From Alpine Linux:** Complete userland (musl libc), OpenRC init system, BusyBox utilities, apk package manager, Dropbear SSH server

**Pi-Star OS Specific:** A/B partition scheme, boot watchdog and health check, upgrade/rollback system, boot configuration processor, persistent /data partition

## Contributing

Contributions are welcome! Please open an issue or submit a pull request.

```bash
git clone https://github.com/MW0MWZ/Pi-Star_OS.git
cd Pi-Star_OS
```

## License

This project combines components from:
- **Raspberry Pi OS** - [Raspberry Pi OS License](https://www.raspberrypi.org/documentation/linux/kernel/license.md)
- **Alpine Linux** - [Alpine License](https://www.alpinelinux.org/about/)

## Acknowledgments

- [Raspberry Pi Foundation](https://www.raspberrypi.org) for kernel and firmware
- [Alpine Linux Team](https://alpinelinux.org) for the minimal userland
- [RasPINE](https://github.com/MW0MWZ/RasPINE) for the base platform and APK repository
- The Amateur Radio community for continuous support

---

<div align="center">

**Built for the Raspberry Pi and Amateur Radio communities**

*Maintained by Andy Taylor (MW0MWZ)*

[Releases](https://github.com/MW0MWZ/Pi-Star_OS/releases) | [Issues](https://github.com/MW0MWZ/Pi-Star_OS/issues)

</div>
