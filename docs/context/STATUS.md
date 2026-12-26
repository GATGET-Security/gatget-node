# Project status

*Living document. Update it at the end of every work session and keep it short.
Finished items move to CHANGELOG.md.*

**Last updated:** 2026-12-26 · **Version:** 0.12.1 (beta, pre-release, public)

## State

0.12.1 is a compact update for one-handed use: less empty space in Systems and
Maintenance, a second tap on Maintenance or Data changes the half, cards of the
overview are moved by press and hold, settings regrouped, terminal lists like those of
the maintenance. The owner approved its publication on 2026-12-26.

0.12.0 gives the app five new main views: Overview, Systems, Maintenance, Terminal,
Data (ADR 0037). Maintenance has the halves Updates and Backups, Data has Files and
Storage. The overview shows health only and can be arranged; nodes stand on top of
Systems. Files of VMs through the guest agent were measured on real Proxmox VE and
are **not** built: SSH stays the way (ADR 0038, [vm-files.md](../research/vm-files.md)).

The owner tried 0.12.0 on a Galaxy S26 Ultra: very positive, the navigation stays.

0.11.0 opens the files of containers through their node (ADR 0036); 0.10.1 made the file pages compact (ADR 0035).

0.10.0 makes the file manager work **across systems** (ADR 0034): all nodes, VMs
and containers on the first page, a wizard for SSH, quick access, tabs and two
panes, copies from one system to another, storage analysis, archives, trash, an
editor with colours, search and a look at the changes, links from alerts, Docker
and failed updates. The rules for writing and deleting files are those of
ADR 0029 and 0031, the proof of an SSH host that of ADR 0032. A new version on
`main` is released without an approval (ADR 0033, [release.md](../release.md)).
What is simulated and what is real: [testing.md](../testing.md).

