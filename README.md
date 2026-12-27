# GATGET Node for Proxmox VE

[![CI](https://github.com/GATGET-Security/gatget-node/actions/workflows/ci.yml/badge.svg)](https://github.com/GATGET-Security/gatget-node/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

A modern, free and open-source mobile client for **Proxmox VE**. It runs
on Android, with iOS planned.

**No cloud, no account, no telemetry, no ads.** The app talks directly to your
Proxmox server over HTTPS. Credentials stay encrypted on your device. The only
other connection is the optional update check, which is off by default and asks
GitHub for new releases without any account or token.

<p>
  <img src="docs/images/overview.png" width="240" alt="Overview with alerts and load (dark)">
  <img src="docs/images/instances.png" width="240" alt="Containers and virtual machines (light)">
  <img src="docs/images/instance.png" width="240" alt="A container with its resources (dark)">
  <img src="docs/images/maintenance.png" width="240" alt="Updates of all systems (light)">
  <img src="docs/images/terminal.png" width="240" alt="Shell of a node (dark)">
  <img src="docs/images/create.png" width="240" alt="Creating a container (light)">
  <img src="docs/images/docker.png" width="240" alt="Docker containers by Compose project (dark)">
  <img src="docs/images/compose.png" width="240" alt="What an update of a Compose project changes (light)">
  <img src="docs/images/files_home.png" width="240" alt="Start of the files: servers, shares, a cloud, the phone, quick access (light)">
  <img src="docs/images/files.png" width="240" alt="File manager over SFTP (light)">
  <img src="docs/images/files_tabs.png" width="240" alt="Copying a folder from one system to another (light)">
  <img src="docs/images/files_space.png" width="240" alt="What takes the space (light)">
  <img src="docs/images/sync.png" width="240" alt="Folders that stay the same on two systems (light)">
</p>

<sub>Demo mode, simulated data.</sub>

> **Status: beta.** The main flows are
> tested automatically: in demo mode and with VPN servers made for the test on
> Android emulators, and against real but disposable Proxmox VE 9 and 8, Docker, SSH, Samba and
> WebDAV servers. The app has seen few phones and few real homelabs yet,
> and no cluster. Keep backups, and try updates on a system you can restore
> first. See [Known limitations](#known-limitations) and
> [what has been tested](docs/testing.md).

## Features

- **Overview:**
  - alerts for full storage, failed or overdue backups, pending updates, disk/SMART and ZFS problems, offline nodes and connection errors; each leads to where it is solved
  - CPU, RAM, storage and network load with history sparklines
  - running and stopped instances (tap to filter), sortable favorites
  - cards you can hide and put in your order
  - task center with filters (node, instance, period, type, result) and full task logs
- **Systems:**
  - the Proxmox nodes with status, uptime, CPU and RAM, above their instances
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
  - text with several lines is shown before it is pasted
  - several sessions; automatic reconnect after network changes
- **VM consoles** with screen, touch and keyboard inside the app
- **Remote access:** a built-in WireGuard VPN, for this app only. It starts by itself when your server cannot be reached another way, and stops at home. Import a file, scan a QR code or type it in; works with the VPN of a FRITZ!Box
- **Updates and maintenance** for Proxmox nodes, running containers, VMs and other SSH hosts:
  - a main view together with the backups, with the number of systems that need you in the navigation bar
  - one overview: updates, security updates, needed restarts, outdated systems, time of the last check
  - package list with installed and new version, changelog, download size and security marking where the system provides it
  - install with live progress; the update keeps running on the server when your phone loses the connection, and the app finds it again
  - no extra setup when you are signed in as `root@pam`; otherwise the app asks when you install: root password for this session, or a matching SSH host
  - restart from where the need is shown: confirmed, with the affected instances by name, and followed until the system is back; a container that does not shut down is only switched off if you decide so
  - node certificates, newer container templates and the update history in one place
  - several systems one after the other, each with its own confirmation
  - release upgrades (Debian, Ubuntu): checks, backup first, then a guided console. Proxmox VE: readiness check with the official checklist
  - nothing is restarted, repaired or upgraded to a new release automatically
- **Docker and Compose** on nodes, containers, VMs and SSH hosts, without opening the Docker API:
  - containers by Compose project, images, volumes and networks; state, health, load, ports, logs
  - start, stop and restart, one container or a whole project
  - newer images are found by your server and show up in the maintenance center
  - updates with a look at what changes, a check afterwards and the former version kept for going back; nothing is ever deleted
- **Files** of servers (SFTP), network drives (SMB), clouds (Nextcloud, WebDAV) and this phone, a main view together with sync and storage:
  - all nodes, VMs, containers and other SSH servers on one page, with quick access to important folders, files opened last and running transfers
  - several folders and servers in tabs, on tablets two next to each other
  - copy files and folders from any system to any other through the phone, compared at the end, continued after a break or a restart of the app; the original stays
  - SMB 2.1 to 3.1.1, always signed or encrypted, never SMB 1; Nextcloud with a sign-in in the browser and an app password of its own
  - SMB servers and Nextclouds on your running Proxmox systems are suggested when you add a connection, without scanning the network
  - storage analysis, trash, ZIP and TAR archives, pictures
  - containers without SSH of their own, through the SSH access to their Proxmox host: reading and writing, no open port, nothing installed. Off until you switch it on
  - straight from a node, VM or container to its files; the app checks that the SSH host really is that system
  - the history holds only places, stays on the phone, and can be cleared or switched off
  - browse, search, sort, favorites; upload, download, rename, move, copy, several at once, with progress and resuming
  - edit text and configuration files with syntax colours, search and replace and a look at the changes: owner, permissions, access lists (ACLs) and attributes stay, the former version is kept, changes by others are noticed
  - owner and permissions; nothing is deleted or overwritten without asking
- **Sync:** keep two folders the same, in one direction or both, on any of these systems
  - a look at the changes first; conflicts are asked or follow your rule; nothing is deleted unless you switch it on
  - by hand or by a schedule, on Wi-Fi only or while charging, with filters and a history
- **Works without Proxmox:** use it for SSH, SMB, WebDAV and the files of your phone alone, and add a server whenever you like.
- **Node page:** CPU, RAM, swap, load, uptime and versions, network interfaces, bridges and VLANs (read-only), disks with SMART and ZFS, package sources, recent tasks, and confirmed reboot/shutdown.
- **Storage**, next to the files: storages with free space, ZFS pool health, physical disks with temperature, wear and all SMART values.
- **Backup management**, next to the updates: jobs with schedule, next and last run, create/edit/enable/run now, retention rules; per-instance status (failed, overdue, not covered, unknown); archives by instance, storage and date with PBS verification state; protect and delete; cleanup only after a preview and a typed confirmation; warnings for full backup targets.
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

You need Android 7.0 or newer. For everything about Proxmox: Proxmox VE 8 or 9.

1. Download `gatget-node-<version>.apk` from the
   [releases page](https://github.com/GATGET-Security/gatget-node/releases).
   All versions so far are betas, marked as *Pre-release* from 0.9.0 on.
   Take the newest, also if GitHub shows "Latest" at an older one.
2. Optional, on a computer: put the file `gatget-node-<version>.apk.sha256`
   next to it and run `sha256sum -c gatget-node-<version>.apk.sha256`.
3. Open the APK on your phone. Android asks once whether your browser or file
   manager may install apps; allow it, and take the permission back afterwards
   if you like.
4. Start with **Try the demo** to look around without a server.

**Updating:** install the newer APK over the old one; servers and settings
stay. Or switch on Settings → App updates: the app then asks GitHub for new
releases and offers an APK only if its checksum, app ID, version and signing
certificate are right. As long as you use a beta, that includes betas.

**From 0.8.0 to 0.9.0** you have to install the APK by hand once: the update
check of 0.8.0 does not see pre-releases.

**"App not installed"?** The installed app was signed with another key, for
example a test build. Uninstall it once, then install the release. You have to
add your servers again: credentials never leave the phone, not even as a
backup.

## Connect your server

1. In the Proxmox web UI, open **Datacenter → Permissions → API Tokens → Add**.
   - Create a token, e.g. `root@pam!gatget`.
   - With privilege separation, grant it a role: `PVEAuditor` for read-only access, `PVEVMUser` for power actions and consoles, `PVEVMAdmin` plus `PVEDatastoreUser` for creating and changing instances. The app checks privileges and explains what is missing.
2. In the app, tap **Add server** and enter the address (e.g. `192.168.1.10`), the token ID and the secret.
3. Review the certificate fingerprint. Proxmox uses a self-signed certificate by default. Compare it under **Node → System → Certificates**, then trust it.

### Access from anywhere

If your router has a WireGuard server, the app can open the way home itself:
**Settings → Remote access & VPN → +**.

**FRITZ!Box** (FRITZ!OS 7.50 or newer, with a MyFRITZ! account or another
address that stays the same):

1. On a computer at home, open `fritz.box` → **Internet → Permit Access → VPN (WireGuard)** → **Add Connection**.
2. Choose the connection for a single device, give it a name and finish. The FRITZ!Box may ask you to confirm on the device.
3. It shows a QR code once. In the app, tap **+ → Scan QR code**, check that your server is ticked and tap **Save and test**.
4. Android asks whether GATGET Node may set up a VPN connection. Confirm.

Create a connection of its own for each phone: a configuration works on one
device at a time.

- **Only GATGET Node** uses this VPN; other apps notice nothing.
- **Android allows one VPN at a time.** If another one is active, the app uses it when your server answers through it. Otherwise it tells you, and leaves the other VPN alone.
- Your FRITZ!Box needs a public IPv4 address or IPv6 at both ends. Behind some mobile and fibre providers (DS-Lite, CGNAT) no VPN from outside works over IPv4.

### Installing updates

Proxmox has no API for installing packages. The app needs a root shell of the
node, in one of these ways:

- **Signed in as `root@pam` with a password:** nothing to set up. The app uses the console of Proxmox.
- **With an API token or another user:** you see the pending updates of your nodes. When you install, the app asks for the root password (and the second factor) for this session and does not store it.
- **Over SSH:** save an SSH host for the node (root, or a user whose `sudo` works without a password). The app suggests a matching one.

One of these covers the node and all its containers. **VMs** need an SSH host
of their own or the QEMU guest agent (`VM.GuestAgent.Unrestricted` on Proxmox
VE 9, `VM.Monitor` on 8).

Before anything runs, the app checks that it really is on the node, container
or VM you chose. All functions and permissions:
[docs/research/update-management.md](docs/research/update-management.md).

## Known limitations

- **A node restart switches off guests that are too slow** to shut down (Proxmox does this, usually after three minutes). The app says so before you confirm.
- **Replacing an instance with a backup** works for the instance the backup was made of. Proxmox VE 9 refuses it for another one, also if that one was newly created under the same number; restore it as a new instance instead.
- **Release upgrades** (Debian, Ubuntu, Proxmox VE) are prepared and guided. You run them yourself in the console.
- **dnf** updates are listed and installed in the console. **zypper, pacman and Windows** are recognised, not managed.
- **VM consoles:** no sound, no shared clipboard; keyboard layouts US, German and French. SSH has no port forwarding.
- **Network configuration** of a node is read-only on purpose.
- **CPU temperature** is not shown: the Proxmox API does not provide it.
- **A new shell after a reconnect:** use tmux or screen on the server for long work.
- **Proxmox VE 8** shows the pending updates of a node only to users with `Sys.Modify`. Without it the app asks for access to the node instead.
- **Docker:** projects whose Compose files are kept inside a tool such as Portainer are updated there. Podman, rootless Docker and Swarm are recognised, not managed. Going back to the former version does not bring data back.
- **SMB** without Kerberos and DFS; **WebDAV** only over HTTPS. Neither shows permissions. Tested with Samba and Nextcloud, not yet with Windows and real NAS systems.
- **Scheduled sync** runs when Android allows it. Containers via Proxmox and systems behind the VPN of the app are only synchronised while the app is open. It is no backup.
- **Container files via Proxmox** need root (or `sudo` without a password) over SSH on the host, a running container and `sftp-server` in it. There you are always root of the container.
- **Files:** transfers need the app open; copies on a server go through the phone; the app has the rights of the SSH user (no `sudo`). Files over 8 MiB are not overwritten, and to another file system the app only copies. Copies do not have the access lists of the original and are private unless you choose otherwise.
- **Not tested yet:** the file manager with real NAS systems and on tablets (0.10.0 was tried on one phone); Docker in a VM through the guest agent; clusters with several nodes, high availability, Proxmox Backup Server, IPv6 addresses and most phone models. Remote access was used with one FRITZ!Box and one Samsung phone, with the built-in VPN and with the WireGuard app; other routers, phones and VPN apps are open.
- **Translations** other than English and German were machine-assisted.
- **iOS** is planned; there is no build yet.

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
- [Tests: what is simulated and what is real](docs/testing.md)
- [Release and signing](docs/release.md)

## Contributing and security

Contributions are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md).
Report vulnerabilities privately as described in [SECURITY.md](SECURITY.md).

## License and trademarks

The code is licensed under the [Apache License 2.0](LICENSE).

The name **GATGET** and the GATGET Node logo are trademarks of their owner and
are not covered by the code license. See [TRADEMARKS.md](TRADEMARKS.md).

Proxmox® is a registered trademark of Proxmox Server Solutions GmbH, WireGuard®
of Jason A. Donenfeld. FRITZ!Box is a trademark of its manufacturer. This is an
independent project and is not affiliated with any of them.
