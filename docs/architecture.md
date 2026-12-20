# Architecture

## Layers

```
┌──────────────────────────── features/ (screens) ────────────────────────────┐
│ dashboard · instances · terminal · storage · settings · servers · onboarding │
└───────────────▲──────────────────────────────────────────▲──────────────────┘
                │ watch providers                          │ shared widgets
┌───────────────┴───────────── app/ ──────────────┐  ┌──────┴───── ui/ ──────────┐
│ providers.dart: settings, servers, session      │  │ theme · format · labels   │
│ data_providers.dart: overview, guests, tasks …  │  │ cards · metrics · status  │
│ router.dart (go_router) · shell.dart (tabs)     │  └───────────────────────────┘
└───────────────▲─────────────────────────────────┘
                │ ProxmoxRepository (interface)
┌───────────────┴───────────── data/ ─────────────────────────────────────────┐
│ live/LiveProxmoxRepository ── ProxmoxClient     demo/DemoProxmoxRepository  │
│ live/TermProxySession (WebSocket)               demo/DemoShellSession       │
│ storage/ (KeyValueStore, SecretStore) · servers/ServerProfile · settings/   │
│ connection/ServerConnector (creates clients/repositories; fake in tests)    │
└───────────────▲─────────────────────────────────────────────────────────────┘
                │
┌───────────────┴──────── core/proxmox/ (pure Dart, no Flutter) ──────────────┐
│ ProxmoxClient · endpoint · credentials · errors · tls (pinning) · termproxy │
│ models: resources, node, guest, tasks, storage                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

- **core/proxmox** is a typed, dependency-light API client. It never imports Flutter, so it can be moved into its own package and tested in plain Dart.
- **data** defines the single seam the UI depends on: `ProxmoxRepository`. Two implementations exist:
  - `LiveProxmoxRepository` talks to the real API.
  - `DemoProxmoxRepository` simulates a homelab in memory: metrics, tasks that take time, power state changes, backups and a small shell.
- **app** holds global state (Riverpod) and navigation.
- **features** are screens. They only read providers and call repository methods through helpers such as `runPowerAction`.

## Session state machine

`SessionController` (in `app/providers.dart`) connects the active server
profile.

```
           ┌──────────── profile changes / reconnect ───────────┐
           ▼                                                    │
 Idle ─▶ Connecting ─▶ Connected(repository)                    │
            │  ├─▶ NeedsPassword(error?) ── submitPassword ─────┤
            │  ├─▶ NeedsTfa(challenge) ──── submitTfa ──────────┤
            │  └─▶ Failed(error) ── certificate review / retry ─┘
```

- **Generation counter.** A generation number discards results from stale connection attempts.
- **Demo profiles** connect synchronously.
- **Adoption.** The add-server flow hands its already authenticated client to the session with `adopt()`, so the user does not have to log in, or enter TFA, twice.
- **Gating.** `SessionGate` renders the right UI for each state. Data screens are only built when the session is `Connected`.

## Data flow and refresh

- Screens watch `FutureProvider.autoDispose` providers, e.g. `overviewProvider` and `guestDetailsProvider(vmid)`.
- `autoRefresh(ref)` re-invalidates providers every *n* seconds (a user setting), only while they are being watched.
- `AsyncView` keeps showing the last data during reloads and errors, and adds a `StaleBanner` instead of blanking the screen.
- `ProviderScope(retry: null)`: errors are shown with an explicit *Try again*. The app never hammers an unreachable server with automatic retries.
- **Power actions and backups:**
  - They return a UPID.
  - `runPowerAction` and `runBackup` poll the task to completion, keep a "pending" marker for the UI, show a snackbar and invalidate the affected providers.

## Security

- **TLS (`core/proxmox/tls.dart`):**
  - `PinnedHttpClientFactory` creates `dart:io` HttpClients.
  - Their `badCertificateCallback` accepts a certificate *only* if its SHA-256 matches the profile's pin and the host matches.
  - System-trusted certificates pass through the normal validation.
  - `SocketCertificateProbe` fetches the certificate for review without sending any data.
- **Secrets:** `SecretStore` (Keystore/Keychain). `ServerProfile` contains no secrets.
- **Tickets:** renewed after 60 minutes, before the 2-hour expiry. The CSRF token is sent on writes only.
- **App lock:** `AppLockGate` sits above the navigator and listens to lifecycle events. It re-locks after the configured grace period.

Details and threat model: [ADR 0005](adr/0005-tls-pinning-and-secrets.md).

## Terminal

- `TerminalSessionsController` keeps xterm `Terminal` buffers and sessions alive across tab switches. It closes them all when the server changes.
- **Live sessions:**
  1. `POST …/termproxy` returns a port and ticket.
  2. The app opens a WebSocket `…/vncwebsocket` (subprotocol `binary`).
  3. It sends `user:ticket\n` and waits for `OK`.
  4. Frames: `0:len:data` for input, `1:cols:rows:` for resize, `2` as keep-alive every 30 s.
- **Demo sessions** use a line-discipline shell with realistic commands.
- **VMs** have no serial console by default. They open the noVNC console of the web UI in the browser.

## Localization

- ARB files live in `lib/l10n/`. `app_en.arb` is the template; `app_de.arb` is the German translation.
- `flutter gen-l10n` writes `lib/l10n/generated/`. The generated files are committed, and CI checks them for drift.
- Labels for Proxmox concepts (task types, OS types, storage types) live in `ui/labels.dart`.

## Testing strategy

| Level | What | Where |
|---|---|---|
| Unit | API client with `MockClient` (auth, TFA, renewal, errors, cert mismatch), models, endpoint parsing, TLS helpers | `test/core/` |
| Unit | Demo repository behavior, server/session controllers with a fake connector, filtering | `test/data/`, `test/app/`, `test/features/` |
| Widget | Full app in demo mode: onboarding, all tabs, German/dark, app lock | `test/widget/` |
| Visual | Screenshot renderer with real fonts (manual) | `tool/screenshots/` |

No test touches the network or uses real credentials.
