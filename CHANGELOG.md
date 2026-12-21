# Changelog

All notable user-visible changes. Format based on
[Keep a Changelog](https://keepachangelog.com/); versions follow
[SemVer](https://semver.org/).

## [Unreleased]

## [0.2.0] – 2026-12-21

### Added

- **Instance management** from the instances tab (+ button):
  - step-by-step wizards for containers (template, VMID, hostname, CPU, RAM, swap, disk, network, unprivileged mode, SSH key and/or password) and VMs (ISO, VMID, name, CPU, RAM, disk, boot order, network, guest agent)
  - nodes, storages, bridges, templates and ISOs come from the server; the next free VMID is proposed
  - download of container templates (appliance list) and ISO/template files by HTTPS URL with optional checksum
  - clone (full or linked), delete (stopped guests only, typed VMID), restore from backup (new VMID or replace)
  - edit CPU, RAM, swap, disk size and network devices; pending changes are shown
  - snapshots: create (optionally with RAM), list, roll back, delete
- **Task tracking:** every action follows the Proxmox task with a live log and reports success only after Proxmox confirms it. Missing privileges are explained before an action is offered.
- **Dashboard alerts:** full storage, failed or overdue backups, SMART/wear problems, degraded ZFS pools, offline nodes and connection errors, each with a shortcut.
- Network throughput on the dashboard (node RRD data).
- Tapping the running/stopped counters opens the instance list with that filter.
- Favorites can be reordered.
- **Terminal:**
  - direct SSH with password or private key, host keys confirmed on first use and pinned; a changed key blocks the connection
  - automatic reconnect after network loss (as a new session, clearly marked)
  - full screen, adjustable font size, copy of the selection, paste with a preview for multi-line text
  - saved commands that are typed in but never run automatically
  - several sessions per target, extra keys Home/End/PgUp/PgDn and more
- Network changes (Wi-Fi, mobile data, VPN) are detected; connections are renewed and data reloaded.
- Last known data stays visible when the server is unreachable and is marked with its time.
- Settings: haptic feedback on/off, terminal font size.
- Android back button: sub-pages go back, other tabs return to the overview, the overview exits only on a second press within two seconds.
- Release workflow: signed APK plus SHA-256 checksum, refuses unsigned, debug-signed or differently signed builds.

### Changed

- More compact cards, lists and spacing; long instance names wrap to two lines.
- System bars follow light/dark mode; subtle animations and haptic feedback.
- Scroll positions and instance filters are kept across tab switches.
- Pull to refresh on all main lists.
- APKs contain arm64-v8a and armeabi-v7a only (smaller download).
- `versionCode` is now time-based, so every newer build installs over older ones.

### Fixed

- SSD wear: Proxmox reports *remaining* life. 0.1 showed it as life used, so new drives (e.g. a Samsung 990 Pro at 100 % remaining) were flagged critical. Unknown values no longer raise warnings.
- Actions confirmed in the guest action sheet could be dropped silently.

## [0.1.0] – 2026-12-20

### Added – first test version

- Dashboard:
  - load (CPU/RAM/storage) with sparklines
  - instance counters
  - nodes (clusters)
  - favorites
  - recent activity and task log
- Instances:
  - search, LXC/VM and running/stopped filters, sorting
  - instance details: resources, IP addresses, hardware, network, backups, task history, notes
- Power actions (start, shutdown, reboot, force stop, pause/resume) with confirmation and task tracking.
- Native terminal (termproxy) for node shells and LXC consoles:
  - extra-keys row
  - multiple sessions
  - VM console opens in the browser
- Storage tab:
  - ZFS pools
  - physical disks (SMART wear, temperature)
  - storages, backup jobs, latest backup per guest
  - backup on demand
- Servers:
  - API token or password login with TOTP/recovery 2FA
  - TOFU certificate pinning
  - multiple servers with switcher
  - certificate management
- Settings: language (system/de/en), theme (system/light/dark), auto refresh, biometric app lock, privacy statement, licenses.
- Demo mode with a realistic simulated homelab.
- Android: adaptive launcher icon, backups of app data disabled.
- CI: format, analyze and tests, plus a release APK artifact on every push.
