# GATGET Node for Proxmox VE

[![CI](https://github.com/GATGET-Security/gatget-node/actions/workflows/ci.yml/badge.svg)](https://github.com/GATGET-Security/gatget-node/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

A modern, intuitive and open-source mobile client for **Proxmox VE**. It runs
on Android, with iOS planned.

**No cloud, no account, no telemetry, no ads.** The app talks directly to your
Proxmox server over HTTPS. Credentials stay encrypted on your device. The only
other connection is the optional update check, which is off by default and asks
GitHub for the latest release without any account or token.

<p>
  <img src="docs/images/dark_02_dashboard.png" width="200" alt="Dashboard (dark)">
  <img src="docs/images/light_03_instances.png" width="200" alt="Instances (light)">
  <img src="docs/images/dark_04_detail.png" width="200" alt="Instance details (dark)">
  <img src="docs/images/light_06_storage.png" width="200" alt="Storage (light)">
</p>

> **Status: test version 0.3.0.** Monitoring, the terminal and the LXC console
> have been used on a real Proxmox server. The management features added in
> 0.2 and the backup management and node page added in 0.3 are complete in
> demo mode and still being validated against real servers. See
> [docs/context/STATUS.md](docs/context/STATUS.md).

## Features

- **Overview:**
  - alerts for full storage, failed or overdue backups, disk/SMART and ZFS problems, offline nodes and connection errors
  - CPU, RAM, storage and network load with history sparklines
  - running and stopped instances (tap to filter), sortable favorites
  - a compact system summary per node; tap a node for its page
  - task center with filters (node, instance, period, type, result) and full task logs
- **Instances:**
  - search, filter (LXC/VM, running/stopped) and sorting
  - details with resources, IP addresses, hardware, network, backups and task history
  - create containers and VMs with step-by-step wizards; download templates and ISO images
  - edit CPU, RAM, disks and network; notes; snapshots; clone; delete; backup and restore
- **Power actions:** start, shutdown, reboot, force stop, pause/resume.
- **Safe actions:** privileges are checked first (unknown stays unknown), destructive actions name their target and ask for confirmation, a double tap or a server switch cannot run them twice or elsewhere, and every action is followed as a Proxmox task. Success is shown only after Proxmox confirms it.
- **Terminal:**
  - node shells and LXC consoles (termproxy), and direct **SSH** with password or key
  - SSH host keys are confirmed on first use and pinned; a changed key blocks the connection
  - extra keys (Esc, Tab, sticky Ctrl/Alt, arrows, Home/End, PgUp/PgDn), copy and paste, full screen, adjustable font size
  - saved commands that are only typed in, never run automatically
  - several sessions; automatic reconnect after network changes
  - VMs open their noVNC console in the browser
- **Node page:** CPU, RAM, swap, load, uptime and versions, network interfaces, bridges and VLANs (read-only), disks with SMART and ZFS, available updates (read-only), recent tasks, and confirmed reboot/shutdown.
- **Storage:** ZFS pool health, physical disks with SMART wear and temperature, storages.
- **Backup management:** jobs with schedule, next and last run, create/edit/enable/run now, retention rules; per-instance status (failed, overdue, not covered, unknown); archives by instance, storage and date with PBS verification state; protect and delete; cleanup only after a preview and a typed confirmation; warnings for full backup targets.
- **Robust on the go:** network changes (Wi-Fi, mobile data, VPN) are detected; last known data stays visible and is marked as outdated.
- **Multiple servers and clusters**, with a quick server switcher.
- **Security:**
  - API token (recommended) or password login with TOTP / recovery-key 2FA
  - TOFU certificate pinning for self-signed certificates, enforced on every connection
  - secrets in Android Keystore / iOS Keychain, bound to the server identity they were entered for
  - optional biometric app lock
  - no backups of app data
- **Diagnostics:** a local, sanitized error log (no credentials, addresses, names or terminal content) that you can share or copy for bug reports. Nothing is sent automatically.
- **Demo mode** with a realistic simulated homelab. Try everything without a server.
- **German and English**, light and dark theme.

## Install

- **Releases:** download `gatget-node-<version>.apk` from the
  [releases page](https://github.com/GATGET-Security/gatget-node/releases) and check it with
  `sha256sum -c gatget-node-<version>.apk.sha256`.
- **Test builds:** every push builds an APK in GitHub Actions. Open the latest
  [CI run](https://github.com/GATGET-Security/gatget-node/actions/workflows/ci.yml)
  and download the `gatget-node-*` artifact.

Android 7.0 or newer is required. Test builds from CI are signed with the
test key, so each newer test build installs as an update over the previous
one. Public releases will be signed with a separate release key on a
protected path (see [docs/release.md](docs/release.md)); moving from a test
build to a release build needs one reinstall. The optional in-app update
check (Settings → Updates) only offers an APK whose checksum, app ID,
versionCode and signing certificate pass verification.

## Connect your server

1. In the Proxmox web UI, open **Datacenter → Permissions → API Tokens → Add**.
   - Create a token, e.g. `root@pam!gatget`.
   - With privilege separation, grant it a role: `PVEAuditor` for read-only access, `PVEVMUser` for power actions and consoles, `PVEVMAdmin` plus `PVEDatastoreUser` for creating and changing instances. The app checks privileges and explains what is missing.
2. In the app, tap **Add server** and enter the address (e.g. `192.168.1.10`), the token ID and the secret.
3. Review the certificate fingerprint. Proxmox uses a self-signed certificate by default. Compare it under **Node → System → Certificates**, then trust it.

## Build from source

Requirements: Flutter 3.50.x (stable), plus the Android SDK for APK builds.

```bash
flutter pub get
flutter test
flutter run                 # or: flutter build apk --release
```

See [AGENTS.md](AGENTS.md) for all commands and project rules.
[docs/architecture.md](docs/architecture.md) explains how the app is structured.

## Documentation

- [Architecture](docs/architecture.md)
- [Architecture decision records](docs/adr/)
- [Evaluation of existing clients](docs/research/client-evaluation.md)
- [Design notes and deviations from the mockups](docs/design/mockup-deviations.md)
- [Project status and validation debt](docs/context/STATUS.md)
- [Release and signing](docs/release.md)

## Contributing and security

Contributions are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md).
Report vulnerabilities privately as described in [SECURITY.md](SECURITY.md).

## License and trademarks

The code is licensed under the [Apache License 2.0](LICENSE).

The name **GATGET** and the GATGET Node logo are trademarks of their owner and
are not covered by the code license. See [TRADEMARKS.md](TRADEMARKS.md).

Proxmox® is a registered trademark of Proxmox Server Solutions GmbH. This is an
independent project and is not affiliated with Proxmox Server Solutions GmbH.
