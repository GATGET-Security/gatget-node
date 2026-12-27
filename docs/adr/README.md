# Architecture decision records

Short, append-only records of significant decisions. To change a decision,
add a new ADR that supersedes the old one. Do not rewrite history.

| # | Title | Status |
|---|---|---|
| [0001](0001-greenfield-flutter.md) | Greenfield Flutter app instead of forking an existing client | Accepted |
| [0002](0002-license.md) | Apache-2.0 for code, trademarks reserved | Accepted (pending owner confirmation) |
| [0003](0003-state-and-navigation.md) | Riverpod 3 without codegen, go_router with five tabs | Accepted, tabs amended by 0021 |
| [0004](0004-dependencies.md) | Dependency policy and current dependencies | Accepted |
| [0005](0005-tls-pinning-and-secrets.md) | TLS trust-on-first-use pinning and secret storage | Accepted, refined by 0014 |
| [0006](0006-demo-mode.md) | Demo mode as a first-class repository implementation | Accepted |
| [0007](0007-native-terminal.md) | Native terminal via termproxy, VM consoles in the browser | Accepted, VM consoles superseded by 0025 |
| [0008](0008-direct-ssh.md) | Direct SSH in the terminal, trust on first use for host keys | Accepted |
| [0009](0009-network-recovery.md) | Network change detection without a connectivity plugin | Accepted |
| [0010](0010-release-signing.md) | Release signing, version codes and the release workflow | Accepted, partly superseded by 0011 |
| [0011](0011-update-check-and-key-continuity.md) | Optional update check and test-key continuity | Accepted, signing parts superseded by 0012 |
| [0012](0012-permanent-release-key.md) | One permanent release key for every APK | Accepted, CI signing superseded by 0013 |
| [0013](0013-protected-release-path.md) | Release signing only on a separate, protected path | Accepted, approval and manual start superseded by 0033 |
| [0014](0014-identity-bound-secrets-and-guarded-writes.md) | Identity-bound secrets, strict pinning and guarded writes | Accepted, amended by 0023 |
| [0015](0015-maintenance-engine.md) | Update management without an agent on the managed systems | Accepted, amended by 0018 and 0019 |
| [0016](0016-guided-release-upgrades.md) | Release upgrades are prepared and guided, not executed | Accepted |
| [0017](0017-languages.md) | Eight languages, translated at build time | Accepted |
| [0018](0018-maintenance-engine-hardening.md) | Hardening of the maintenance engine | Accepted |
| [0019](0019-root-session-channel.md) | Updates through the root session of Proxmox | Accepted, amended by 0022 |
| [0020](0020-restarts.md) | Restarts: need, confirmation and proof | Accepted, forced container stop superseded by 0022 |
| [0021](0021-maintenance-as-main-view.md) | Maintenance as a main view, settings behind a gear | Accepted, list of tabs superseded by 0032 |
| [0022](0022-consent-before-force.md) | No forced container restart without consent; second hardening of the root session | Accepted |
| [0023](0023-confirmed-server-and-end-to-end-tests.md) | Actions belong to the confirmed server; tests on real systems | Accepted |
| [0024](0024-remote-access.md) | Remote access with a WireGuard tunnel of the app's own | Accepted |
| [0025](0025-vm-console-in-the-app.md) | VM consoles inside the app | Accepted |
| [0026](0026-going-public.md) | Going public: order of the steps, end of the test key | Accepted |
| [0027](0027-release-without-a-tag.md) | Releases without a tag made by hand | Accepted, mark of betas superseded by 0030, manual start and publication by 0033 |
| [0028](0028-docker.md) | Docker and Compose through the maintenance center | Accepted |
| [0029](0029-files-over-sftp.md) | Files over SFTP | Accepted, saving, overwriting and copying superseded by 0031, places in the app by 0032 |
| [0030](0030-betas-are-pre-releases.md) | Betas are pre-releases, and the update check finds them | Accepted |
| [0031](0031-write-into-existing-files.md) | Write into existing files instead of exchanging them | Accepted |
| [0032](0032-files-as-main-view.md) | Files as a main view, storage in the overview | Accepted |
| [0033](0033-automatic-releases.md) | Releases without a manual approval | Accepted |
| [0034](0034-files-across-systems.md) | Files across systems, tabs, archives, trash | Accepted, layout of the pages superseded by 0035 |
| [0035](0035-compact-file-pages.md) | Compact file pages, one place for every control | Accepted |
| [0036](0036-container-files-through-the-node.md) | Files of containers through their node, SSH diagnosis | Accepted |
| [0037](0037-main-views-with-halves.md) | One place for everything, main views with two halves | Accepted |
| [0038](0038-files-of-vms-stay-with-ssh.md) | Files of VMs stay with SSH, not the guest agent | Accepted |
| [0039](0039-one-second-look-at-a-silent-agent.md) | A silent guest agent is asked once more, only for reading | Accepted |
| [0040](0040-one-file-manager-for-all-kinds-of-storage.md) | One file manager for servers, shares, clouds and the phone | Accepted |
| [0041](0041-folders-of-the-phone.md) | Folders of the phone without a storage permission | Accepted |
| [0042](0042-folder-synchronisation.md) | Synchronising two folders | Accepted |
| [0043](0043-transfers-that-survive-the-app.md) | Transfers that survive a restart of the app | Accepted |
| [0044](0044-without-a-proxmox-server.md) | Using the app without a Proxmox server | Accepted |
| [0045](0045-own-smb-client.md) | An SMB client of our own | Accepted |
| [0046](0046-own-webdav-client.md) | A WebDAV client of our own, and Nextcloud | Accepted |
| [0047](0047-finding-shares-on-known-systems.md) | Finding shares and clouds on known systems, without scanning | Accepted |

Template: Context → Decision → Consequences.
