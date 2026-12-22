# Update management: what is possible, and what is needed

*As of 2026-12, checked against the public sources and documentation of
Proxmox VE 8 and 9. Decisions: [ADR 0015](../adr/0015-maintenance-engine.md),
[ADR 0016](../adr/0016-guided-release-upgrades.md),
[ADR 0019](../adr/0019-root-session-channel.md),
[ADR 0020](../adr/0020-restarts.md).*

## Requirements by function

| Function | Way | Needs |
|---|---|---|
| See pending node updates | API `apt/update` | `Sys.Audit` or `Sys.Modify` on `/nodes/{node}` |
| Refresh the node's package lists | API `POST apt/update` | `Sys.Modify` |
| Changelog of a node package | API `apt/changelog` | `Sys.Modify` |
| Package sources, installed versions | API `apt/repositories`, `apt/versions` | `Sys.Audit` |
| Node certificate expiry | API `certificates/info` | any signed-in user |
| **Install node updates** | root session of Proxmox | `root@pam` signed in with password (no API token) |
| … or | SSH to the node | root, or `sudo` without password |
| Proxmox upgrade console | `termproxy`, `cmd=upgrade` | `root@pam` signed in with password (no API token) |
| **Check and install in a running container** | `pct exec` on its node, reached in one of the two ways above | as above |
| **Check and install in a VM** | assigned SSH host | root, or `sudo` without password, in the VM |
| … without SSH | guest agent `agent/exec` | agent installed and running; `VM.GuestAgent.Unrestricted` (PVE 9) or `VM.Monitor` (PVE 8) |
| Systems outside Proxmox | SSH host | root, or `sudo` without password |
| Proxmox checklist (`pve8to9`) | on the node, as above | as above |
| Restart a node | API `nodes/{node}/status` | `Sys.PowerMgmt` on `/nodes/{node}` |
| Restart a VM or container | API `status/reboot` | `VM.PowerMgmt` on `/vms/{vmid}` |
| Restart another SSH host | SSH | root, or `sudo` without password |
| Backup before an upgrade | API `vzdump` | `VM.Backup`, `Datastore.AllocateSpace` |
| Snapshot | API | `VM.Snapshot` |

## Ways to install, compared

How the web interface does it: "Upgrade" opens a console on
`termproxy` with `cmd=upgrade`, which runs `pveupgrade --shell`, that is an
interactive `apt-get dist-upgrade`. There is no API call that installs
packages. (Sources: `PVE/API2/Nodes.pm`, `PVE/API2/APT.pm`, `bin/pveupgrade`
in pve-manager; `termproxy` in pve-xtermjs; read in December 2026.)

| | REST API | Proxmox upgrade console | Root session, shell replaced (ADR 0019) | SSH | LXC console | Guest agent (VM) |
|---|---|---|---|---|---|---|
| **Used for** | list, refresh, restart | guided alternative | nodes, containers | nodes, containers, VMs, other hosts | guided steps only | VMs |
| **Installs** | no | by hand | yes | yes | by hand | yes |
| **Security** | pinned TLS | pinned TLS | pinned TLS, node proven by its certificate | pinned host key, node proven by its certificate | pinned TLS | pinned TLS, VM proven by its MAC |
| **Rights** | `Sys.Audit`/`Sys.Modify` | `root@pam` with password | `root@pam` with password | root or `sudo` | login in the container | `VM.GuestAgent.Unrestricted` (9), `VM.Monitor` (8) |
| **API token** | yes | no | no, one extra sign-in | independent | with `VM.Console` | yes |
| **Reliability** | high | depends on the user | high if the shell answers, otherwise not used | high | depends on login and shell | good; the agent may restart itself |
| **Progress** | – | text on the screen | phase, output, result | phase, output, result | text on the screen | phase, output, result |
| **Errors** | HTTP and task status | not recognised | exit code, package state | exit code, package state | not recognised | exit code, package state |
| **Connection lost** | – | ends the upgrade | job continues on the system | job continues on the system | `dtach` keeps the shell | job continues on the system |
| **Resume** | – | no | found again by job id | found again by job id | by reconnecting | found again by job id |
| **Double installation** | – | only the lock of apt | job lock, plan digest, one request | job lock, plan digest, one request | only the lock of apt | job lock, plan digest, one request |
| **PVE 8 and 9** | yes | yes | same calls in both | yes | yes | different privilege |

Not used:

- **Typing commands into an interactive shell** and reading the screen:
  neither the state nor the result is reliable.
- **`pct exec` or a shell through the API:** does not exist. `lxc/{vmid}`
  has no counterpart to the `agent/exec` of VMs; the container console ends at a
  login prompt.
- **API tokens for the shell:** Proxmox compares the user name with
  `root@pam`. A token is another name and gets a login prompt.
- **Installing an agent** or extending rights: against the principles of
  this project.

## Is a restart needed?

| System | Certain | Only a hint |
|---|---|---|
| apt | `/run/reboot-required`; newer kernel that is started next | programs using replaced files (containers) |
| dnf | `needs-restarting -r` | – |
| apk | newer kernel | – |
| Proxmox node through the API | – | newer kernel in `apt/versions` |

A container has no kernel of its own. Results older than the last start of
the system no longer say anything and are shown as unknown.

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
| Wi-Fi/mobile/VPN change, app closed, phone off | continues; found again by its id | LXC console: continues under `dtach`; Proxmox upgrade console, SSH or node shell: ends, unless `tmux`/`screen` is used |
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
