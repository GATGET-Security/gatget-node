# AGENTS.md

Instructions for AI coding agents and human contributors. This is the
**canonical** agent guide; tool-specific files (`CLAUDE.md`, …) only point
here. Keep this file short and stable. Living state belongs in
[`docs/context/STATUS.md`](docs/context/STATUS.md).

## Project

GATGET Node is a free, open-source Proxmox VE client for Android, with iOS to
follow. It is built with Flutter and talks **directly** to the Proxmox REST API.

The priorities below are ordered. When two of them conflict, the earlier one
wins.

1. **Security and stability.** Never weaken TLS, never leak secrets.
2. **First-class usability.** Every flow works one-handed on a phone.
3. **Privacy.** No cloud, accounts, telemetry, analytics, ads or trackers. Never add an SDK that phones home.
4. **German and English** at the same quality; six more languages kept complete (ADR 0017).

## Repository map

```
lib/
  core/proxmox/   Pure Dart Proxmox API client, models, TLS pinning (NO Flutter imports)
  core/maintenance/  Pure Dart update engine: shell scripts, parsers, upgrade rules (NO Flutter imports)
  core/docker/    Pure Dart Docker: scripts, models, update plans (NO Flutter imports)
  core/files/     Pure Dart file manager: paths, safe saving, deleting, copying (NO Flutter imports)
  core/sync/      Pure Dart folder synchronisation: comparing, planning, running (NO Flutter imports)
  core/smb/, core/webdav/  Pure Dart clients for SMB 2.1–3.1.1 and WebDAV/Nextcloud (NO Flutter imports)
  data/           Repository seam: live (API) + demo implementations, stores, profiles, settings
  app/            Riverpod providers, session state machine, router, app shell
  features/       Screens, one folder per feature (dashboard, instances, terminal, storage, settings, servers, …)
  ui/             Design system: theme, formatting, labels, shared widgets
  l10n/           ARB files (app_en.arb is the template) + generated code
test/             Unit + widget tests (demo data and mocked HTTP only)
integration_test/ Flows a person would do; run as widget tests (test/e2e) and on emulators
tool/             Screenshot renderer, icon generator, maintenance script tests in containers,
                  disposable Proxmox VE, Docker, SSH, Samba and WebDAV servers, emulator scripts, release signing
docs/             Architecture, ADRs, research, design notes, living status
```

## Commands

```bash
flutter pub get
flutter gen-l10n                      # after editing lib/l10n/*.arb (generated files are committed)
dart format lib test integration_test tool  # page width 120 (analysis_options.yaml)
flutter analyze
flutter test
flutter build apk --release           # needs the Android SDK (CI builds it)
flutter test tool/screenshots/screenshots_test.dart --update-goldens   # renders tool/screenshots/out/
python3 tool/icons/generate_icons.py  # regenerates launcher icons
```

`docs/testing.md` lists all tests and what is simulated.
`android.yml`, `vpn.yml` (emulators), `proxmox.yml` (disposable Proxmox VE), `docker.yml` (disposable Docker), `sftp.yml` (disposable SSH servers) and `shares.yml` (disposable Samba and WebDAV servers) run when their files change.

CI (`.github/workflows/ci.yml`) runs these checks: format, l10n drift,
analyze, test, and whether the release APK builds. Signed APKs come only from
`release.yml`, which releases each new version on `main` (`docs/release.md`).

## Hard rules

- `lib/core/**` must not import Flutter. It stays extractable as a package.
- Screens never call `ProxmoxClient` directly. They go through `ProxmoxRepository` (live or demo).
- **Secrets** (token secrets, passwords) live only in `SecretStore` (Keystore/Keychain):
  - never in shared preferences or logs
  - never in exception messages
  - never in tests or fixtures
- **TLS:** no accept-all certificate callbacks.
  - A self-signed certificate is accepted only when its SHA-256 fingerprint matches the pin the user explicitly approved for that host.
  - HTTP (cleartext) is rejected.
- **Tests and CI** use only the demo repository, mocked HTTP clients and servers made for the run (local TLS server, containers, the disposable Proxmox VE of `tool/pve/`, ADR 0023).
  - Never use real homelab hosts, tokens or passwords in tests, CI, fixtures or docs.
  - Use `*.invalid` / `example` hosts.
- **Strings:** every user-facing string goes in **all** `app_*.arb` files (checked by a test).
  - German uses the informal "du".
  - Sizes use IEC units (GiB), as in the Proxmox UI.
