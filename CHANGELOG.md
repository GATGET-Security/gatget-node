# Changelog

All notable user-visible changes. Format based on
[Keep a Changelog](https://keepachangelog.com/); versions follow
[SemVer](https://semver.org/).

## [Unreleased]

### Added – first test version (0.1.0)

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
