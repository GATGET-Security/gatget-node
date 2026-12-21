# Architecture

## Layers

```
┌──────────────────────────── features/ (screens) ────────────────────────────┐
│ dashboard · instances · manage · provisioning · tasks · terminal · storage … │
└───────────────▲──────────────────────────────────────────▲──────────────────┘
                │ watch providers                          │ shared widgets
┌───────────────┴───────────── app/ ──────────────┐  ┌──────┴───── ui/ ──────────┐
│ providers.dart: settings, servers, session      │  │ theme · format · labels   │
│ data_providers.dart: overview, guests, tasks …  │  │ cards · metrics · status  │
│ alerts · network_watch · ssh_providers          │  │ validation · haptics      │
│ router.dart (go_router) · shell.dart (tabs)     │  └───────────────────────────┘
└───────────────▲─────────────────────────────────┘
                │ ProxmoxRepository (interface)
┌───────────────┴───────────── data/ ─────────────────────────────────────────┐
│ live/LiveProxmoxRepository ── ProxmoxClient     demo/DemoProxmoxRepository  │
│ live/TermProxySession (WebSocket)               demo/DemoShellSession       │
│ ssh/SshTerminalSession (dartssh2) · ssh/SshHost (no secrets)                │
│ storage/ (KeyValueStore, SecretStore) · servers/ServerProfile · settings/   │
│ connection/ServerConnector (creates clients/repositories; fake in tests)    │
└───────────────▲─────────────────────────────────────────────────────────────┘
                │
┌───────────────┴──────── core/proxmox/ (pure Dart, no Flutter) ──────────────┐
│ ProxmoxClient · endpoint · credentials · errors · tls (pinning) · termproxy │
│ transport (ResettableHttpClient)                                            │
│ models: resources, node, guest, tasks, storage, provisioning, specs         │
└─────────────────────────────────────────────────────────────────────────────┘
```

- **core/proxmox** is a typed, dependency-light API client. It never imports Flutter, so it can be moved into its own package and tested in plain Dart.
- **data** defines the single seam the UI depends on: `ProxmoxRepository`. Two implementations exist:
  - `LiveProxmoxRepository` talks to the real API.
  - `DemoProxmoxRepository` simulates a homelab in memory: metrics, tasks that take time, power state changes, backups and a small shell.
- **app** holds global state (Riverpod) and navigation.
- **features** are screens. They only read providers and call repository methods, usually through `runTask`.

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
- **Every write is a tracked Proxmox task** (`features/tasks/task_runner.dart`, `runTask`):
  - The repository call returns a UPID (or `null` for synchronous config changes).
  - `runTask` polls the task until Proxmox reports its exit status, shows progress with the live task log, and only then reports success. A failed task shows the Proxmox error with the log.
  - It keeps a "pending" marker on the guest, gives haptic feedback, and invalidates the affected providers.
  - Before an action, screens check the effective privileges (`permissionsProvider`, `GET /access/permissions`) and explain a missing privilege instead of offering a button that would fail.
  - Destructive actions (delete, rollback, replace on restore) use `showConfirmSheet`; deleting a guest requires typing its VMID.
- **Wizards** (`features/provisioning/`) load nodes, storages (filtered by content type), bridges, templates and ISOs from the server, propose the next free VMID and safe defaults (unprivileged containers, VirtIO, `qemu-guest-agent`), and validate every field with the pure functions in `core/proxmox/models/specs.dart`.
- **Config edits** send only the changed keys together with the config `digest`, so a concurrent change on the server is rejected instead of overwritten.

## Dashboard alerts

`computeAlerts` (`app/alerts.dart`) is a pure function over the overview,
recent tasks and storage data. Rules:

| Alert | Rule |
|---|---|
| Connection | the last refresh failed; shows the time of the last good data |
| Node offline | a cluster node reports `offline` |
| Storage full | ≥ 85 % warning, ≥ 95 % critical; shared storages counted once |
| Backup failed | a `vzdump` task failed in the last 7 days and no later backup of the same guest succeeded |
| Backup overdue | the guest is covered by an enabled backup job and its last backup is older than `max(1.5 × usual gap, usual gap + 6 h)`; the usual gap is the median of up to 6 recent gaps; guests without history are not flagged |
| Disk | SMART failed or ≥ 90 % rated life used (critical); ≥ 80 % used or ≥ 70 °C (warning) |
| ZFS | `DEGRADED` (warning); `FAULTED`, `UNAVAIL`, `REMOVED`, `OFFLINE` (critical) |