- **Maintenance scripts** (ADR 0015): no free text into a shell, no lock removal, no automatic restart, repair, source change or release upgrade, no retry of a write. A lost answer is *unknown*.
- **Docker** (ADR 0028): never delete images, volumes, networks or data; local socket only; no installation; environment variables and commands of containers never leave the system.
- **Files** (ADR 0029): no overwriting or deleting without a confirmation of exactly that, no following of links while deleting, no command on the server except the fixed one of ADR 0036 (only checked numbers, node name and marks in it, never a path), no storage permission.
- **Sync** (ADR 0042): nothing is deleted unless the user chose that, a one-way source is never written, nobody is asked and no VPN started in the background.
- **SMB, WebDAV** (ADR 0045, 0046): no SMB 1 and no fallback to it, everything signed or encrypted; WebDAV only over HTTPS with the TLS rule above.
- Do not copy code from AGPL/GPL projects (including the official Proxmox app).
  - Protocol knowledge is fine.
  - Code is not. See ADR 0001/0002.
- New dependencies need a reason in `docs/adr/0004-dependencies.md`.
  - Licenses must be permissive.
  - The package must have no network side effects.

## Working mode: BUILD-HEAVY / DEFERRED VALIDATION

- **Build breadth first.** Implement complete vertical slices instead of polishing one screen.
- **Run cheap checks continuously:** `flutter analyze`, unit and widget tests, the demo-mode smoke test.
- **Defer expensive validation**, but record it.
  - Expensive validation means a real PVE server, real devices, biometrics, release signing and store builds.
  - Everything that was not validated goes in the *Validation debt* list in `docs/context/STATUS.md`.
  - Pay the debt before a release.
- Prefer a working demo path over mocks in UI tests. The demo repository is the fixture.

## Working on your own: from the change to the release

The owner decided on 2026-12-24 (ADR 0033): work without asking up to the
publication. Ask only about a real blocker or a decision that concerns security.

1. **Finish a block:** test it, commit it, push it to a branch, open a pull request.
2. **Merge it yourself** when the required checks and all others that ran are green. Never around a check, never with a test skipped or weakened to get there. Not on your own: pull requests from outside, which are the owner's to decide.
3. **Release relevant changes of the product:** raise `version:` in `pubspec.yaml` (with the build number), date the section in `CHANGELOG.md`, update `STATUS.md`. The merge starts `release.yml`, which tests, builds, signs and publishes. Changes of docs, tests or tools alone need no release.
4. **See it through:** watch the run until the release is public. Correct failures yourself: run a job again only if the cause lies outside, otherwise fix it.
   Then look at what users get: the release is public, marked as a pre-release and immutable, the tag is at the tested commit, checksum and signing certificate of the downloaded APK are right, and the update check of the version before finds it. Tell the owner in a few words.
5. **Betas only.** Every version is a pre-release until the owner explicitly allows a final one (`tool/release/channel`).
6. **Published is published:** never change, replace, delete or move a release or its tag. A mistake gets a new version.

These stay with the owner. Never do them, even if a tool would let you:

- approve a deployment (environment `release-process`), or get around the check *Release process*: no change of the check, no other job with its name, no merge while it is red or waiting
- change settings, rules, environments, secrets or permissions on GitHub
- make, read, move or replace the signing key or its pin

Changes of the release process (`.github/`, `tool/release/`,
`android/release-cert.sha256`) go into a pull request of their own, say what they
mean for the key, and wait for the owner's approval.

## Context lifecycle

| Artifact | Purpose | Update when |
|---|---|---|
| `AGENTS.md` | Stable rules and commands | Rules change (rarely) |
| `docs/context/STATUS.md` | Current state, next steps, validation debt | End of every work session |
| `docs/adr/NNNN-*.md` | Decisions with reasons (append-only) | A significant decision is made or superseded |
| `docs/architecture.md` | How the system fits together | Structure changes |
| `CHANGELOG.md` | User-visible changes | Every user-visible change |

Keep `STATUS.md` under about 150 lines. Move finished items to `CHANGELOG.md`.
Never edit an accepted ADR's decision. Write a new ADR that supersedes it.

## Conventions

- State: Riverpod 3 without code generation (`Notifier`, `FutureProvider.autoDispose.family`).
- Navigation: go_router with `StatefulShellRoute` for the five tabs.
- Icons: Lucide (`lucide_icons_flutter`). Material icons only where Lucide has no equivalent.
- Commits: imperative subject (≤ 72 chars), body explains *why*.
