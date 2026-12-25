# Files of containers through the Proxmox access: what is possible

> Built in 0.11.0, with writing from the start: [ADR 0036](../adr/0036-container-files-through-the-node.md)
> says what was decided and how the open question about leftover processes was settled.

*As of 2026-12-25, before it was built.
Measured on Proxmox VE 9.3 and 8.4, once each, in the disposable machine of
[testing.md](../testing.md), with an unprivileged Debian container; the rest
from the sources named below.*

## The question

Today every container needs an SSH server and an account of its own before the
app can show its files. The app often has root on the node already, for updates.
Can that access show the files of all containers, safely?

## Answer in short

**Yes, over SSH to the node, in one way:** start the SFTP server *of the
container inside the container* with
`pct exec <number> -- <path>/sftp-server` and speak SFTP with it. It works
today, keeps all rules for files the app has, and stays inside the container.
**An API token is not enough,** and neither is any other sign-in to the API:
Proxmox has no call for files of a running container.

**Recommendation: build it later as a block of its own**, as an option the
user switches on per server, reading only at first. It needs an ADR, because it
starts one fixed command on the node, and ADR 0029 allows none for files.
An SSH account in the container stays the better choice where it exists: it can
have fewer rights.

## Ways compared

| Way | Works | Needs | Safe | Verdict |
|---|---|---|---|---|
| REST API | no call for it: `lxc/{vmid}` has none for files or commands | – | – | not possible |
| API `file-restore` | reads files from backups on a Proxmox Backup Server, never the running container | rights on backup and storage | yes, reading only | useful for "restore one file", another topic |
| **`pct exec` + `sftp-server` in the container** | yes, all SFTP steps | root (or `sudo`) over SSH on the node; the container runs and has `sftp-server` | yes, see below | **recommended** |
| SFTP to the node, then `/proc/<pid>/root/…` or `pct mount` | yes | root on the node | **no** | rejected |
| `pct pull` / `pct push` | single files, no list, no rename, no delete | root on the node, a copy on the node each time | partly | rejected |
| `pct exec` + `ls`, `cat`, `tar` | partly | root on the node | paths in a command line, output to be guessed | rejected (ADR 0029, 0034) |
| Root console of Proxmox (ADR 0019) | text only, slow | `root@pam` with password | a terminal is no way for file contents | rejected |
| Switching on SSH in every container | yes | root on the node | changes foreign systems, opens a port | rejected |

## What was measured

| | Result on Proxmox VE 9.3 |
|---|---|
| 32 MiB with every byte value there and back | identical (SHA-256); nothing on the way changes the data |
| Speed | 1.0 s for both ways with a look at the folder, start 0.65 s (nested machine: only shows that it is not slow) |
| Where it runs | as root *of the container* (user 100000 on the node), under its AppArmor profile and seccomp filter |
| Owners | right as seen in the container; on the node the same file belongs to 100000 |
| A link in the container that points to `/etc` | SFTP in the container reads the container's `/etc/hostname` |
| The same link through `/proc/<pid>/root` on the node | **reads the node's `/etc/hostname`** |
| Connection cut off | nothing left after five seconds (8.4: see below) |
| No SFTP server / stopped / unknown number | exit 127 / 255 / 2, easy to tell apart |
| A user without root on the node | refused |
| Environment | `pct exec` hands on that of the SSH session, with the address of the phone; has to be emptied |

**Proxmox VE 8.4** gave the same for the data (identical), owners, links and all exit
codes. Two things differ or stay open there, on a slower and busier machine:

- Starting took up to 11 s, 32 MiB both ways 8 s. `pct` had not entered the container
  yet when the running processes were looked at, so AppArmor and seccomp were seen on 9.3 only.
- Five seconds after the connection was cut, `pct exec` was still there on the node.
  Whether it was still starting or stays behind is not known. **To be
  settled before anything is built** (a time limit or a clean end may be needed).

## Rights

- **On the node:** root, or `sudo` without a password for `pct`. A rule for
  `pct exec` alone is no smaller right: it is root in every container.
- **In the container:** always its root. An SSH account could be limited, this
  way cannot. A wrong tap reaches everything in it.
