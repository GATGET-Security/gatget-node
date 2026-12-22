# Project status

*Living document. Update it at the end of every work session and keep it short.
Finished items move to CHANGELOG.md.*

**Last updated:** 2026-12-22 · **Version:** 0.6.0 (test version)

## State

0.6.0 makes maintenance a main view (settings behind a gear), adds a badge
without requests, and never forces a container restart without consent. See
CHANGELOG.md, ADR 0021 and 0022.

The owner reports that the update center installed several hundred package
updates in real operation (0.5.0). Which systems and ways were used is not
recorded, so the detailed items below stay open.

| Check | Result |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | all tests pass: engine, live backend with a fake SSH connection and a fake Proxmox console, restarts of all system types, access setup, migration from 0.4.0, demo flows incl. failures, lost connections, server switch, double tap; layout in eight languages |
| Security review of the maintenance engine | 12 findings, all fixed, each with a regression test or a container check (ADR 0018); the fixes themselves were not reviewed again |
| Review of restarts and the root session (0.5) | 12 findings, one serious (a container could have reached the node's root terminal); all fixed |
| Second review of the root session (0.6) | terminal isolation holds; 7 further findings, 6 fixed with tests, 1 documented as a limit (ADR 0022). Checked with the original `termproxy`, and with a real LXC container (`lxc-attach` in place of `pct`): no terminal, no host environment, no leftover process. The fixes were not reviewed again |
| Forced container stop | behaviour of `lxc-stop` with short and long timeouts checked on a real LXC container; the Proxmox task around it only read in the source |
| Scripts in disposable containers (manual, `tool/maintenance/`) | apt on Ubuntu 22.04/24.04: check, install, lock, lists changed meanwhile, forced `Assume-Yes`, two starts at once, full disk, reboot during a job, cut connection, job under systemd. dnf 4 and 5: listing and failure only. The whole way over a real SSH server with a stand-in for `pct`. One real Ubuntu 22.04 → 24.04 upgrade with the steps of the assistant |
| CI (GitHub Actions) | format, l10n drift, analyze, tests, release APK signed with the pinned **test** key (no release secrets) |
| Release APK | built in CI only; the local environment has no Android SDK |

## Validation debt (must be paid before a public release)

Implemented, but **not yet verified on real hardware or real servers**
(BUILD-HEAVY / DEFERRED VALIDATION). Writes only against a **disposable test
PVE** (VM or spare box), never against the production homelab, never in CI.

0. **0.5 restarts and root session on a test PVE (8.x and 9.x), first:**
   - `root@pam` with password (also with TOTP): check and install on node and container without SSH; also with unusual shell profiles (own `.bashrc`, other login shell, `/etc/motd`)
   - second cluster node (Proxmox tunnels the console through SSH)
   - API token + extra root sign-in; the ticket after two hours
   - container that ignores the shutdown: wait, cancel, force; app closed in between; the same with an HA container
   - restart node, LXC, VM and an SSH host; a node with HA guests; two-node cluster; a guest that ignores the shutdown
   - pinned kernel: file names used by `proxmox-boot-tool kernel pin` (`/etc/kernel/proxmox-boot-pin`, `next-boot-pin`, GRUB variant) are from memory, not from the source
0. **0.4 maintenance on a test PVE (8.x and 9.x):**
   - link the node (check of `pve-ssl.pem` and host name; also with a wildcard certificate), `pct exec` on real containers, `sudo` user
   - install on a disposable container; switch Wi-Fi off during it; close the app; reopen
   - node updates incl. a kernel; restart hint; `pveupgrade` console with `root@pam`
   - VM through the guest agent (permission names on 8 and 9, long output, agent restarted by its own update) and through SSH
   - Alpine (`apk`), Fedora/RHEL guests with their own mirrors; Debian 12 → 13 with the assistant, in an LXC and a VM
   - `pve8to9 --full` on a real PVE 8; certificate expiry card
   - languages: review by native speakers (es, fr, id, pt, ru, zh)
1. **0.3 security fixes on a device:**
   - pinned self-signed server: connect, then swap in a different (also a CA-signed) certificate; must be refused for REST and console
   - edit a profile's host/user/port: the app must ask for the secret again
   - recents preview on the Samsung phone (Android 13+) and on Android ≤ 12 with app lock
2. **Backups on a test PVE (8.x and 9.x):**
   - job create/edit/enable/disable/run now; the job must look identical in the web UI
   - `prune-backups` and `performance` round-trip (objects vs. strings)
   - schedules with a non-UTC node time zone; last-run attribution with two overlapping jobs
   - archive delete/protect, prune preview vs. web UI "Prune", protected archives
   - PBS: verification states, encrypted archives, a datastore without `Datastore.Audit`
   - tokens with only `Sys.Audit` (jobs readable, not editable) and without (jobs unknown)
3. **Node page:** `apt/update` without a refreshed cache; `network` with bonds and pending changes; reboot/shutdown on a test node only (connection loss handling).
4. **Notes:** Markdown notes written in the web UI survive an edit from the app.
5. **Earlier management features** (0.2.0 CHANGELOG): wizards, clone, delete, restore, config edits, disk resize, snapshots, downloads, 403 handling with scoped tokens.
6. **Alerts:** SMART/wear on SATA, NVMe and HDD; ZFS degraded.
7. **Terminal:**
   - silent-console hint on the real "Fileserver" container (read-only)
   - `cmode=shell` containers; a refused termproxy ticket shows an error and is not retried
   - termproxy close codes on `exit` vs. network loss; reconnect after Wi-Fi ↔ mobile ↔ VPN and long background pauses
   - SSH key formats, keyboard-interactive, host key change
8. **Background:** no requests while the app is in the background (check the pveproxy access log of a test server).
9. **Small screens:** Samsung keyboard number fields; 360 dp with large system font on the new screens; labels and badge of the navigation bar with Samsung's own font.
10. **Diagnostics:** the share sheet on Samsung; review a real exported report for leftovers.
11. **Update check (Android):** signature readout on API 28+ and 24–27, install permission flow, `FileProvider` handover.
12. **Release path** (ADR 0013): the first manual run of `release.yml` in the protected environment, once the owner sets up the key.
13. **0.1 items still open:** password login with TOTP/recovery keys, ticket renewal after 60 min, 2+ node cluster, ACME certificate, IPv6 literal host, biometric fallback, Android ≤ 8.
14. **iOS** has not been built yet (no macOS runner).

## Honest limitations

- **Installing updates needs root on the node:** the `root@pam` session (password), or SSH with root or password-less `sudo`. Proxmox has no API for it. With a token alone, node updates are read-only until the user signs in once more.
- **Restarting or shutting down a node** switches off guests that are too slow (Proxmox, usually after 3 minutes; no API option).
- **Proof of a node over SSH** uses public data (host name, certificate fingerprint); a wrongly assigned hostile host could send false reports (ADR 0022).
- **VMs** need the guest agent or an SSH host of their own.
- **Release upgrades** are guided, not executed by the app (ADR 0016). Proxmox VE major upgrades: readiness check only.
- **Security marking** depends on the source: Proxmox's own repositories and Alpine publish none per package.
- **dnf:** listed, but installed in the console (ADR 0018). **zypper, pacman, Windows:** recognised and explained, not managed.
- **Support dates** in the app are as of 2026-12-21 and need an update with each release (`core/maintenance/os_release.dart`).
- **Docker/Compose** updates are evaluated, not implemented (research/update-management.md).
- **CPU temperature:** the Proxmox API has no endpoint for it, so the app shows none.
- **Backup last run** is "not assignable" for schedules outside the supported calendar subset (date parts), for unknown node time zones and when two enabled jobs could have produced the same task. `/cluster/tasks` holds only recent history.
- **Multi-guest backup failures** cannot be attributed to a single guest from the task list; they stay listed for 7 days unless the same guest later succeeds.
- **Network configuration** is read-only on purpose: a wrong change to the management bridge can cut the app off its server.
- **Reconnect** opens a new shell; programs from the old one are not resumed. tmux/screen on the server keeps them running.
- **SSH:** no port forwarding, agent forwarding or SFTP.
- **VM consoles** still open noVNC in the browser.
- **Test signing key** lives only in the branch's Actions cache (evicted after 7 days without a run). If it is lost, the next build fails on purpose instead of creating a new key; installed test versions would then need one reinstall.
- **Update check:** finds nothing while the repository is private.

## Next steps

- Pay the validation debt, items 0–4, on a disposable test PVE and the Samsung phone.
- After that: reconsider automatic execution of single release upgrade paths (needs a new ADR); read-only list of Compose projects.
- **Release key** (postponed by the owner): when wanted, follow docs/release.md; release signing runs only in `release.yml` with the protected `release` environment.
- Optional: SFTP file browser on top of existing SSH sessions (dartssh2 supports SFTP; not started).
- Widgets / quick tiles, F-Droid metadata.

## Open decisions for the project owner

- **Release key setup and timing** (ADR 0013). Until then CI keeps the test key so installed versions update.
- **Repository visibility:** the in-app update check only sees public releases.
- **License:** Apache-2.0 (ADR 0002). Confirm, or switch before external contributions.
- **Application ID:** `dev.gatget.node`. It cannot be changed after the first store release.
- **Trademark wording** in `TRADEMARKS.md`.