**SSD wear.** PVE's `disks/list` reports `wearout` as the *remaining* life in
percent (NVMe: `100 − Percentage Used`). The app converts it to *used* life
once, in the model. Missing or unparsable values stay unknown and never
raise an alert. The Proxmox API exposes no CPU temperature, so the app does
not show one; network throughput comes from the node RRD (`netin`/`netout`).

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

- `TerminalSessionsController` keeps xterm `Terminal` buffers and sessions alive across tab switches. It closes them all when the server changes. Several tabs can point at the same target.
- **Live sessions (termproxy):**
  1. `POST …/termproxy` returns a port and ticket.
  2. The app opens a WebSocket `…/vncwebsocket` (subprotocol `binary`).
  3. It sends `user:ticket\n` and waits for `OK`.
  4. Frames: `0:len:data` for input, `1:cols:rows:` for resize, `2` as keep-alive every 30 s.
- **SSH sessions** (`data/ssh/`, ADR 0008): dartssh2, host keys trusted on first use and pinned, a changed key blocks the connection.
- **Reconnect:** a session that ends with a lost connection (not a normal `exit`) is reopened with back-off (1, 3, 8, 15, 30, 60 s) and immediately when the network returns. It is a new shell, and the terminal says so.
- **Input:** extra keys with sticky Ctrl/Alt, copy of the selection, paste with a preview for multi-line text, saved commands that are typed in but never sent with Enter.
- **Demo sessions** use a line-discipline shell with realistic commands; the demo also has an SSH host with a fixed host key.
- **VMs** have no serial console by default. They open the noVNC console of the web UI in the browser.

## Network changes

`NetworkWatcher` (`app/network_watch.dart`, ADR 0009) compares the local
interfaces every 5 s while the app is visible. On a change, or after a pause
of 30 s or more, it drops the HTTP connection pool, reloads the overview (or
reconnects a session that failed offline) and probes the terminal sessions.
Independently, every request that fails with a socket error or timeout drops
the pool.

## Diagnostics and updates

- **Diagnostics log** (`data/diagnostics/`, `app/diagnostics.dart`):
  - `DiagnosticsLog` keeps the newest 300 events in the key-value store.
  - `diagnosticsRecorderProvider` records state changes of the session, the network and the terminal tabs. Tabs get anonymous labels such as "lxc console #2".
  - `installErrorHooks` adds uncaught Flutter and platform errors, with up to five app stack frames.
  - Every message goes through `sanitize()`, which removes secrets, URLs, addresses, user IDs, UUIDs, random strings and host names, then every server, node, guest and SSH host name the app knows.
  - Terminal content never reaches the log.
- **Update check** (`data/updates/`, `app/updates.dart`, ADR 0011):
  - `UpdateService` makes anonymous GitHub requests with a host allow-list checked on every redirect, a size limit and streaming SHA-256.
  - `verifyApk()` is pure logic. It checks the checksum, app ID, versionCode and signer, or a v3 lineage.
  - `PlatformBridge` (method channel `dev.gatget.node/platform`, `MainActivity.kt`) reads package facts, hands the APK to the system installer through a `FileProvider`, and opens the share sheet.
- **Silent LXC consoles** (`core/proxmox/console_diagnosis.dart`, `features/terminal/quiet_console.dart`):
  - A confirmed session without visible output for 4 s gets a hint that is not an error.
  - The hint lists causes derived from the container's console settings and offers to send Enter. Nothing is sent automatically.
  - termproxy attaches to an existing console and does not replay a login prompt printed before the attach.

## Localization

- ARB files live in `lib/l10n/`. `app_en.arb` is the template; `app_de.arb` is the German translation.
- `flutter gen-l10n` writes `lib/l10n/generated/`. The generated files are committed, and CI checks them for drift.
- Labels for Proxmox concepts (task types, OS types, storage types) live in `ui/labels.dart`.

## Testing strategy

| Level | What | Where |
|---|---|---|
| Unit | API client with `MockClient` (auth, TFA, renewal, errors, cert mismatch), models, endpoint parsing, TLS helpers | `test/core/` |
| Unit | Demo repository behavior, management operations, alerts, SSH host keys, terminal reconnect and quiet consoles, network detection, diagnostics sanitizer and log, release parsing and APK verification, history series | `test/data/`, `test/app/`, `test/features/` |
| Widget | Full app in demo mode: onboarding, all tabs, German/dark, app lock, back navigation, wizards, management flows, terminal/SSH, dashboard history, diagnostics, updates (fake GitHub and fake Android) | `test/widget/` |
| Layout | Every main view and wizard at 320/360/393 dp, text ×1.0–1.5, English and German; collects overflows | `test/widget/responsive_test.dart` |
| Visual | Screenshot renderer with real fonts (manual) | `tool/screenshots/` |

No test touches the network or uses real credentials.
