# Project status

*Living document. Update it at the end of every work session and keep it short.
Finished items move to CHANGELOG.md.*

**Last updated:** 2026-12-20 · **Version:** 0.1.0 (first test version)

## State

The first installable test version is complete. It contains:

- dashboard, instances, instance details, terminal, storage and settings
- onboarding (welcome, add server, certificate review, TFA)
- demo mode
- DE/EN localization and light/dark themes
- the biometric app lock

The real Proxmox connectivity is implemented: token and ticket authentication,
TFA, TLS pinning, termproxy.

| Check | Result |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | all tests pass (core client, models, demo repository, controllers, widget smoke tests) |
| CI (GitHub Actions) | green: format, l10n drift, analyze, tests, release APK artifact (~61 MB universal APK) |
| Release APK | built in CI only; the local environment has no Android SDK |

## Validation debt (must be paid before a public release)

These items are implemented but **not yet verified on real hardware or real
servers**. This is intentional (BUILD-HEAVY / DEFERRED VALIDATION).

1. **Real PVE 8.x / 9.x server:**
   - token login
   - password login with TOTP and recovery keys
   - ticket renewal after 60 minutes
   - cluster with 2+ nodes (node list, guests on several nodes)
2. **TLS:**
   - TOFU flow with the default self-signed certificate
   - system-trusted certificate (ACME)
   - changed-certificate warning after `pvecm updatecerts`
   - IPv6 literal host
3. **termproxy:**
   - LXC console and node shell with a ticket
   - the same with an **API token** (permissions, `Sys.Console`)
   - resize, keep-alive, reconnect after network loss
4. **Power actions and backups** against real tasks, including permission errors (403) with a scoped token.
5. **Storage:**
   - `disks/list` and SMART temperatures on SATA, NVMe and HDD
   - `zfs` endpoint permissions (tokens without `Sys.Audit`)
6. **Android device:**
   - APK install on Android 7, 10 and 14+
   - biometric prompt and device-credential fallback
   - `FlutterFragmentActivity` with the AppCompat theme on Android ≤ 8
   - the adaptive icon
   - soft keyboard and extra keys in the terminal
7. **Release signing** with real secrets. The CI APK currently uses a cached debug key.
8. **iOS** has not been built yet (no macOS runner). Bundle ID and Face ID string are prepared.

## Next steps

- Pay validation debt items 1–6 with a disposable test VM running PVE. **Not** with the production homelab, and never in CI.
- Configure release signing secrets so test builds update seamlessly.
- Planned features:
  - snapshots (list, create, roll back)
  - guest notes editing
  - task filtering
  - node detail page
  - widgets / quick tiles
- Accessibility pass (TalkBack labels on charts, larger font scales).
- F-Droid metadata.

## Open decisions for the project owner

- **License:** Apache-2.0 (ADR 0002). Confirm, or switch before external contributions.
- **Application ID:** `dev.gatget.node`. It cannot be changed after the first store release.
- **Trademark wording** in `TRADEMARKS.md`.
