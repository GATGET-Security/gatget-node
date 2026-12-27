# Changelog

All notable user-visible changes. Format based on
[Keep a Changelog](https://keepachangelog.com/); versions follow
[SemVer](https://semver.org/).

## [0.13.1] – not released yet

Setting up connections gets easier. Everything you have set up stays.

### Added

- **SMB servers on your Proxmox systems are suggested.** When you add a network share, the app checks your running systems and lists those that really answer as an SMB server. A tap fills in address and name; after you sign in you see the shares.
- **Nextcloud and WebDAV are suggested too**, also behind a reverse proxy if its certificate names the domain. What the app could not confirm, because the phone does not trust the certificate, is marked.
- The search asks only addresses that Proxmox reports, never the whole network. It signs in nowhere, accepts no certificate, and runs only while you add such a connection and reach Proxmox at a private address. You can always type the address instead, also without Proxmox.

### Changed

- **"Add connection" is right below the tabs** in *Data*, always at the same place.
- Clearer names: "Proxmox system (SSH)" and "SSH server (manual)".

### Fixed

- **Screen readers** announced the whole card "Sign-in" of an SSH host as the password field, and a double tap hit the switch below it. Fields now are announced where they are, in all forms.

## [0.13.0] – 2026-12-26

The files of your NAS, your cloud and your phone next to those of your servers,
folders that stay the same on both sides, and an app that is useful without a Proxmox
server too. This is a beta: synchronise folders you have a backup of first. Servers,
SSH hosts, VPN profiles, places, tabs and settings stay.

### Added

- **SMB:** network drives of Samba, Windows and NAS systems. The app finds the shares by itself or you name them. SMB 2.1 to 3.1.1, always signed or encrypted; the old SMB 1 is not in the app at all. A connection check says which step fails.
- **WebDAV and Nextcloud:** sign in to your Nextcloud in the browser; the app gets a password of its own and gives it back when you delete the connection. An app password typed in works too, and so do other WebDAV servers. HTTPS only; you confirm a self-signed certificate once.
- **Folders of this phone** in the file manager: internal storage, memory card, USB drive. You pick them in Android's own dialog; the app still has no storage permission.
- **The same file manager for all of them:** tabs, two panes, favourites, search, editor, archives, and copies from any system to any other. What a system cannot do, such as permissions on SMB, is not offered there.
- **Sync** as the third part of *Data*: keep two folders the same, on any of these systems, in one direction or both.
  - You see what will happen before it does.
  - Changed on both sides? The app asks, or follows the rule you chose. The version that loses is kept in the folder `.gatget-removed`.
  - Nothing is deleted unless you switch that on. If a folder is suddenly empty or much would be deleted, the run stops and asks you.
  - By hand or every 15 minutes to 7 days, on Wi-Fi only and while charging if you like. With filters and a history.
- **Without a Proxmox server:** the app starts with SSH, SMB, WebDAV or a folder of the phone just as well. The overview then shows your connections, synchronisation and VPN. You can add a server at any time.

### Changed

- **Transfers survive the end of the app.** Interrupted ones are listed when you open it again and go on with a tap where they stopped, if the file is still the same. They show speed and remaining time. Uploads and copies are read back and compared before they count as arrived.
- **Large files to a Nextcloud** are sent in parts, and go on after a break. Other WebDAV servers cannot do that; there an interrupted upload starts again.
- **Docker:** rootless Docker and Podman are recognised and named. The app does not manage them and says so. Same for Swarm.
- The welcome page offers three ways: connect Proxmox, start without, or try the demo.
- **Tested before each release:** no version is published any more without passing the tests against real Samba, Nextcloud and other WebDAV servers.

### Fixed

- **The APK contained small libraries for x86_64** although the app is made for ARM. On such a device, for example some Chromebooks, it would probably not have started. They are gone, and every build checks that.
- **Read-only files** (mode 0400) copied without root go on after a break too, instead of starting again.
- **Docker:** after a power failure in the middle of an update of a Compose project, the app called the project "stopped". Now it recognises the half-finished replacement and says what to do.

### Known limitations

- SMB: no Kerberos (domains without NTLM) and no DFS. Permissions and owners are not shown. On Samba before 4.22, links to folders are left alone.
- WebDAV cannot tell the app when somebody else changes a file at the same moment, except on Nextcloud and Apache.
- Android decides when a scheduled sync really starts; the battery savers of some makers prevent it. Containers through Proxmox and systems behind the VPN of the app are only synchronised while the app is open.
- Screen readers: when you add an SSH server, the whole card "Sign-in" is read out as the password field.
- Sync is no backup.

## [0.12.1] – 2026-12-26

Less empty space, and more within reach of one thumb. Servers, SSH hosts, VPN
profiles, places, tabs and settings stay.

### Added

- **Second tap on *Maintenance* or *Data*:** when the view is open already, tapping it again in the navigation bar changes to its other half. If a page lies on top, the first tap closes that, as before. Where you were, open folders and sessions stay.
- **Move cards on the overview itself:** press and hold a card, then drag it. The server and the alerts stay where they are. "Customise overview" works as before.

### Changed

- **Systems** and **Maintenance:** much less empty space around the headings, the choice of the server and the filters.
- **Terminal:** the explanation moved behind a small question mark next to the settings. Nodes, containers, VMs and SSH hosts look like the lists of the maintenance; VMs show their number too.
- **Settings:** "Servers" is now "General" and has the app updates. The certificates are under "Security". "About" is folded up and shows the version; a tap opens the rest.

### Fixed

- **Backups** on narrow phones: a long state of a job or storage no longer runs out of its card.
- **Updates of VMs through the guest agent:** a very busy VM was reported as "guest agent not running" although it was. When the app only looks something up, it now asks once more after two seconds. Nothing that changes a system is ever repeated.

## [0.12.0] – 2026-12-26

A clearer structure: the overview shows how your homelab is doing, and everything
else has exactly one place. Servers, SSH hosts, VPN profiles, places, tabs and
settings stay.

### Added

- **Customise the overview:** hide cards, put them in your order, go back to the default. Alerts and the state of the connection always stay at the top.
- **Alert for pending updates** on the overview: how many systems need maintenance, and why. A tap opens the updates.
- **Systems:** the Proxmox nodes stand above the instances, framed in colour, with status, uptime, CPU, RAM and pending updates. A tap opens the node. With several servers in the app you see which one this is, and can switch right there.
- **All SMART values of a drive:** tap it in *Data → Storage*. Capacity, temperature, wear and serial number are there too.
- **SSH connection check:** if nobody answers and Proxmox knows another address for the system, the app offers it. You look it over and save it yourself; the host key is confirmed again, and a saved password is not sent there.

### Changed

- **The five main views** are now *Overview, Systems, Maintenance, Terminal, Data*.
- **Maintenance** has two halves: *Updates* (everything that was there) and *Backups* (jobs, instances, archives, restoring). "Back up now" is the + at the bottom right.
- **Data** has two halves: *Files* and *Storage* (storages with free space, ZFS pools, drives).
- You change between the halves with a tap or a swipe. The app remembers which one was open, and where you were in it.
- **Overview:** the entries for system, maintenance, storage and backups are gone; each has its own place now. A failed backup leads to the backups, its log is one tap away. An unreachable node leads to the node.
- The storage view no longer repeats the list of backups.
- **Setting up SSH for a VM or container:** addresses that only exist inside the system, such as those of Docker, are no longer offered.

### Fixed

- Now and then an action failed with "Connection closed" although the server was fine: the app used a connection the server was just closing.

## [0.11.0] – 2026-12-25

Files of all containers through the SSH access to their Proxmox host, reading
and writing, without setting up SSH in each of them. This is a beta: with it you
work as root in the container, so try changes where you have a backup. Servers,
SSH hosts, VPN profiles, places, tabs and settings stay.

### Added

- **Container files via Proxmox:** browse, search, edit, upload, download, create, rename, copy, move, delete, restore, permissions, owner, archives, storage analysis, quick access, history, tabs, two windows and copies between systems. Off until you switch it on for a server, after reading what it means. No port is opened and nothing is installed or changed in the container. It has to be running and needs the program `sftp-server`; the app says so if something is missing.
- The app recognises when a container number now belongs to another container, and does not open it unnoticed.
- **Change the owner** of files and folders, by name or number.
- **Check SSH connection:** shows step by step how far a connection gets and why it ends: address, port, SSH answer, sign-in, file access. On request it looks inside the system whether SSH is installed, running and how it is set, and offers the way via Proxmox for containers.
- **Delete an SSH connection** from the menu in Files and in the terminal. The question lists what else ends. Nothing on the server is deleted.
- **An eye in every password field.** Hidden at first, and hidden again when you leave the page or the app.
- **Terminal, full screen:** a compact bar with two rows: keyboard, Esc, Tab, Ctrl, Shift, Alt, Home, End, arrows, page keys, commands, copy, paste, leave.
- **Terminal:** Ctrl, Shift and Alt can be combined and show when they are active. Ctrl+Shift+A selects everything, Ctrl+Shift+C copies, Ctrl+Shift+V pastes, also on a keyboard you connect.

### Changed

- **Terminal keys:** Shift is where Alt was, Alt is a swipe further. A small arrow shows that there are more keys.
- Changing between normal and full screen keeps the place in the output.
- **Files the system depends on** (sign-in, start, network, programs) are only changed, replaced or added after a question that names system and path. To delete them, or more than 100 entries, you type the name or number.
- Mounted and network storage is named before something there is overwritten or deleted.
- **Overview:** "Recent activity" is folded up and opens with a tap on its heading. Alerts always stay visible.

### Fixed

- Opening through a node, and updates over SSH, start faster and no longer give up on a node that is very busy.
- Packing a folder with an empty file in it no longer ends in an error now and then (since 0.10.0).

### Security

- Changing the permissions of a folder, socket or pipe went by its name (since 0.9.0). A local user of that server who owns the folder around it could have led the change to another file, if you were signed in as root. The app now changes exactly what it looked at, and refuses where somebody else could exchange it.

## [0.10.1] – 2026-12-25

The file manager, tidied up after a first try on a real phone: less scrolling,
fewer taps, every control in one place. Open tabs, places, history, pinned
systems, SSH hosts and settings work as before. This is a beta.

### Changed

- **Files, first page:** all systems with an SSH connection are in one list without groups to open first, then your other SSH servers. Systems without a connection are one line below that unfolds. The section "Continue" is gone: a system says how many tabs it has open, and tapping it leads back to the one you used last.
- **Names:** an SSH host without a name of its own is called after its system once the app has checked that it belongs to it, no longer "root@…". User and address are the second line. Two hosts of the same name can be told apart.
- **Quick access** as tiles in two columns, with rarely used folders behind "More places". One column with very large letters, more on tablets.
- **Recently opened** is folded up and shows how many files it holds.
- **Tabs:** the menu always stays at the top right, with "New tab" first. The additional "+" next to the tabs is gone. Each tab names folder and system. With two windows there is one menu for both.
- **Folders:** two lines per entry instead of three. Permissions and owner can be switched on under "View". The star is next to the path.
- On tablets the systems are next to each other in two columns.

## [0.10.0] – 2026-12-24

A file manager for all your systems. This is a beta: try file changes on a
system you can restore first. The update check of 0.9.0 and 0.9.1 finds this
version; servers, SSH hosts, VPN profiles, favorites and settings stay.

### Added

- **All systems on one page:** nodes, VMs and containers of each server, foldable and searchable, with SSH hosts of your own below. You see which ones have an SSH connection and which are connected. Pin what you need often. The app connects to nothing by itself.
- **Setting up SSH** starts with the question what you want to connect to: Proxmox host, VM, container or another server. Name and address are filled in; with several addresses you choose. Saved hosts are offered again, and still checked. The same in the terminal.
- **Clear reasons when SSH fails:** no SSH service, wrong port, unknown name, no way to the address, no answer, each with what to do.
- **Tabs:** several folders and servers open at once. Each keeps its place and selection. On tablets and in landscape two of them next to each other.
- **Copy from one system to another,** files and whole folders. Everything runs encrypted through your phone without being stored on it, is read back and compared, and continues after a lost connection. The original always stays. Source and target are named at every step.
- **Quick access** with understandable names and the path below, only for folders that exist on the system. Add, rename, sort and remove your own.
- **Storage analysis:** what takes the space, by folder and by file, without other disks, shares and system folders. Also straight from the alert about a full storage. Nothing is deleted by itself.
- **Archives:** pack and unpack ZIP, TAR and TAR.GZ. You see the content first; it always goes into a new folder. Dangerous paths and links are left out, and archives that swell to an enormous size are refused.
- **Trash:** delete into the trash of the server, restore, empty it yourself. Where no safe trash is possible, the app says so.
- **Editor:** colours for common formats, line numbers, search and replace, undo and redo, a look at your changes before saving, comparison with a former version, and a note when the file changed meanwhile. Large files open in parts.
- **Pictures** (PNG, JPEG, GIF, WebP, BMP) open in the app.
- **Shortcuts:** a terminal in the current folder and back, from Docker Compose projects to their files, and from failed updates to the system logs.
- **Transfers:** remaining time, source and target, and "again" after an error.

### Changed

- Deleting now asks first whether to move to the trash or delete permanently.
- A copied folder appears only when it is complete.

### Fixed

- A server that answers with something else than SSH was reported as a wrong password.

### Known limitations

- Copies between systems, packing and unpacking run through the phone and cost data. Owners and access lists (ACLs) are not carried over to another system. Moving between systems is not offered.
- **Not shown:** PDF files (download them). Other archive formats, encrypted ZIP files.
- Transfers need the app to stay open. Tabs are not kept after closing it.
- You still need a Proxmox server to use the app.
- **Not tested yet:** the new pages on a real phone or tablet, and copies between real servers over mobile data. The limitations of 0.9.1 still apply.

## [0.9.1] – 2026-12-24

The file manager gets a tab of its own. This is a beta: try file changes on a
system you can restore first. The update check of 0.9.0 finds this version; with
0.8.0, download the APK here once and install it over the old one.

### Added

- **Files as a main view:** SSH connections, quick access to important folders, favorite folders of all hosts, files opened last and running transfers on one page. It also works when the Proxmox server does not answer. Open transfers show as a number on the tab.
- **Files of a node, VM or container** from its page, also without an assigned SSH host: choose a saved one or set one up there. The app checks that it leads to this system, refuses another machine and tells you when it cannot be checked. A new guest that gets the number of a deleted one does not inherit its connection. No root rights are needed, and nothing changes on the server.
- **Recently opened files:** only place and time, only on this phone. Clear the list or switch it off at any time.
- From the files of a host to its terminal, and the other way round.
- **Demo mode:** a second SSH host with the files of the container "Fileserver".

### Changed

- **Navigation:** Overview, Instances, Maintenance, Terminal, Files. **Storage and backups** moved into the overview, with the space used and the last backup. Everything on these pages is still there. Alerts about disks and storages open the page of their node.
- The list of a folder is read again when you come back to it after a while.

### Known limitations

- **Files of a node, VM or container:** the SSH user needs a shell for the check, on a node root rights. Without them the app asks you whether the host is the right one. It cannot tell clones apart then that share the SSH host key and get the same address.
- **Not tested yet:** the new tab on a real phone, and the assignment of SSH hosts with real servers. The limitations of 0.9.0 still apply.

## [0.9.0] – 2026-12-23

Docker, Docker Compose and a file manager. This is a beta: try updates and file
changes on a system you can restore first.

**Coming from 0.8.0:** its update check does not show this version, because it
leaves out pre-releases. Download the APK here once and install it over the old
one; servers and settings stay. From 0.9.0 on the check finds betas.

### Added

- **Docker and Docker Compose** on nodes, containers, VMs and SSH hosts, over the access the app already uses. Nothing is installed or opened on the server.
- **Containers, images, volumes and networks** of a system, sorted into Compose projects and single containers, with state, health, CPU, memory, ports, data and logs. Start, stop and restart, for a container or a whole project.
- **Image updates in the maintenance center:** the check also looks for newer images, asked by your server, not by the app. They count in the overview, have a filter of their own and an area "Docker" with all systems.
- **Updating with a way back:** the app shows exactly what changes, asks, and then checks that the new containers run properly. The update goes on when the phone loses the connection. The former version is kept, and "Previous version" returns to it. A container that does not start is undone at once.
- **Nothing is deleted:** no images, volumes, networks or data.
- **Files:** a file manager over SFTP for your saved SSH hosts, with the same host key check, credentials and VPN. You find it at each SSH host in the terminal, in the menu of an open SSH session and on nodes and guests with an assigned SSH host.
  - Browse, sort, search (also below a folder), favorites, hidden files, owner and permissions, free space.
  - Upload, download, rename, move, copy, delete, new folders and files, several at once. Transfers show progress and continue after a lost connection.
  - Edit text and configuration files. It stays the same file: owner, permissions, access lists (ACLs) and other attributes are kept. The former version is kept too, only its owner can read it, and you can load it again. If the connection breaks while saving, the app finishes it later. If someone else changed the file meanwhile, the app asks.
  - Nothing is overwritten or deleted without asking; system folders and mounted disks are refused. No storage permission is needed.
- **Demo mode** with Docker and Compose systems, including an update that fails, and with files to try everything on.

### Changed

- **Update check:** a beta is now told about newer betas and final versions, a final version only about final ones. The switch is still off by default.
- Betas are marked as pre-releases on GitHub.

### Fixed

- **Proxmox VE 8:** without the permission `Sys.Modify`, looking for updates of a node ended with an unexplained error. The app now offers the setup of the access.
- **Updates on Alpine** were always refused with "another update is running" when the system had only BusyBox, not `util-linux`.

### Known limitations

- **Files:** files over 8 MiB are not overwritten, and to another file system the app only copies. SFTP does not show access lists, so copies are private unless you choose the permissions of the original. A program that reads a file in the moment it is saved may see a part of it. Transfers need the app open, copies on a server go through the phone, and the app has the rights of the SSH user (no `sudo`).
- **Files, a rare case:** SFTP can only name what it deletes or renames. If another user of the server may write to the same directory, they have a few milliseconds to exchange it. The same is true of other SFTP programs.
- **Docker:** going back does not bring data back. Projects whose Compose files a tool such as Portainer keeps to itself are updated there. Podman and rootless Docker are not managed. Old images stay until you remove them.
- **Not tested yet:** the file manager on a real phone (file pickers, SD card, cloud folders, lock screen during large transfers) and with real NAS systems; Docker in a VM through the guest agent; clusters, high availability and Proxmox Backup Server.
- Tested automatically with disposable Proxmox VE 8 and 9, Docker 24, 28 and 29, and SSH servers, and on Android emulators from 7 to 16. Everything: docs/testing.md and docs/context/STATUS.md.

## [0.8.0] – 2026-12-23

The first public version (beta). Reach the server from anywhere, without
opening a VPN app first. Tested with a real FRITZ!Box and a Samsung phone, and
on emulators (docs/testing.md).

### Added

- **Remote access & VPN** (Settings): an optional WireGuard tunnel that only GATGET Node uses. Other apps keep their connection, nothing is installed on the server, and there is no service in between.
- **Set up once:** scan the QR code of the router (e.g. a FRITZ!Box), import a `.conf` file or a ZIP archive, or enter it by hand. Several profiles, each for its own servers. Also possible while adding a server away from home.
- **Automatic:** at home the direct connection is used, away from home the tunnel starts by itself. The app recognises home by the identity of the server, not by a Wi-Fi name or an address. Open terminals and running work hold back a change.
- **Another VPN always comes first.** If the server is reachable through it, it is used. If not, the app explains why and opens Android's VPN settings. It is never disconnected without a question.
- **Status on the dashboard:** connected locally, through the VPN, through another VPN, connecting, limited by another VPN, or not reachable.
- **Connection test** that tells router, network and server problems apart, and a step-by-step guide for the FRITZ!Box.
- **VM consoles inside the app:** screen, keyboard, mouse, special keys, zoom, and typing the clipboard after a look at it. They use the verified connection and work through the VPN. The browser stays as an option; while the VPN is in use, the app says before that a browser cannot use it.

### Changed

- When the network changes, open connections are made anew at once instead of running into a timeout.
- A certificate that belongs to another device in a foreign network is no longer offered for confirmation.
- The diagnostics export hides names of VPN profiles and addresses of VPN servers.
- The license page also lists the licenses of the Android libraries.

### Security

- Private and preshared keys are stored encrypted by the Android Keystore only. The screens for them block screenshots, and Android's backup leaves them out.
- Two independent reviews of the VPN and one of the VM console before the release; all confirmed findings are fixed, with tests where possible.

### Installing over a test build

Test builds up to now were signed with another key. Uninstall the test build
once, then install this version and add your servers again. Later versions
install over it.

## [0.7.0] – 2026-12-22

Prepared as the first public beta: hardening and tests, no new features. For
the first time the main flows ran on Android emulators, and the functions that
need a server against a real, disposable Proxmox VE 9 (docs/testing.md).

### Changed

- **Pasting into the terminal:** text with several lines or control characters is shown first, also with Ctrl+V and from the keyboard. Before, only the paste button asked.
- **Confirmations name the server** next to the guest.
- **A lost answer** to a power action, a backup or another change is shown as unknown, with a way to check. Before, it could look like a failure.
- **Container templates** for another processor architecture are no longer offered.
- Certificate dialogs distinguish between a first visit, an unconfirmed and a changed certificate.

### Fixed

- Dialogs with a text field (SSH password, second factor, saved command) did not fit above the keyboard when the phone was held sideways.
- The SSH password dialog could cause an internal error while it was closing.
- When a server went away while several things were being loaded (overview, storage, backups, configuration), the diagnostics also listed internal errors.
- In a very narrow window, e.g. next to another app, the figures on the overview no longer run out of their card.
- Before a node restart, the app now names the instances for which it could not find out whether they start again. Before, a slow answer made them disappear from that hint.
- After "Install now" the progress page did not open on its own. The update ran, but only a line on the page of the system showed it.
- The result page of an update still listed services with old files after the system had been restarted.
- On small phones the buttons of the first screen were out of sight.
- An internal error when the very first server had been added.
- After creating, cloning or restoring, the progress sheet closed instead of the page behind it, if the task ended while the sheet was open.
- The message with the result of a task never went away and covered buttons.
- A connection that broke while it was being secured was reported as a certificate problem.
- The app could report an internal error when the connection ended while the terminal or a detail page was open.
- The progress view did not fit on small displays with large text.

### Security

Two more independent reviews. Everything they confirmed is fixed:

- **An action can no longer reach another server** when the active server changes while its dialog is open. It is refused, and open dialogs close.
- **The root sign-in** belongs to the server it was entered for, also when another one becomes active meanwhile.
- **The app lock** no longer trusts the clock of the phone: setting it back does not extend the time without a lock.
- **Editing a server** with a confirmed certificate asks again when the server shows a different one, also if a public authority signed it.
- Removing a stored SSH host key now stays removed when the host is saved afterwards.
- Password fields no longer feed the learning of the keyboard.
- Names from the server can no longer change the path of a request.
- Release builds are signed in a job of their own, with pinned build steps and without shared caches.

## [0.6.0] – 2026-12-22

Maintenance becomes a main view. Test version: package updates have been
used on a real Proxmox server; restarts and upgrades so far only in demo mode,
with simulated servers and in isolated containers (see
docs/context/STATUS.md).

### Added

- **Maintenance tab** with everything in one place: what is due, all systems with their updates and restarts, system upgrades, node certificates, container templates and the update history.
- **Number on the maintenance symbol:** how many systems need you. It comes from results the app already has and causes no requests.
- **System upgrades** at a glance: which systems can move to a newer version or run without support, and the readiness check for each Proxmox node.
- **Node certificates** of all nodes with their validity on one page.
- **A container that does not shut down** when restarting: you decide whether to keep waiting, cancel the restart or switch it off. A waiting restart is found again after closing the app.

### Changed

- **Navigation:** Overview, Instances, Maintenance, Terminal, Storage. The settings are behind the gear at the top right of these views; nothing in them was removed. Opening them leaves your place in every tab as it was.
- **Terminal overview:** the plus is now at the bottom right, as for instances. In an open session it stays at the top, and there is no gear.
- Tapping the active tab again also closes a guided run or a progress page. Updates keep running on the server.
- Tab labels stay on one line on narrow phones and with large text, in all languages.
- Templates are compared as soon as you open their page.
- Before a node restart or shutdown the app says that Proxmox switches off instances that take too long, and when software is being installed in a container.

### Fixed

- Checking a system with a package manager the app does not manage (such as openSUSE or Arch) failed instead of saying so.
- A single container that did not answer could interrupt the check of others on the same node and leave a process behind there.

### Security

- **Containers are never switched off without your consent.** Before, Proxmox did so 10 minutes after a restart request.
- Environment variables of the node's root user are no longer visible to containers during checks and updates.
- A lost line in an answer of the root session is now an error. Before, the result could be incomplete without notice.
- Processes in containers can no longer cause a false restart hint for the node or block its updates.
- The app types nothing when the root session shows a question, such as the passphrase of a key.
- The short-lived ticket of a console can no longer appear in an error message.

## [0.5.0] – 2026-12-22

Restarts from the app, and updates without an SSH setup. Test version:
tested in demo mode, with simulated servers and in isolated containers, not
yet on a real Proxmox server (see docs/context/STATUS.md).

### Added

- **Restart buttons** wherever a restart is needed or recommended: update pages of nodes, containers, VMs and SSH hosts, the maintenance overview, after an installation, and on the detail pages.
- **One restart dialog for everything.** It shows which running instances are affected, by name, and which of them will not start again by themselves; running backups, migrations and other tasks; high availability and cluster majority; missing permissions. A node restart also asks for its name. Restarts are never forced and never automatic.
- **The app follows the restart** and reports success only when the system has really started again. Losing the connection is shown as the normal step it is. Afterwards the restart hint is renewed.
- **Updates without SSH:** signed in as `root@pam` with a password, you can check and install updates of nodes and containers right away. With an API token or another user, the app asks for the root password once when you install; it is used for this session only and not stored.
- **SSH setup in one step:** the app suggests saved SSH hosts that seem to belong to the node. New connections are prefilled, tested and assigned, and you return to where you were. One setup covers all containers of a node. The same account is not saved twice.

### Changed

- **Simpler update page:** status, updates, security updates, restart need and last check at a glance, with the actions below. Connection details moved to "Technical details". The large SSH card is gone; the app asks when something is missing.
- **Restart need is more precise:** needed, recommended, not needed or not known. Before, "could not be checked" looked like "not needed", and a kernel merely listed by Proxmox looked like a needed restart. Results from 0.4 without a clear answer now show as not known.
- After a restart outside the app, an older restart hint is no longer shown as current.
- Unknown security updates are shown as not known instead of left out.
- Shutting down a node names the running instances.
- While a node restarts, its page shows the progress instead of only "offline".
- Rebooting a container gives it 10 minutes to shut down before Proxmox switches it off, instead of the short default. The dialog says so.

### Security

- The root session is used as a verified channel: the node proves its identity first, the plan you confirmed is compared again, and nothing is typed into a login prompt. Containers get no access to the terminal of the node.
- The root password you enter for updates goes only to your pinned server and is not stored.
- Restarts and the root session went through an independent review before this version; all findings are fixed (ADR 0019, 0020).

## [0.4.0] – 2026-12-21

Update and maintenance management, and six more languages. Test version:
tested in demo mode and against real package managers in isolated
containers, not yet on a real Proxmox server (see docs/context/STATUS.md).

### Added

- **Maintenance overview** (Dashboard → Maintenance): nodes, running containers, VMs and SSH hosts with available updates, security updates, needed restarts, outdated systems and the time of the last check. Filters by type and state. Opening it sends no requests to your systems; "Check all" does, two at a time.
- **Node updates:** refresh package lists, see installed and new versions, changelog, download size and package sources. Install them with live progress. Without SSH, the list stays readable through the API, and the Proxmox upgrade console opens directly for `root@pam`.
- **Container updates** through the SSH access of the node (`pct exec`); containers need no access of their own. Debian, Ubuntu and Alpine. For Fedora/RHEL-like systems the app lists the updates; you install them in the console, where `dnf` shows every change. Stopped containers are not started.
- **VM updates** through an assigned SSH host or the QEMU guest agent. If something is missing, the app says what.
- **Updates survive a lost connection.** They run as a job on the system itself. The app finds the job again after a network change or restart, and says "unknown" when it cannot tell the result. A request is never sent twice. If a system was restored or removed, you can stop looking for the outcome.
- **Result check:** broken packages, kept configuration files, services still using old files, and whether a restart is needed and why. Nothing is restarted automatically.
- **Several systems in one go:** one after the other, each with its own package list and confirmation. Stops at the first problem.
- **Release upgrades** (Debian 11 → 12 → 13, Ubuntu LTS 20.04 → 22.04 → 24.04 → 26.04): support periods, checks of space, packages, sources, `pve-container`, backups and mount points without backup; create a backup and wait for it; then a guided console with one step at a time and a final check. The app does not run the upgrade by itself.
- **Proxmox VE major upgrades:** readiness check with the official checklist. The upgrade itself is not offered in the app.
- **More care for your systems:** notes on expiring node certificates, newer versions of downloaded container templates, and an update history per system.
- **Languages:** Spanish, French, Indonesian, Portuguese (Brazil), Russian and simplified Chinese. The app follows the system language; you can choose another in the settings (also in the Android settings from version 13).

### Changed

- The update card on the node page opens the new update page.

### Security

- Before a connection is used, the machine must prove that it is the assigned one: a node by its own certificate and name, a VM by its network address. An installation starts only on the system the package list came from, and only if the list is still the same.
- Shell scripts take no free text. Package manager locks are respected and never removed. The app uses the rights you gave it and never extends them.
- The maintenance functions went through an independent security review before this version; all findings are fixed (ADR 0018).

## [0.3.0] – 2026-12-21

Security fixes from an independent review of 0.2.1, backup management, a
node page and a task center. Test version; validated with tests and demo
mode, not yet on a real server (see docs/context/STATUS.md).

### Security

- **Saved credentials stay with their server.** Proxmox and SSH passwords and token secrets are bound to the host, port, user and sign-in method they were entered for. After changing any of these, the app asks for the secret again instead of sending the old one to a new target.
- **Certificate pins are enforced on every connection.** A pinned server is accepted only with exactly the pinned certificate, also for terminal connections. Before, a different certificate signed by a trusted CA could pass.
- **Diagnostics log:** errors are stored as type and technical codes only, never as free text that could contain server replies or names.
- **Demo mode** no longer shows or opens real SSH hosts.
- **Permissions:** when the app could not read your permissions, it now says "unknown" instead of treating everything as allowed.
- **Destructive actions** (delete, restore, rollback, prune, reboot, shutdown) name the server and node, cannot run twice from a double tap, are refused if you switched servers in between, and use exactly the values you confirmed. Deleting re-checks the current state first.
- **Recent apps:** on Android 13 and later the app switcher shows no screenshot of the app. On older versions this applies while the app lock is on; with the app lock on, the content is also covered as soon as the app leaves the foreground.

### Added

- **Backup management** (Storage → Backup management):
  - Jobs with schedule, server time zone, last and next run, target, selection, exclusions and retention. Create, edit, enable/disable and run now.
  - Per-instance status: failed, overdue, not covered, no archive, unknown or OK. Unknown is shown when Proxmox did not let the app see everything (missing permissions, pool jobs).
  - Archives filterable by instance, storage and period, marked as verified (PBS), verification failed, not verified, or not supported (local storage).
  - Protect, unprotect and delete single archives; protected archives cannot be deleted.
  - Cleanup by retention rules shows Proxmox's preview first and deletes only after typing the number of archives. Nothing is deleted or restored automatically.
  - Warnings for nearly full (85 %) and full (95 %) backup targets, and for local targets where the next backup may not fit.
- **Node page** (Dashboard → node): CPU, RAM, swap, load average, IO wait, uptime, PVE and kernel version, history charts, network throughput, interfaces with bridges, VLANs and addresses (read-only), disks with SMART and ZFS, available package updates (read-only) and recent tasks. Reboot and shutdown check the permission, list the running instances and require typing the node name.
- **System summary** on the dashboard: one row per node with a health dot and the number of updates, also for single-node setups.
- **Task center:** filters for node, instance, period, type and result; tasks open with their log.
- **Guest notes** can be edited. A concurrent change on the server is refused instead of overwritten.

### Changed

- **Task results** distinguish success, success with warnings, failure and unknown.
- **Backup alerts:** a failed backup is only cleared by a later successful backup of the same instance; "overdue" uses the same rule as the backup screen.
- **Backup list** shows the real verification state instead of a fixed "OK".
- **Terminal:**
  - Early output such as the login prompt is no longer lost when the server answers quickly.
  - A console counts as connected only after the server confirms the login; a refused console is not retried automatically.
  - Input typed while disconnected is discarded, never replayed into the new session.
  - The "New" chip is gone from the session bar; the + in the app bar opens new sessions.
- **Fewer requests:** backup data is loaded once for the whole cluster, SMART temperatures are cached for 10 minutes, slow-changing data (network config, updates) refreshes less often, and nothing refreshes while the app is in the background.
- **Signing:** development and CI builds keep the existing test key, so installed test versions keep updating. Public releases will be signed only by a separate, manually started and protected workflow (ADR 0013); the permanent release key is not set up yet.


## [0.2.1] – 2026-12-21

Polish after the field test of 0.2.0 on a Samsung phone with a real Proxmox server.

### Added

- **Dashboard history:** tap the CPU, RAM or network chart for a larger history.
  - Timeframes are Proxmox's own: hour, day, week, month and year.
  - Touch a point to read its value. Latest, average and peak are shown, plus in/out for the network.
  - Only data Proxmox reports is shown. Gaps stay gaps.
- **Silent container consoles:** an LXC console that connects but shows nothing now gets a short hint instead of a bare cursor. This typically happens when the login prompt was printed before the app attached.
  - The hint lists likely causes from the container's console settings.
  - A *Send Enter* button redraws the prompt. Nothing is sent automatically.
  - If the server never confirmed the session, the hint points to the connection instead.
- **Diagnostics** (Settings → Diagnostics): a local error log you can share, copy or clear. It holds only connection, network, terminal and update events and errors.
  - It is sanitized: no passwords, tokens, addresses, server, node or guest names, and no terminal input or output.
  - Nothing is sent automatically.
- **Optional update check** (Settings → Updates). It is off by default and asks GitHub for the latest release without any account or token.
  - A downloaded APK is offered only if its SHA-256, app ID, versionCode and signing certificate pass verification.
  - Android's installer always asks for confirmation.
  - While the repository is private, the app explains that no public release is visible.

### Changed

- **Dashboard alerts** are sorted by urgency and can be collapsed. The collapsed summary keeps the count and the highest urgency. The choice is remembered.
- **Terminal session bar:**
  - the active session always scrolls into view
  - long names are shortened, with the full name as a tooltip
  - *New* stays pinned at the end
  - screen readers announce the number of sessions
- **Small screens and large text** (checked at 320, 360 and 393 dp, text up to 150 %, English and German):
  - choice fields switch to chips instead of breaking words such as "SLAAC" (IPv4/IPv6, BIOS, SSH login method, theme, restore, clone, downloads)
  - list rows, resource headers, state labels, long IPv6 addresses, disk temperatures and the create sheet no longer overflow
- **Keyboards:** CPU, RAM, swap and disk size open a numeric keyboard. Address fields keep "/" and turn off autocorrect.
- **Test builds:** all are signed with the same pinned test key and keep installing over each other. CI never generates a new key, verifies the certificate of every APK, and never switches test builds to another key.

### Fixed

- Terminal tabs that had given up reconnecting now recover when the network changes or the app returns to the foreground.
- A slow, outdated connection attempt can no longer replace a newer terminal session.
- The cluster history no longer shows partial sums while a node is missing samples.

## [0.2.0] – 2026-12-21

### Added

- **Instance management** from the instances tab (+ button):
  - step-by-step wizards for containers (template, VMID, hostname, CPU, RAM, swap, disk, network, unprivileged mode, SSH key and/or password) and VMs (ISO, VMID, name, CPU, RAM, disk, boot order, network, guest agent)
  - nodes, storages, bridges, templates and ISOs come from the server; the next free VMID is proposed
  - download of container templates (appliance list) and ISO/template files by HTTPS URL with optional checksum
  - clone (full or linked), delete (stopped guests only, typed VMID), restore from backup (new VMID or replace)
  - edit CPU, RAM, swap, disk size and network devices; pending changes are shown
  - snapshots: create (optionally with RAM), list, roll back, delete
- **Task tracking:** every action follows the Proxmox task with a live log and reports success only after Proxmox confirms it. Missing privileges are explained before an action is offered.
- **Dashboard alerts:** full storage, failed or overdue backups, SMART/wear problems, degraded ZFS pools, offline nodes and connection errors, each with a shortcut.
- Network throughput on the dashboard (node RRD data).
- Tapping the running/stopped counters opens the instance list with that filter.
- Favorites can be reordered.
- **Terminal:**
  - direct SSH with password or private key, host keys confirmed on first use and pinned; a changed key blocks the connection
  - automatic reconnect after network loss (as a new session, clearly marked)
  - full screen, adjustable font size, copy of the selection, paste with a preview for multi-line text
  - saved commands that are typed in but never run automatically
  - several sessions per target, extra keys Home/End/PgUp/PgDn and more
- Network changes (Wi-Fi, mobile data, VPN) are detected; connections are renewed and data reloaded.
- Last known data stays visible when the server is unreachable and is marked with its time.
- Settings: haptic feedback on/off, terminal font size.
- Android back button: sub-pages go back, other tabs return to the overview, the overview exits only on a second press within two seconds.
- Release workflow: signed APK plus SHA-256 checksum, refuses unsigned, debug-signed or differently signed builds.

### Changed

- More compact cards, lists and spacing; long instance names wrap to two lines.
- System bars follow light/dark mode; subtle animations and haptic feedback.
- Scroll positions and instance filters are kept across tab switches.
- Pull to refresh on all main lists.
- APKs contain arm64-v8a and armeabi-v7a only (smaller download).
- `versionCode` is now time-based, so every newer build installs over older ones.

### Fixed

- SSD wear: Proxmox reports *remaining* life. 0.1 showed it as life used, so new drives (e.g. a Samsung 990 Pro at 100 % remaining) were flagged critical. Unknown values no longer raise warnings.
- Actions confirmed in the guest action sheet could be dropped silently.

## [0.1.0] – 2026-12-20

### Added – first test version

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
