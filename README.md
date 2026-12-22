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
  <img src="docs/images/light_10_maintenance.png" width="200" alt="Updates and maintenance (light)">
</p>

> **Status: test version 0.6.0.** Monitoring, the terminal, the LXC console and package
> updates have been used on a real Proxmox server. Instance and backup
> management, restarts and release upgrades are complete in demo mode and tested
> in isolated environments, but not yet validated on real Proxmox servers.
> Try updates on a system you can restore first. See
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
- **Updates and maintenance** for Proxmox nodes, running containers, VMs and other SSH hosts:
  - a main view of its own, with the number of systems that need you in the navigation bar
  - one overview: updates, security updates, needed restarts, outdated systems, time of the last check
  - package list with installed and new version, changelog, download size and security marking where the system provides it
  - install with live progress; the update keeps running on the server when your phone loses the connection, and the app finds it again
  - no extra setup when you are signed in as `root@pam`; otherwise the app asks when you install: root password for this session, or a matching SSH host
  - restart from where the need is shown: confirmed, with the affected instances by name, and followed until the system is back; a container that does not shut down is only switched off if you decide so
  - node certificates, newer container templates and the update history in one place
  - several systems one after the other, each with its own confirmation
  - release upgrades (Debian, Ubuntu): checks, backup first, then a guided console. Proxmox VE: readiness check with the official checklist
  - nothing is restarted, repaired or upgraded to a new release automatically
- **Node page:** CPU, RAM, swap, load, uptime and versions, network interfaces, bridges and VLANs (read-only), disks with SMART and ZFS, package sources, recent tasks, and confirmed reboot/shutdown.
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
- **Eight languages:** English, German, Spanish, French, Indonesian, Portuguese (Brazil), Russian and simplified Chinese. Light and dark theme.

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

### Installing updates

Proxmox has no API for installing packages, so the app uses SSH for this:

- **Node and its containers:** save an SSH host for the node (root, or a user whose `sudo` works without a password) and assign it on the node's update page. Containers need no access of their own; the app uses `pct exec` on the node.
- **VMs:** assign an SSH host to the VM, or use the QEMU guest agent (needs `VM.GuestAgent.Unrestricted` on Proxmox VE 9, `VM.Monitor` on 8).
- **With an API token only,** you still see the pending updates of your nodes.

Before anything runs, the app checks that the SSH host really is the node or
VM it is assigned to. The full list of functions and permissions is in
[docs/research/update-management.md](docs/research/update-management.md).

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
- [Update management: possibilities and permissions](docs/research/update-management.md)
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
