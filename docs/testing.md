# Tests: what is simulated and what is real

| Kind | What is real | What is simulated | Where | When |
|---|---|---|---|---|
| Unit, widget, layout | the app's code | server, SSH, key store, phone | `flutter test` | every push |
| Flows, headless | the app's code, every tap | server (demo mode), phone (360×640 dp, text ×1.3) | `test/e2e/` | every push |
| Flows, emulator | Android 7, 14 and 16 (debug build), key store, keyboard, storage; TLS with a self-signed and a changed certificate | server (demo mode; a small local server for TLS) | `integration_test/`, `tool/emulator/flows.sh` | `android.yml` |
| Remote access, emulator | Android 10 and 16: the VPN service, Android's questions, WireGuard servers of the Linux kernel, two homes and a foreign Wi-Fi with the same addresses, the VPN of another app, SSH through the tunnel; a folder picked in Android's own dialog, and a synchronisation started by Android's own clock | Proxmox (a small server with TLS, terminal and VM screen), mobile data (the emulator's) | `integration_test/vpn_test.dart`, `tool/emulator/vpn/` | `vpn.yml` |
| Release build | the shrunk APK on Android 15, typing with the keyboard of the device, back key, rotation, killed process, app lock with the device PIN, files synchronised between a phone folder and an SSH server, started by Android while the app is gone, signing scripts with a throw-away key | Proxmox (demo mode) | `tool/emulator/smoke.py` | `android.yml` |
| Proxmox VE | Proxmox VE 9 and 8, each in a virtual machine: API, permissions, termproxy, SSH, containers and their files through the node (privileged and unprivileged, a cut connection, a stopped and an exchanged container, a user with sudo), a VM with guest agent, backups, updates, restarts, Docker inside a container | the phone: the app's live code runs without a screen | `tool/pve/` | `proxmox.yml` |
| Docker | Docker 24, 28 and 29 with Compose, each a daemon of its own with a registry, one of them with a sign-in: look, act, update, failure, going back | the way to the system (`docker exec` instead of SSH or a console) | `tool/docker/` | `docker.yml` |
| SFTP | OpenSSH 8.9 and 9.6, Dropbear, a server without SFTP and one with nothing else, locked into a directory: browse, edit, transfer, delete, full and read-only disks, connections cut at every step of a save and an upload and while undoing; copies between two servers, archives, trash, analysis; another user who swaps files and directories meanwhile; an imitated Proxmox node with containers that are exchanged while they start, talk nonsense or stay silent; real access lists, extended attributes, hard links and capabilities | the phone's file pickers | `tool/sftp/` | `sftp.yml` |
| SMB | Samba 4.15, 4.19, 4.22 and 4.23 with nine settings (encrypted, SMB 1 only, guests, read-only, …), ksmbd and impacket: signing in, shares, files, broken and forged answers, connections that end anywhere | a NAS, Windows | `tool/smb/` | `shares.yml` |
| WebDAV | Nextcloud (current and 31), Apache, nginx, rclone and SFTPGo with TLS: setting up, certificates, files, parts of large files, connections that end or fall silent | the browser of the sign-in | `tool/webdav/` | `shares.yml` |
| Between systems | OpenSSH, Samba, Nextcloud and Apache: setting up as the app does it, copies from each to another that break and go on after a restart, synchronisation with changes, conflicts, deletions and a break in the middle | the folder of the phone (a stand-in for Android's side) | `tool/shares/` | `shares.yml` |
| Scripts | apt and dnf in containers, an SSH server | Proxmox | `tool/maintenance/` | by hand |
| Screenshots | the app's look with real fonts; the main views also at 320 dp with large text, on a tablet and with a cluster | everything else | `tool/screenshots/` | by hand |

`android.yml`, `vpn.yml`, `proxmox.yml`, `docker.yml`, `sftp.yml` and `shares.yml` run when their files change, or by hand once
they are on the default branch. No test uses a real homelab or real credentials (ADR 0023).
Latest results: [STATUS.md](context/STATUS.md).

## Run them

```bash
flutter test                                    # everything that needs no device
flutter test integration_test/app_test.dart -d emulator-5554   # wipes the app's data
tool/docker/disposable_docker.sh gn-docker-29 29   # needs Docker, privileged containers
GN_DOCKER=gn-docker-29 flutter test tool/docker/docker_e2e_test.dart
tool/sftp/disposable_ssh.sh gn-ssh-a /tmp/gn-ssh-a   # needs Docker
GN_SSH=gn-ssh-a GN_SSH_DIR=/tmp/gn-ssh-a flutter test tool/sftp/sftp_e2e_test.dart
tool/smb/disposable_samba.sh gn-smb-a /tmp/gn-smb-a   # needs Docker; Ubuntu 22.04, 24.04 or 26.04 as third word
GN_SMB=gn-smb-a GN_SMB_DIR=/tmp/gn-smb-a flutter test tool/smb/smb_e2e_test.dart
tool/webdav/disposable_webdav.sh gn-dav-a /tmp/gn-dav-a   # needs Docker, about 3 GB
GN_DAV=gn-dav-a GN_DAV_DIR=/tmp/gn-dav-a flutter test tool/webdav/webdav_e2e_test.dart
GN_SSH_DIR=/tmp/gn-ssh-a GN_SMB_DIR=/tmp/gn-smb-a GN_DAV_DIR=/tmp/gn-dav-a flutter test tool/shares/shares_e2e_test.dart
tool/pve/disposable_pve.sh /tmp/pve 9           # or 8; needs KVM, about 25 GB and 5 GB RAM
GN_PVE_DIR=/tmp/pve flutter test tool/pve/live_e2e_test.dart
```

`PVE_PROBE=1` adds the measurement of files of a VM through the guest agent
([research/vm-files.md](research/vm-files.md)); it takes a quarter of an hour and tests nothing of the app.

The live tests refuse any server that `disposable_pve.sh` did not make, and any
Docker or SSH server that is not a container named `gn-docker-…` or `gn-ssh-…`.

## Before the first public release

These need a person, a phone or hardware. Use a server that may break.

**Must**

- [ ] Install the APK on a real phone, best a Samsung. Connect to a real server with a self-signed certificate and compare the fingerprint.
- [ ] App lock with fingerprint: lock, unlock, cancel; the preview in the list of recent apps must not show content.
- [ ] Remote access with the own router: scan the QR code, switch Wi-Fi off, open the app; back home it must say "Connected locally". Then once with another VPN app switched on. *(0.8.0 test build, Samsung and FRITZ!Box: the built-in VPN and the WireGuard app both work, terminal included.)*
- [ ] VM console: typing with the phone's keyboard, zoom, a login with a password that has special characters.
- [ ] Terminal with the phone's own keyboard: typing, swipe input, Ctrl keys, pasting; switch between Wi-Fi and mobile data while it is open.
- [ ] Start an update of a test container, switch the phone's network off, reopen the app: the result must be found again.
- [ ] The installation of a release over the one before, and the update check in the app.

**Should**

- [ ] Restart a real node (not the only one you need) from the app and watch it come back.
- [ ] Cluster with two nodes: console and updates of the second node; restart with high availability.
- [ ] Proxmox Backup Server as backup storage.
- [ ] Docker on a system that may break: look for updates with your own registries, update one Compose project and one single container, go back.
- [ ] Files of a real node, VM and container: assign an SSH host with and without root, and one of another machine.
- [ ] Files on a real phone: upload a photo, download a folder to the SD card or a cloud app, lock the screen or switch the network during a large transfer, edit a configuration file.
- [ ] Copy a large folder from one system to another over mobile data, switch the network meanwhile, and compare.
- [ ] Tabs and two panes on a tablet; the trash of a home directory on another disk and on a NAS.
- [ ] A certificate from a public authority, and an IPv6 address.
- [ ] A look at the texts by native speakers (es, fr, id, pt, ru, zh).