| Check | Result |
|---|---|
| `flutter analyze`, `flutter test` | clean; all pass, eight languages, 320–393 dp, up to text ×1.5, dark and light |
| Real Docker 24, 28 and 29, Compose 2.29, 2.40 and 5.8 (disposable) | all 17 tests pass: inventory, private registry with a sign-in, images for several processors, actions, updates and ways back of projects and containers, everything that is refused, cut-off jobs, side effects of Compose |
| Disposable Proxmox VE 9 | all live tests pass (27 with 0.11.0), among them Docker in a container through the root console. In the first attempt of the 0.10.0 release the forced restart of a hanging container failed: Proxmox itself gave up after 10 seconds (`container did not stop`) in the nested machine, and the app said so. It came back once on 8.4 before 0.10.1: Proxmox waits 10 seconds for a container it has switched off, then reports an error and leaves it off. The test now demands that the app reports this, starts the container and demands that the second attempt succeeds |
| Disposable Proxmox VE 8.4 | all 20 live tests pass on 8.4.21. The first run ever found one gap in the app (updates without `Sys.Modify`, fixed) and one difference of the server (a backup may be restored over another guest) |
| Security review of Docker by an independent agent | 16 findings, most shown on a real Docker; all fixed with tests. A second independent check found 6 of the fixes incomplete; those are fixed as well, each with a test on Docker 28 and 29 |
| Real SSH servers (OpenSSH 8.9 and 9.6, Dropbear, SFTP only in a chroot) | all SFTP tests pass: saving, transfers, cut connections, deletion, hostile neighbours in the same directory, real ACLs, attributes and capabilities (ADR 0031); new in 0.10.0: copies between two servers, analysis, trash, archives. 9.6 looked at before the merge, 8.9 in `sftp.yml` |
| Security review of the file manager by an independent agent | 15 findings, then a recheck that found 8 gaps in the fixes; all fixed with tests, ACLs solved later (ADR 0031). The last fixes were not reviewed again |
| Security review of overwriting files (ADR 0031) by an independent agent | 9 findings (owners of a directory reading files of root, mixed files after an interrupted undo), then a recheck that found 4 more; all fixed with tests |
| Security review of 0.10.0 (ADR 0034) by two independent agents, one for the file operations, one for app and SSH | 18 findings, most shown with tests of their own; the worst: a copy continued after the source had changed was a mixture of both versions, a tiny archive could use up the memory, the menu of a system skipped the check whether the host still is that system. All fixed with tests. A recheck of the file operations found 5 gaps in the fixes; those are fixed with tests as well. A last check found nothing to hold the release for. Left over: a single read-only file (0400) copied without root has to be started again, instead of going on, if the connection breaks right before it gets its name (`FileOperations`, reopening fails with `permission`) |
| Review of the files tab (ADR 0032) by an independent agent, reading only | 8 findings (above all: a list and clipboard that outlived a change of the SSH host's address); fixed. A second review with tests of its own: 7 of 8 fixes hold; found that a clone with the same host key at the same address went unnoticed. Hosts now prove themselves each time |
| Security review of the automatic releases (ADR 0033) by an independent agent | 6 findings, the worst: a link in the checkout could have brought foreign programs next to the key; fixed with tests. Open by design: with one account, the approval for changes of the process stops mistakes, not intent. |
| 0.10.1 | looked at in pictures: 320 dp with text ×1.3, 360 and 393 dp, tablet; two servers, long names, one, two and seven tabs; dark and light. The menu keeps its place with one, two and six tabs (test) |
| Files of containers (0.11.0) | 27 live tests on real Proxmox VE 9 and 8 (`proxmox.yml`), privileged and unprivileged: every kind of change, a cut connection, restart, exchange, bind mounts, `sudo`; nothing on the node touched, no process left |
| Security review of 0.11.0 (ADR 0036) by an independent agent, with attacks on a real SSH server and an imitated node | 9 findings: 1 high (the new owner change could be led to `/etc/passwd`), 2 medium, 6 low; all fixed with tests. Two rechecks of the fixes found one more of the same kind (permissions by name), also fixed: about 29,000 attempts to exchange the name, none got through |
| 0.11.0 in pictures | risks, list, container, owner, questions, diagnosis, SSH menu and key bars: 320 dp with text ×1.3, 393 dp, tablet; dark and light |
| Release 0.11.0 | public on 2026-12-25 with the second run. The first stopped before signing: Maven refused a download (429), and on a very busy Proxmox VE 8 the proof of the node took longer than its limit (corrected). Looked at from outside: pre-release, immutable, tag at the tested commit, checksum and certificate right. The update code of 0.10.1 finds and downloads it, and reports 0.11.0 as up to date |
| Emulators (Android 7, 14, 16) | all flows pass on each, with the new ones for Docker and files; the release build passes on Android 15. One earlier run on Android 7 hung after the app was built, before the first test; the next one passed in 16 minutes, the cause is not known |
| 0.12.0, tests | `ci.yml` green on `7da22b1`: format, translations, analysis, all tests, release APK builds. Looked at in pictures: 320 dp with text ×1.3, 393 dp, tablet, a cluster with a node that is offline; dark and light |
| 0.12.0, Proxmox VE 9 and 8 | all live tests pass on `7da22b1`. On the way there: requests without an answer on connections Proxmox was closing (the app kept idle ones too long; fixed, not seen since), and version 8 answers with an error for drives without SMART (the app explains it, test added). Once, on 8, Proxmox gave up twice in a row on a forced stop after its own 10 seconds |
| 0.12.0, emulators | on `9b4e71f` (the same app as `7da22b1`): all flows on Android 7, 14 and 16, the release build on Android 15 with the new views looked at. The hanging runs on Android 7 were `adb install`, which sometimes never returns there; the script now tries that once more, as long as no test has begun. Remote access (`vpn.yml`) on `7da22b1`: green on Android 10 and 16 |
| Release 0.12.0 | public on 2026-12-26 with the first run, all its tests green. Looked at from outside: pre-release, immutable, tag at the tested commit `a750fa5`, checksum right, same certificate, package and permissions as 0.11.0, higher version code (517565 after 516713). The update code of 0.11.0 finds and downloads it. Not installed over 0.11.0 on a device yet |
| Guest agent "not running" on Proxmox VE 8 | one live test failed once after the merge of 0.12.0 (run 51932077358, "what a look inside says about SSH"), green on the same commit in the release run. Cause: Proxmox pings the agent for 3 seconds before each command; the busy nested VM did not answer in time. Nothing had been handed over. Reading queries now ask once more, writing ones never (ADR 0039, tests with imitated answers) |
| Release 0.12.1 | public on 2026-12-26 with the first run, all its tests green (Android 7, 14, 15, 16, remote access, Proxmox VE 8 and 9, Docker, SFTP). Looked at from outside: pre-release, immutable, tag at the tested commit `e28776e`, checksum and certificate right, version code 517790 after 517565. The update code of 0.12.0 finds and downloads it. Not installed over 0.12.0 on a device by us. Before the merge `adb install` hung on Android 7 in both attempts of one run, before any test; that job was run again and passed. If it comes back: restart Android before the second attempt (`tool/emulator/flows.sh`) |
| 0.12.1 | all tests pass. Looked at in pictures: 320 dp with text ×1.3, 393 dp, tablet, a cluster; dark and light; a card while it is dragged |
| 0.8.0: remote access, release build, release workflow | see CHANGELOG and [testing.md](../testing.md); not repeated, nothing in there changed |

## Validation debt

**Docker** (open when 0.9.0 was prepared, named in its release notes; all against real systems, never the production homelab):

- Docker in a VM through the guest agent, and on a host of its own through SSH: the ways are tested, Docker behind them only with imitations
- Rate limits of Docker Hub
- Portainer, Dockge, Home Assistant, Swarm, Podman, rootless and snap Docker: recognised from their labels and names, never seen for real
- GPU, macvlan, IPv6 and `network_mode: service:` setups; projects with dozens of containers
- A power failure in the middle of a Compose update
- A real phone: long lists, logs, TalkBack

**New views of 0.12.0 and 0.12.1** (likewise):

- A real phone: dragging cards with press and hold, the vibration, the second tap in everyday use
- The second look at a silent guest agent on a VM that really is that busy
- A real phone: swiping between the halves with gesture navigation, TalkBack, a long list of nodes
- Real clusters and several servers: nodes on top of Systems (tested with imitations)
- SMART of real SATA, SAS and NVMe drives (the format is from documents and earlier answers; the virtual drives have none)

**Files** (likewise):

- Files of containers through the node on real servers: a cluster (container on another node, migration while open), Alpine and other systems without Debian's paths, containers made from OCI images, NFS and CIFS mounts, quotas; on a phone over mobile data with pauses, and through a VPN
- The SSH diagnosis against real firewalls, fail2ban and NAS systems
- The key bar in full screen on a real phone, with a Bluetooth keyboard and TalkBack
- 0.10.0 was tried on one real phone (layout, everyday use). Still open: 0.10.1 and 0.11.0 there, a tablet with two panes, TalkBack on the tabs, large copies between two real servers over mobile data, battery use, archives of several GiB
- Trash on network shares and NAS systems; analysis of disks with millions of files
- Reasons for a failed SSH connection behind a real VPN and real firewalls

- The new tab and the assignment of SSH hosts on a real phone and with real systems: the proof through certificate and MAC is tested with imitations of the answers, also for containers
- A real phone: the system's file pickers, SD card, cloud folders, very large files, TalkBack
- Lock screen and vendor battery savers during a large transfer
- Servers other than OpenSSH and Dropbear (real NAS systems and their NFSv4 or Windows ACLs), `/etc/pve` on a real node
- SELinux labels, immutable files (writing into the file should keep or refuse them; never seen)

**Later, on real hardware or servers** (never against the production homelab):

- **Remote access:** other routers and phones than the owner's, IPv6-only and DS-Lite lines, other VPN apps, vendor battery savers, permission forgotten by Android
- VM console: Windows guests, French layout, tablets with keyboard and mouse
- Proxmox VE 8: `pve8to9 --full` with real findings, permissions of the guest agent with a token
- Cluster: second node through the SSH tunnel, HA guests, two-node restart
- Pinned kernels: file names used by `proxmox-boot-tool kernel pin` are from memory, not from the source
- Unusual root shells (other login shell, `/etc/motd`, own `.bashrc`); ticket renewal after two hours
- Alpine and Fedora/RHEL guests with their own mirrors; Debian 12 → 13 with the assistant
- Backups: PBS verification and encrypted archives, node in another time zone, overlapping jobs
- Alerts: SMART and wear on SATA, NVMe and HDD; degraded ZFS
- Node network page with bonds and pending changes
- Terminal: SSH key formats, keyboard-interactive, reconnect after Wi-Fi ↔ mobile ↔ VPN and long pauses
- Samsung phone: font, keyboard, share sheet, recents preview with app lock
- Installing an update from inside the app, 0.11.0 → 0.12.0 (finding and downloading it is tested against GitHub)
- ACME certificate, IPv6 literal host
- iOS has not been built yet (no macOS runner)

## Honest limitations

- **Installing updates needs root on the node:** the `root@pam` session (password), or SSH with root or password-less `sudo`. Proxmox has no API for it. With a token alone, node updates are read-only until the user signs in once more.
- **Restarting or shutting down a node** switches off guests that are too slow (Proxmox, usually after 3 minutes; no API option).
- **Proof of a node over SSH** uses public data (host name, certificate fingerprint); a wrongly assigned hostile host could send false reports (ADR 0022).
- **VMs** need the guest agent or an SSH host of their own.
- **Release upgrades** are guided, not executed by the app (ADR 0016). Proxmox VE major upgrades: readiness check only.
- **Security marking** depends on the source: Proxmox's own repositories and Alpine publish none per package.
- **dnf:** listed, but installed in the console (ADR 0018). **zypper, pacman, Windows:** recognised and explained, not managed.
- **Support dates** in the app are as of 2026-12-21 and need an update with each release (`core/maintenance/os_release.dart`).
- **Docker:** old images stay until the user removes them on the system. Going back does not bring data back. Projects whose files a tool keeps to itself are updated there. Podman and rootless Docker are not managed.
- **Docker and side effects:** Compose says itself what it would touch (`--dry-run`); very old versions cannot, but do not replace networks either.
- **Proxmox VE 8** shows pending updates of a node only with `Sys.Modify`; without it the app asks for access to the node.
- **CPU temperature:** the Proxmox API has no endpoint for it, so the app shows none.
- **Backup last run** is "not assignable" for schedules outside the supported calendar subset (date parts), for unknown node time zones and when two enabled jobs could have produced the same task. `/cluster/tasks` holds only recent history.
- **Multi-guest backup failures** cannot be attributed to a single guest from the task list; they stay listed for 7 days unless the same guest later succeeds.
- **Network configuration** is read-only on purpose: a wrong change to the management bridge can cut the app off its server.
- **Reconnect** opens a new shell; programs from the old one are not resumed. tmux/screen on the server keeps them running.
- **SSH:** no port forwarding or agent forwarding.
- **Files of containers through the node:** always as root of the container; it has to run and have `sftp-server`; the way ends with a restart or migration and is opened again. A container without a network card is only known by the name of its disk, which is used again with its number; the app says so once. The list of files a system depends on is a help against slips, not complete.
- **Files:** with the rights of the SSH user, no `sudo`. Copies, archives and copies to another system go through the phone; owners and ACLs do not reach another system, and nothing is moved there. Unpacking only into a new folder. No PDF view. Folder storages other than `local` do not lead to the analysis (path unknown). That an SSH host belongs to a system is checked each time; without a shell in it (nodes: root) only the user can say so, and a clone with the same host key and address goes unnoticed then. Transfers need the app open.
- **VPN:** one at a time on Android, and only while the app is used. A VPN of another app that is just connecting is invisible to the app and could lose its place (ADR 0024).
- **VM consoles:** no sound, no shared clipboard, layouts US, German and French; the browser cannot use the app's VPN.
- **First list of updates on a fresh node:** Proxmox needs up to a minute for it on slow hardware; the app gives up after 20 seconds and shows it on the next refresh.

## Next steps

1. **0.12.1:** what the owner finds on their phone (Galaxy S26 Ultra).
2. The APK is for ARM only (ADR 0010), but plugins bring small libraries for `x86_64`. Android on such a device (some Chromebooks) then takes the app for one of `x86_64` and probably cannot start it. True of all versions, not tried. Leave these libraries out and check it in `check_apk_libs.sh`.
3. Docker and SFTP debt above, reports from the public beta.
4. Files: continue a single read-only file after a break (see the review of 0.10.0). Later blocks: SMB, WebDAV, folder sync; using the app without a Proxmox server (needs an ADR).
5. Later, optional: automatic single upgrade paths (needs an ADR), clean-up of old images on request, widgets, F-Droid metadata.

## Open decisions for the project owner

- **Application ID:** `dev.gatget.node`. It cannot be changed after the first store release.
- **Trademark wording** in `TRADEMARKS.md`.
