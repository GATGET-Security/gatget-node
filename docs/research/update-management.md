# Update management: what is possible, and what is needed

*As of 2026-12, checked against the public sources and documentation of
Proxmox VE 8 and 9. Decisions: [ADR 0015](../adr/0015-maintenance-engine.md),
[ADR 0016](../adr/0016-guided-release-upgrades.md).*

## Requirements by function

| Function | Way | Needs |
|---|---|---|
| See pending node updates | API `apt/update` | `Sys.Audit` or `Sys.Modify` on `/nodes/{node}` |
| Refresh the node's package lists | API `POST apt/update` | `Sys.Modify` |
| Changelog of a node package | API `apt/changelog` | `Sys.Modify` |
| Package sources, installed versions | API `apt/repositories`, `apt/versions` | `Sys.Audit` |
| Node certificate expiry | API `certificates/info` | any signed-in user |
| **Install node updates** | SSH to the node | root, or `sudo` without password |
| Proxmox upgrade console | `termproxy`, `cmd=upgrade` | `root@pam` signed in with password (no API token) |
| **Check and install in a running container** | SSH to its node, `pct exec` | root, or `sudo` without password, on the node |
| **Check and install in a VM** | assigned SSH host | root, or `sudo` without password, in the VM |
| … without SSH | guest agent `agent/exec` | agent installed and running; `VM.GuestAgent.Unrestricted` (PVE 9) or `VM.Monitor` (PVE 8) |
| Systems outside Proxmox | SSH host | root, or `sudo` without password |
| Proxmox checklist (`pve8to9`) | SSH to the node | root, or `sudo` without password |
| Backup before an upgrade | API `vzdump` | `VM.Backup`, `Datastore.AllocateSpace` |
| Snapshot | API | `VM.Snapshot` |

## Package managers

| System | Check | Install | Security marking | Size |
|---|---|---|---|---|
| Debian, Ubuntu (apt) | yes | yes | yes, by archive | yes |
| Fedora, RHEL family (dnf) | yes | guided console (ADR 0018) | yes, by advisory, if the repository has them | no |
| Alpine (apk) | yes | yes | no: Alpine publishes none per package | no |
| openSUSE (zypper), Arch (pacman) | detected only | guided console | no | no |
| Windows, appliances without a shell | explained as unsupported | no | – | – |

`apt` marks a package as security update when the version comes from the
security archive. Proxmox's own repositories have no such archive: updates
from them carry no mark, and the app says that instead of "no security
updates".

## Does a running update survive?

| Situation | Update in the background job | Console step |
|---|---|---|
| Wi-Fi/mobile/VPN change, app closed, phone off | continues; found again by its id | LXC console: continues under `dtach`; SSH or node shell: ends, unless `tmux`/`screen` is used |
| Server switched in the app | continues; shown again after switching back | session closes, see above |
| Managed system restarts | ends; reported as interrupted | ends |
| Answer to the start request lost | looked up by id; not sent again | – |

## Docker and Compose

Useful in the long run, but not as a button in this version.

- A container image has no update in the sense of a package manager. A new
  image means a new container; whether data survives depends on volumes the
  app cannot judge.
- The source of truth is the Compose file (or Portainer, a Git repository,
  Ansible …). An update that bypasses it is undone or breaks later.
- Finding out whether a newer image exists needs requests to registries,
  with rate limits and possibly credentials. The app itself must not make
  them (privacy); the managed host would have to.
- Tags such as `latest` say nothing about breaking changes.

A sensible first step would be **read-only**: list Compose projects
(`docker compose ls`), their images and age, over the same SSH way. A later
step could be a guided console with `docker compose pull && docker compose
up -d` in the project's own directory, after a backup of the guest. Both fit
the existing engine as another script and another list; nothing in it has to
change.

## App-specific updates

Pi-hole, Jellyfin, Nextcloud and others are installed in many ways (package,
script, image, archive). An instance name proves nothing. Where an app comes
from a package source, it already is part of the normal update. Anything
else stays with the app's own updater.