- **API token, other Proxmox users:** no way. A role like `PVEVMAdmin` allows the
  console, not files.

## Risks

1. **One access for all containers.** Who gets hold of the phone reaches the
   files of all containers, not of one. The access to the node allows
   that already; the app would make it a matter of two taps. Hence: off at first, per server,
   behind the app lock like everything else.
2. **A hostile container answers itself.** Its `sftp-server` may be anything. That is as with any
   SSH server: names, sizes and links from there are untrusted, and
   `FileOperations` treats them so. It cannot make the app write to the node,
   because the app never opens a path there.
3. **Entering a container from the node** had holes before: with
   CVE-2016-8649 a container could reach the node through `lxc-attach`. They are
   fixed, and the app enters containers for updates already, but a file session
   is open for longer.
4. **Links on the node.** The rejected way through `/proc` is the
   mistake behind several holes of `docker cp` (CVE-2018-15664 and later ones): root of the
   node follows a link the container made. A check before opening does not
   help, the link can change in between, and SFTP has no way to stay below a directory.
5. **Mounted folders.** What a container has mounted from the node or a NAS is
   changed there as well. The app would have to show these places before deleting.
6. **Little trace.** Proxmox writes no task for `pct exec`; only the SSH
   sign-in is in the log of the node.
7. **Which container it is** is certain here: number and node come from the
   proven node itself, no address or host key can be mixed up. Numbers are used
   again, though; `identityMarks` has to be compared as today.

## Limits

- Only running containers. Mounting a stopped one on the node is the rejected way.
- Only containers with `sftp-server`. Debian and Ubuntu templates have it with
  the SSH server. Alpine, minimal systems and containers made from OCI images usually do
  not. The app would say so and install nothing.
- The path differs (`/usr/lib/openssh`, `/usr/libexec/openssh`, `/usr/lib/ssh`; those
  other than Debian's are from memory, not tried).
- In a cluster the way to the node the container runs on is needed, and a migration ends the session.
- VMs: no counterpart. The guest agent reads and writes small files only, and lists none.

## If it is built

1. ADR: one fixed command, only the number changes, no path and no free text in it.
   `/usr/bin/env -i PATH=… /usr/sbin/pct exec <number> -- <one of a fixed list of paths>`.
2. The library can do it: `dartssh2` speaks SFTP over any channel. `SftpFs`,
   `FileOperations`, tabs, copies between systems and trash stay as they are; new are a
   kind of `FileConnection` and its place in "Set up".
3. The node proves itself with its certificate before each session, as for updates; then
   number and marks of the container.
4. First step reading only (`sftp-server -R`): look, download, copy to
   somewhere else. Writing after an independent security review.
5. Always visible: "as root, through node *pve*". An SSH host assigned to the
   container goes first.
6. Tests: the measurements above in `tool/pve/`, above all what is left after a cut
   connection on both versions, with a hostile container (links,
   exchanged `sftp-server`), privileged containers, mounted folders, Alpine, a cluster.

Should Proxmox add calls for files or commands in containers to its API (a file
manager was discussed on its mailing list in 2024), that would be the better
way: rights per container, a token would do, and it would be logged.

## Sources

- Measurement: commit "Measure SFTP inside a container through its node" of 2026-12-25 (`tool/pve/disposable_pve.sh`, removed again).
- [`pct` manual](https://pve.proxmox.com/pve-docs/pct.1.html); `pvesh ls /nodes/{node}/lxc/{vmid}` and `pvesh usage …/file-restore/download` on 9.3.
- Proxmox staff: [no generic push or exec for containers through the API](https://forum.proxmox.com/posts/858813/); [file manager discussion, 2024](https://lists.proxmox.com/pipermail/pve-devel/2024-July/064643.html).
- [CVE-2016-8649](https://nvd.nist.gov/vuln/detail/CVE-2016-8649) (`lxc-attach`), [CVE-2018-15664](https://nvd.nist.gov/vuln/detail/CVE-2018-15664) (`docker cp`).
- Our own: [ADR 0015](../adr/0015-maintenance-engine.md), [ADR 0019](../adr/0019-root-session-channel.md), [ADR 0029](../adr/0029-files-over-sftp.md), [ADR 0034](../adr/0034-files-across-systems.md).
