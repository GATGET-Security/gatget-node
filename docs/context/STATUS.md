# Project status

*Living document. Update it at the end of every work session and keep it short.
Finished items move to CHANGELOG.md.*

**Last updated:** 2026-12-21 · **Version:** 0.2.1 (test version)

## State

0.2.1 polishes 0.2.0 after a field test on a Samsung phone with a real
Proxmox server, without redesigning it:

- small-screen layout and keyboard fixes
- a terminal session bar that keeps the active session visible
- a hint for silent LXC consoles
- collapsible, sorted alerts and larger history charts
- a local, sanitized diagnostics log
- an optional update check with APK verification
- CI safeguards for the test signing key

See CHANGELOG.md.

**Field test of 0.2.0** (Samsung phone, production PVE, read-only use). The
app was well received. One finding was analysed:

- The "Fileserver" LXC console showed only a cursor while others worked.
- **Cause (server side):** termproxy attaches to the container's existing console (`lxc-console` via `dtach`) and does not replay output printed before the attach. A getty login prompt does not redraw on a resize, while a bash prompt does. The connection itself was fine.
- 0.2.1 shows a hint after 4 s and offers *Send Enter*. Empty output alone is not treated as an error.

| Check | Result |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | all tests pass, including the responsive audit (8 size/scale/language configs) and diagnostics/update flows with fake GitHub and fake Android |
| CI (GitHub Actions) | format, l10n drift, analyze, tests, release APK artifact signed with the pinned test key |
| Release APK | built in CI only; the local environment has no Android SDK. `MainActivity.kt` is compiled only in CI |

## Validation debt (must be paid before a public release)

Implemented, but **not yet verified on real hardware or real servers**
(BUILD-HEAVY / DEFERRED VALIDATION). Writes only against a **disposable test
PVE** (VM or spare box), never against the production homelab, never in CI.

1. **Management on a real PVE 8.x / 9.x (test server only):**
   - wizards
   - clone, delete, restore
   - config edits, disk resize, network edits
   - snapshots
   - downloads by URL
   - task failures and 403 handling with scoped tokens

   Details are in the 0.2.0 section of CHANGELOG.md.
2. **Alerts:** overdue-backup heuristic with real job schedules; SMART/wear on SATA, NVMe and HDD; ZFS degraded.
3. **Terminal:**
   - silent-console hint on the real "Fileserver" container: the hint appears, and *Send Enter* shows the login prompt (read-only check, no writes)
   - `cmode=shell` containers
   - termproxy close codes on `exit` vs. network loss; whether pveproxy answers WebSocket pings (a ping interval was deliberately not added)
   - reconnect and give-up recovery when switching Wi-Fi ↔ mobile data ↔ VPN and after long background pauses
   - SSH key formats, keyboard-interactive, host key change
   - session bar with many sessions and copy/paste on Samsung keyboards
4. **Small screens:** numeric keyboards on the Samsung keyboard (no decimal or minus keys expected), the chip fallback on a real 360 dp phone with large system font.
5. **Diagnostics:** the share sheet (`ACTION_SEND`) on Samsung; review a real exported report for leftovers (no names, IPs or hosts).
6. **Update check (Android):**
   - signature readout on API 28+ and on 24–27 (`GET_SIGNATURES` fallback)
   - the "install unknown apps" permission flow
   - `FileProvider` handover and installing over the running app
   - first real release with `.apk.sha256`
7. **Network detection:** `NetworkInterface.list` on Android 10/14+.
8. **0.1 items still open:**
   - password login with TOTP/recovery keys
   - ticket renewal after 60 min
   - 2+ node cluster (history requires samples from every node)
   - ACME certificate
   - IPv6 literal host
   - biometric fallback
   - Android ≤ 8
9. **iOS** has not been built yet (no macOS runner).

## Honest limitations

- **CPU temperature:** the Proxmox API has no endpoint for it, so the app shows none.
- **Reconnect** opens a new shell; programs from the old one are not resumed. tmux/screen on the server keeps them running.
- **Silent consoles:** the app cannot tell a waiting getty from a hung container; it explains both and lets the user decide.
- **Update check:** finds nothing while the repository is private (anonymous API returns 404) and ignores pre-releases (`releases/latest`).
- **SSH:** no port forwarding, agent forwarding or SFTP.
- **VM consoles** still open noVNC in the browser.

## Next steps

- **Owner, soon:** store the test signing key as the `ANDROID_TEST_KEYSTORE_BASE64` secret. This is a manual CI run with `export_test_key=EXPORT`; see docs/release.md. Until then the key lives only in this branch's Actions cache, which expires after 7 days without CI runs. CI then stops building rather than generating a new key.
- Pay validation debt 1–6 on a disposable test PVE and the Samsung phone.
- Planned: guest notes editing, task filters, node detail page, backup job editing, widgets / quick tiles.
- F-Droid metadata.

## Open decisions for the project owner

- **Signing for releases** (ADR 0011, docs/release.md), one of:
  - key rotation from the test key to a new release key: test installs keep updating, needs both keys in `release.yml`
  - uninstalling once

  `release.yml` refuses a key change until the repository variable `SIGNING_CHANGE_APPROVED=true` is set. No key is ever generated by CI or committed.
- **Repository visibility:** the in-app update check only sees public releases.
- **License:** Apache-2.0 (ADR 0002). Confirm, or switch before external contributions.
- **Application ID:** `dev.gatget.node`. It cannot be changed after the first store release.
- **Trademark wording** in `TRADEMARKS.md`.
