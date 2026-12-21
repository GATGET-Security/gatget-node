# Project status

*Living document. Update it at the end of every work session and keep it short.
Finished items move to CHANGELOG.md.*

**Last updated:** 2026-12-21 · **Version:** 0.3.0 (test version)

## State

0.3.0 fixes the confirmed findings of an independent review of 0.2.1
(`41f8bb2`) and adds backup management, a node page, a task center and guest
notes. See CHANGELOG.md and ADR 0014.

Every finding was first verified against the code, then fixed and covered by
a regression test:

- credentials bound to the server or SSH identity
- TLS pins enforced for CA-valid certificates (REST and WebSocket)
- structured diagnostics errors only
- demo mode isolated from real SSH hosts
- three-valued permissions
- task outcomes including warnings and unknown
- backup failure correlation per guest
- double execution and server-switch guards, frozen parameters
- recents preview
- early terminal output lost by broadcast streams
- termproxy sessions confirmed only by `OK`

| Check | Result |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | all tests pass, incl. local TLS servers with throwaway certificates, backup schedule/attribution/prune edge cases, destructive-action races, terminal buffering, background polling, demo flows for backups, node page, task center and notes |
| CI (GitHub Actions) | format, l10n drift, analyze, tests, release APK signed with the pinned **test** key (no release secrets) |
| Release APK | built in CI only; the local environment has no Android SDK |

## Validation debt (must be paid before a public release)

Implemented, but **not yet verified on real hardware or real servers**
(BUILD-HEAVY / DEFERRED VALIDATION). Writes only against a **disposable test
PVE** (VM or spare box), never against the production homelab, never in CI.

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
9. **Small screens:** Samsung keyboard number fields; 360 dp with large system font on the new screens.
10. **Diagnostics:** the share sheet on Samsung; review a real exported report for leftovers.
11. **Update check (Android):** signature readout on API 28+ and 24–27, install permission flow, `FileProvider` handover.
12. **Release path** (ADR 0013): the first manual run of `release.yml` in the protected environment, once the owner sets up the key.
13. **0.1 items still open:** password login with TOTP/recovery keys, ticket renewal after 60 min, 2+ node cluster, ACME certificate, IPv6 literal host, biometric fallback, Android ≤ 8.
14. **iOS** has not been built yet (no macOS runner).

## Honest limitations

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

- Pay validation debt 1–4 on a disposable test PVE and the Samsung phone.
- **Release key** (postponed by the owner): when wanted, follow docs/release.md; release signing runs only in `release.yml` with the protected `release` environment.
- Optional: SFTP file browser on top of existing SSH sessions (dartssh2 supports SFTP; not started).
- Widgets / quick tiles, F-Droid metadata.

## Open decisions for the project owner

- **Release key setup and timing** (ADR 0013). Until then CI keeps the test key so installed versions update.
- **Repository visibility:** the in-app update check only sees public releases.
- **License:** Apache-2.0 (ADR 0002). Confirm, or switch before external contributions.
- **Application ID:** `dev.gatget.node`. It cannot be changed after the first store release.
- **Trademark wording** in `TRADEMARKS.md`.
