# Project status

*Living document. Update it at the end of every work session and keep it short.
Finished items move to CHANGELOG.md.*

**Last updated:** 2026-12-22 · **Version:** 0.8.0 (being prepared as the first public release)

## State

0.8.0 adds remote access with a WireGuard tunnel of the app's own (ADR 0024)
and VM consoles inside the app (ADR 0025). What is simulated and what is
real: [testing.md](../testing.md).

The owner used the 0.8.0 test build on a Samsung phone successfully; which
functions is not recorded. The owner also reports that the update center
installed several hundred package updates in real operation (0.5.0). Which
systems and ways were used is not recorded.

| Check | Result |
|---|---|
| `flutter analyze`, `flutter test` | clean; all 692 pass (locally; the last commits had no CI yet, see below) |
| Emulators (Android 7, 14, 16; en, ru, de; up to text ×1.3) | all 8 flows pass on each: 7 in demo mode, 1 against a local TLS server |
| Release build on Android 15 | tabs, terminal, deletion confirmed by typing, rotation, back key, killed process pass. The step "app lock with the device PIN" and the log check after it passed for 0.7, **not yet for 0.8**: twice the script stopped there, first because it typed too early, then probably because the row it looks for is now below the fold. Both changed, not run again |
| **Remote access, emulators (Android 10, 16)** | **not finished.** Passed on both: import from a file, Android's question, certificate, sign-in through the tunnel in 1 s; no key in the log. Failed since: two races in the first setup, fixed and covered by a widget test as far as Dart goes, but **not run on Android again**. Never reached: only this app uses the tunnel (the rules looked right, the check was too strict), terminal/VM console/SSH through it, coming home, foreign Wi-Fi, other VPN, permission revoked, switching servers. These pass only against a simulated phone |
| Disposable Proxmox VE 9.3.1 | all 19 live tests pass, among them the VM console, backup/restore, updates of node and container, second factor, node restart |
| Security reviews | 0.4: 12 findings; 0.5: 12; 0.6: 7; 0.7: two reviews by independent agents; 0.8: three, 29 findings. All confirmed ones fixed, most with tests; two are documented limits (ADR 0022, always-on VPN on Android 7–8.0). The last fixes were not reviewed again |
| Secrets in the history | gitleaks over all commits: none; authors and addresses checked by hand |
| Dependencies | permissive licenses only (BSD, MIT, Apache-2.0) |
| Release workflow | signing scripts run with a throw-away key; approval and draft release untested until the first real run |

**Going public** (ADR 0026, checklist in [release.md](../release.md)): the free
minutes for private repositories are used up, so GitHub starts no jobs until
the repository is public. Prepared: everything up to the owner's steps.
Checked on 2026-12-22 for secrets and private data: the whole history of both
branches, the logs of 167 jobs (GitHub lost those of two broken-off ones), all 25 versions of the
screenshots. Nothing found. The contents of the old artifacts could not be
looked at from here; by design they hold test APKs, screenshots of the demo
and logs of emulators.

## Validation debt

**Before the public release:** the "Must" list in
[testing.md](../testing.md#before-the-first-public-release) and the owner's
checklist in [release.md](../release.md#going-public-checklist-for-the-owner).

**Later, on real hardware or servers** (never against the production homelab):

- **Remote access with a real FRITZ!Box and phone:** QR code of the router, Wi-Fi ↔ mobile data, IPv6-only and DS-Lite lines, other VPN apps, vendor battery savers, permission forgotten by Android
- VM console: Windows guests, French layout, tablets with keyboard and mouse
- Proxmox VE 8: permissions of the guest agent, `pve8to9 --full`, restarts, backups
- Cluster: second node through the SSH tunnel, HA guests, two-node restart
- Pinned kernels: file names used by `proxmox-boot-tool kernel pin` are from memory, not from the source
- Unusual root shells (other login shell, `/etc/motd`, own `.bashrc`); ticket renewal after two hours
- Alpine and Fedora/RHEL guests with their own mirrors; Debian 12 → 13 with the assistant
- Backups: PBS verification and encrypted archives, node in another time zone, overlapping jobs
- Alerts: SMART and wear on SATA, NVMe and HDD; degraded ZFS
- Node network page with bonds and pending changes
- Terminal: SSH key formats, keyboard-interactive, reconnect after Wi-Fi ↔ mobile ↔ VPN and long pauses
- Samsung phone: font, keyboard, share sheet, recents preview with app lock
- Update check against a real public release, including the installation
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
- **Docker/Compose** updates are evaluated, not implemented (research/update-management.md).
- **CPU temperature:** the Proxmox API has no endpoint for it, so the app shows none.
- **Backup last run** is "not assignable" for schedules outside the supported calendar subset (date parts), for unknown node time zones and when two enabled jobs could have produced the same task. `/cluster/tasks` holds only recent history.
- **Multi-guest backup failures** cannot be attributed to a single guest from the task list; they stay listed for 7 days unless the same guest later succeeds.
- **Network configuration** is read-only on purpose: a wrong change to the management bridge can cut the app off its server.
- **Reconnect** opens a new shell; programs from the old one are not resumed. tmux/screen on the server keeps them running.
- **SSH:** no port forwarding, agent forwarding or SFTP.
- **VPN:** one at a time on Android, and only while the app is used. A VPN of another app that is just connecting is invisible to the app and could lose its place (ADR 0024).
- **VM consoles:** no sound, no shared clipboard, layouts US, German and French; the browser cannot use the app's VPN.
- **First list of updates on a fresh node:** Proxmox needs up to a minute for it on slow hardware; the app gives up after 20 seconds and shows it on the next refresh.
- **Test builds** cannot be updated to the first release; they need one reinstall (ADR 0026).
- **Update check:** finds nothing until the first release is published.

## Next steps

1. Owner: steps 1 to 7 of the checklist in [release.md](../release.md).
2. Run *CI*, *Android* and *Remote access* on GitHub until they are green, the whole journey in `integration_test/vpn_test.dart` included. *Proxmox VE* is green for the present code (run 51089874224): nothing it tests has changed since.
3. After the beta: reports from real servers; Proxmox VE 8 as a second disposable server.
4. Later, optional: automatic single upgrade paths (needs an ADR), Compose projects (read-only), SFTP, widgets, F-Droid metadata.

## Open decisions for the project owner

- **Application ID:** `dev.gatget.node`. It cannot be changed after the first store release.
- **Trademark wording** in `TRADEMARKS.md`.
