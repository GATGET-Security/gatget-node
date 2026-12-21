# Changelog

All notable user-visible changes. Format based on
[Keep a Changelog](https://keepachangelog.com/); versions follow
[SemVer](https://semver.org/).

## [Unreleased]

### Changed

- **Terminal session bar:** the "New" chip is gone; the + in the app bar opens new sessions, and the whole bar is used for the open sessions.
- **Signing:** every APK, from CI and from releases, is signed with one permanent release key as soon as it is set up (docs/release.md). Afterwards every build installs as an update. Test builds signed with the old key have to be uninstalled once.


## [0.2.1] – 2026-12-21

Polish after the field test of 0.2.0 on a Samsung phone with a real Proxmox server.

### Added

- **Dashboard history:** tap the CPU, RAM or network chart for a larger history.
  - Timeframes are Proxmox's own: hour, day, week, month and year.
  - Touch a point to read its value. Latest, average and peak are shown, plus in/out for the network.
  - Only data Proxmox reports is shown. Gaps stay gaps.
- **Silent container consoles:** an LXC console that connects but shows nothing now gets a short hint instead of a bare cursor. This typically happens when the login prompt was printed before the app attached.
  - The hint lists likely causes from the container's console settings.
  - A *Send Enter* button redraws the prompt. Nothing is sent automatically.
  - If the server never confirmed the session, the hint points to the connection instead.
- **Diagnostics** (Settings → Diagnostics): a local error log you can share, copy or clear. It holds only connection, network, terminal and update events and errors.
  - It is sanitized: no passwords, tokens, addresses, server, node or guest names, and no terminal input or output.
  - Nothing is sent automatically.
- **Optional update check** (Settings → Updates). It is off by default and asks GitHub for the latest release without any account or token.
  - A downloaded APK is offered only if its SHA-256, app ID, versionCode and signing certificate pass verification.
  - Android's installer always asks for confirmation.
  - While the repository is private, the app explains that no public release is visible.

### Changed

- **Dashboard alerts** are sorted by urgency and can be collapsed. The collapsed summary keeps the count and the highest urgency. The choice is remembered.
- **Terminal session bar:**
  - the active session always scrolls into view
  - long names are shortened, with the full name as a tooltip
  - *New* stays pinned at the end
  - screen readers announce the number of sessions
- **Small screens and large text** (checked at 320, 360 and 393 dp, text up to 150 %, English and German):
  - choice fields switch to chips instead of breaking words such as "SLAAC" (IPv4/IPv6, BIOS, SSH login method, theme, restore, clone, downloads)
  - list rows, resource headers, state labels, long IPv6 addresses, disk temperatures and the create sheet no longer overflow
- **Keyboards:** CPU, RAM, swap and disk size open a numeric keyboard. Address fields keep "/" and turn off autocorrect.
- **Test builds:** all are signed with the same pinned test key and keep installing over each other. CI never generates a new key, verifies the certificate of every APK, and never switches test builds to another key.

### Fixed

- Terminal tabs that had given up reconnecting now recover when the network changes or the app returns to the foreground.
- A slow, outdated connection attempt can no longer replace a newer terminal session.
- The cluster history no longer shows partial sums while a node is missing samples.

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
