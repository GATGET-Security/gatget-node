# GATGET Node for Proxmox VE

[![CI](https://github.com/GATGET-Security/gatget-node/actions/workflows/ci.yml/badge.svg)](https://github.com/GATGET-Security/gatget-node/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

A modern, intuitive and open-source mobile client for **Proxmox VE**. It runs
on Android, with iOS planned.

**No cloud, no account, no telemetry, no ads.** The app talks directly to your
Proxmox server over HTTPS. Credentials stay encrypted on your device.

<p>
  <img src="docs/images/dark_02_dashboard.png" width="200" alt="Dashboard (dark)">
  <img src="docs/images/light_03_instances.png" width="200" alt="Instances (light)">
  <img src="docs/images/dark_04_detail.png" width="200" alt="Instance details (dark)">
  <img src="docs/images/light_06_storage.png" width="200" alt="Storage (light)">
</p>

> **Status: early test version (0.1).** All features are complete in demo mode.
> Real-server support is implemented but still being validated on real
> hardware. See [docs/context/STATUS.md](docs/context/STATUS.md).

## Features

- **Overview:**
  - CPU, RAM and storage load with history sparklines
  - running and stopped instances
  - favorites
  - recent tasks with full task log
- **Instances:**
  - search, filter (LXC/VM, running/stopped) and sorting
  - details with resources, IP addresses, hardware, network, backups and task history
- **Power actions:** start, shutdown, reboot, force stop, pause/resume. Disruptive actions ask for confirmation and are tracked as Proxmox tasks.
- **Terminal:**
  - native terminal for node shells and LXC consoles (termproxy)
  - an extra-keys row (Esc, Tab, sticky Ctrl/Alt, arrows)
  - multiple sessions
  - VMs open their noVNC console in the browser
- **Storage:** ZFS pool health, physical disks with SMART wear and temperature, storages, backup jobs, latest backup per guest, backups on demand.
- **Multiple servers and clusters**, with a quick server switcher.
- **Security:**
  - API token (recommended) or password login with TOTP / recovery-key 2FA
  - TOFU certificate pinning for self-signed certificates
  - secrets in Android Keystore / iOS Keychain
  - optional biometric app lock
  - no backups of app data
- **Demo mode** with a realistic simulated homelab. Try everything without a server.
- **German and English**, light and dark theme.

## Install a test build

Every push builds a release APK in GitHub Actions. Open the latest
[CI run](https://github.com/GATGET-Security/gatget-node/actions/workflows/ci.yml),
download the `gatget-node-*` artifact and install the APK. Android 7.0 or newer
is required.

## Connect your server

1. In the Proxmox web UI, open **Datacenter → Permissions → API Tokens → Add**.
   - Create a token, e.g. `root@pam!gatget`.
   - With privilege separation, grant it a role: `PVEAuditor` for read-only access, `PVEVMUser` for power actions and consoles.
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
