# 0006 – Demo mode as a first-class repository implementation

**Status:** Accepted · **Date:** 2026-12

## Context

- Contributors, reviewers and store reviewers need to try the app without a Proxmox server.
- Automated tests must **never** use production homelab credentials.
- UI tests with ad-hoc mocks tend to drift from reality.

## Decision

`DemoProxmoxRepository` implements the full `ProxmoxRepository` interface with
a realistic simulated homelab, the "Homeserver" with node `pve`:

- 16 cores, 64 GiB RAM, ZFS on an NVMe drive, an SMB backup share
- 5 LXCs (Fileserver, Pi-hole, Jellyfin, Jellyfin-App, Nextcloud), 2 VMs (Home Assistant, Windows 11) and a template
- Smoothly changing metrics with RRD history
- Seeded task history, including a backup warning and a failed start
- Power actions and backups run as timed tasks and change state
- `DemoShellSession` offers a shell with common commands (`pct list`, `df -h`, `free -h`, …)

The demo is a normal server profile (`ServerProfile.demo`), selectable from
the welcome page or the settings, and clearly labeled "Demo".

## Consequences

- Widget tests exercise the real screens against the demo repository with `latency: 0`.
- The demo must be updated when the repository interface grows. The compiler enforces this.
- Real API behavior is covered separately by `ProxmoxClient` tests with `MockClient`.
