# Architecture

## Layers

```
┌──────────────────────────── features/ (screens) ────────────────────────────┐
│ dashboard · instances · maintenance · backups · tasks · terminal · storage … │
└───────────────▲──────────────────────────────────────────▲──────────────────┘
                │ watch providers                          │ shared widgets
┌───────────────┴───────────── app/ ──────────────┐  ┌──────┴───── ui/ ──────────┐
│ providers.dart: settings, servers, session      │  │ theme · format · labels   │
│ data_providers.dart: overview, guests, tasks …  │  │ cards · metrics · status  │
│ maintenance · alerts · network_watch · ssh      │  │ validation · haptics      │
│ router.dart (go_router) · shell.dart (tabs)     │  └───────────────────────────┘
└───────────────▲─────────────────────────────────┘
                │ ProxmoxRepository (interface)
┌───────────────┴───────────── data/ ─────────────────────────────────────────┐
│ live/LiveProxmoxRepository ── ProxmoxClient     demo/DemoProxmoxRepository  │
│ live/TermProxySession (WebSocket)               demo/DemoShellSession       │
│ ssh/SshTerminalSession, SshExec (dartssh2) · ssh/SshHost (no secrets)       │
│ maintenance/MaintenanceBackend: live (SSH, pct exec, guest agent) + demo    │
│ docker/DockerBackend: over the same ways + demo                             │
│ files/ SFTP, SMB, WebDAV, folders of the phone, pickers + demo              │
│ sync/ pairs, history, Android's clock                                       │
│ storage/ (KeyValueStore, SecretStore) · servers/ServerProfile · settings/   │
│ connection/ServerConnector (creates clients/repositories; fake in tests)    │
└───────────────▲─────────────────────────────────────────────────────────────┘
                │
┌───────────────┴──────── core/proxmox/ (pure Dart, no Flutter) ──────────────┐
│ ProxmoxClient · endpoint · credentials · errors · tls (pinning) · termproxy │
│ transport (ResettableHttpClient)                                            │
│ models: resources, node, guest, tasks, storage, provisioning, specs         │
├──────────────────────── core/maintenance/ (pure Dart) ──────────────────────┤
│ scripts · marker protocol · plan parsers · job state · OS support data ·    │
│ upgrade readiness rules (knows neither SSH nor the API nor the UI)          │
├────────────────────────── core/docker/ (pure Dart) ─────────────────────────┤
│ scripts and models for containers, Compose projects, plans of updates       │
├────────────────────────── core/files/ (pure Dart) ──────────────────────────┤
│ paths, text files, safe saving, deleting, copying (knows no SSH)            │
├──────────── core/sync/ · core/smb/ · core/webdav/ (pure Dart) ──────────────┤
│ compare, plan and synchronise two folders · SMB 2.1–3.1.1 · WebDAV          │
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

## Main views

`app/router.dart`, `app/shell.dart`, `ui/widgets/area_page.dart`; reasons:
[ADR 0037](adr/0037-main-views-with-halves.md).

| Main view | Route | Content |
|---|---|---|
| Overview | `/dashboard` | connection, alerts, four cards the user arranges (`DashboardLayout`) |
| Systems | `/instances` | nodes (`/instances/node/:node`) and instances |
| Maintenance | `/maintenance?tab=updates\|backups` | `MaintenanceArea` |
| Terminal | `/terminal` | sessions and SSH hosts |
| Data | `/files?tab=files\|sync\|storage` | `DataArea`; open folders lie on top (`/files/:host`) |

- **`AreaPage`** holds heading, bar and both halves. Both are kept alive; the hidden one is
  under a muted `TickerMode`, which also pauses its providers.
- **Links to a half** use `context.openArea(Routes.backups)`: it marks each call as a new wish, so the same
  link works twice and closes pages on top that have no address of their own.
- **A tap on the open main view** first closes what lies on top. At its root, Maintenance and Data change to
  the other half (`areaSwitchProvider`); no address changes, so nothing is opened or closed.
- **Cards of the overview** are moved by press and hold, in a `SliverReorderableList` below the alerts, or in
  "Customise". Both save through `DashboardLayout`.

## Data flow and refresh

- Screens watch `FutureProvider.autoDispose` providers, e.g. `overviewProvider` and `guestDetailsProvider(vmid)`.
- `autoRefresh(ref, factor:)` re-invalidates providers every *n* × factor seconds (*n* is a user setting), only while they are being watched. While the app is in the background (`appForegroundProvider`, kept by `NetworkWatcher`), a due refresh waits and runs once on return.

  | Data | Factor | Provider |
  |---|---|---|
  | Overview, guest status, live RRD | 1 | `overviewProvider`, `guestDetailsProvider` |
  | Task lists | 3 | `recentTasksProvider`, `nodeTasksProvider` |
  | Node RRD | 6 | `nodeRrdProvider` |
  | Backup overview, storage, SMART | 12 | `backupOverviewProvider`, `storageOverviewProvider` (temperatures cached 10 min in the live repository) |
  | Network interfaces | 60 | `nodeNetworkProvider` |
  | Package updates | 120 | `aptUpdatesProvider` |

- Cluster-wide data is fetched once: `backupOverviewProvider` serves the backup screen, the instance list and the dashboard alerts. After an action, `invalidateBackups` and the task runner refresh only the affected providers.
- `AsyncView` keeps showing the last data during reloads and errors, and adds a `StaleBanner` instead of blanking the screen.
- `ProviderScope(retry: null)`: errors are shown with an explicit *Try again*. The app never hammers an unreachable server with automatic retries.
- **Every write is a tracked Proxmox task** (`features/tasks/task_runner.dart`, `runTask`):
  - The repository call returns a UPID (or `null` for synchronous config changes).
  - `runTask` polls the task until Proxmox reports its exit status, shows progress with the live task log, and only then reports success. A failed task shows the Proxmox error with the log.
  - It keeps a "pending" marker on the guest, gives haptic feedback, and invalidates the affected providers.
  - Before an action, screens check the effective privileges (`permissionsProvider`, `GET /access/permissions`). `Access` is `granted`, `denied` or `unknown`: an unknown privilege (permissions not loaded) never shows as granted; the user is told the server will decide.
  - Destructive actions (delete, rollback, restore, prune, node power) use `showConfirmSheet` with the **target** (server, node, guest) shown and, for the worst ones, a typed confirmation (VMID, node name, archive count).
  - **Frozen parameters:** what the user confirmed is copied before any `await`. `runTask(serverId:, actionKey:)` refuses to run when the active server changed since the confirmation, and drops a second start of the same action while the first is in flight.
  - Writes re-check the current server state first: delete refuses a protected archive, prune re-simulates and aborts if the set to delete changed, notes reload the config digest.
- **Task outcomes** (`TaskOutcome`): `ok`, `warnings` (`WARNINGS: n`), `failed` and `unknown` (no exit status yet or an unreadable one). Only `ok` and `warnings` count as succeeded.
- **Wizards** (`features/provisioning/`) load nodes, storages (filtered by content type), bridges, templates and ISOs from the server, propose the next free VMID and safe defaults (unprivileged containers, VirtIO, `qemu-guest-agent`), and validate every field with the pure functions in `core/proxmox/models/specs.dart`.
- **Config edits** send only the changed keys together with the config `digest`, so a concurrent change on the server is rejected instead of overwritten.

## Backup management

`features/backups/`, route `/maintenance?tab=backups`. `backupOverview()` collects in
one pass: backup jobs (`/cluster/backup`, flagged unreadable on 403),
`/cluster/backup-info/not-backed-up`, recent `vzdump` tasks, every node's
time zone (`/nodes/{node}/time`) and the backup content of every backup
storage (shared storages once, unreadable ones flagged).

- **Schedules** (`core/proxmox/models/schedule.dart`): a subset of systemd calendar events (weekdays, lists, ranges, `/` repetition, `daily`/`hourly`/`minutely`). Next and previous runs are computed in the job node's time zone offset. Anything outside the subset is shown verbatim, and its last run stays unknown.
- **Last run of a job:** a `vzdump` task within ±10 min of a scheduled time on a node the job runs on. If another enabled job could have produced the same task, the result is *unknown* rather than guessed.
- **Guest status** (`guestBackupStatuses`, also the source of the dashboard's overdue alert): failed (newest task failed after the newest archive) → not covered → no archive (only if every storage was readable) → overdue (older than `max(1.5 × usual gap, gap + 6 h)`, usual gap = median of up to six gaps) → unknown (coverage unclear, e.g. pool jobs) → ok.
- **Archives** distinguish *present*, *verified* (PBS `verification.state = ok`), *verification failed*, *not verified* and *not supported* (local storages). Protected archives cannot be deleted from the app.
- **Space:** a target ≥ 85 % (warning) or ≥ 95 % (critical) is flagged; for non-PBS targets also when the newest archives of the job's guests would not fit again.
- **Writes:** job create/update/enable (Sys.Modify), run now (`POST /nodes/{node}/vzdump` with the job's parameters, on the job's node or every online node), delete/protect an archive, prune. Prune always shows Proxmox's own simulation first (`GET …/prunebackups`) and deletes only after a typed confirmation and a fresh simulation that still matches. Nothing is deleted or restored automatically.

## Maintenance

`features/maintenance/`, route `/maintenance?tab=updates`, half of the third main view. Reasons:
[ADR 0015](adr/0015-maintenance-engine.md),
[0019](adr/0019-root-session-channel.md), [0020](adr/0020-restarts.md),
[0021](adr/0021-maintenance-as-main-view.md), [0022](adr/0022-consent-before-force.md) and
[0016](adr/0016-guided-release-upgrades.md); what needs which rights:
[research/update-management.md](research/update-management.md).

```
 screens ── maintenance_providers ── MaintenanceBackend ─┬─ SSH ───────────── node, SSH host, VM
            (stored reports, jobs)   (live | demo)       ├─ root session ──── node without SSH host
                                                         ├─ … + pct exec ──── container
                                                         ├─ guest agent ───── VM without SSH host
                                                         └─ API (read-only) ─ node without either
        restart_providers ──────── ProxmoxRepository (node, VM, container) | MaintenanceBackend (SSH host)
```

- **Ways to a node:** an assigned SSH host, else the root shell Proxmox opens for `root@pam` (`data/live/console_exec.dart`, protocol in `core/maintenance/console_protocol.dart`). Both are an `SshExec`, so engine, identity proof and jobs are the same. `rootSessionProvider` holds an extra `root@pam` sign-in in memory only.
- **Setup when needed:** `ensureAccess` (`features/maintenance/access_setup.dart`) runs when a check or installation needs more than there is. It offers the root sign-in, SSH hosts that seem to match (`app/ssh_suggestions.dart`; a match is only a suggestion, the machine still has to prove itself), a prefilled new SSH host, and the guided console.
- **Restart:** `confirmAndRestart` (`features/maintenance/restart_flow.dart`) is the only entry point for all restarts. `RestartController` reads the situation fresh (`RestartPreflight`), sends one request and follows the system until its uptime or boot id proves the restart. Phases: `RestartPhase`. A container that does not shut down stays in `stopping` (`RestartProgress.hangs`) until the user keeps waiting, withdraws or forces it.
- **Badge and summary:** `SystemState.needsAttention` is the one definition. `maintenanceBadgeProvider` reads stored results and `lastSeenProvider`, which `overviewProvider` and `aptUpdatesProvider` fill; it never loads anything.

- **Target** (`data/maintenance/target.dart`): node, container, VM or SSH host. Its key is stored per server profile, so a result or job never shows up under another server.
- **Check:** script → `SystemReport` (OS, package manager, plan with digest, held and broken packages, restart need (`RebootNeed` → needed, recommended, none, unknown), stale services, free space, identity digest). Reports are stored with their time; the overview only reads the store.
- **Install:** plan shown → confirmation → job id stored → start script with identity and plan digest → detached job → `JobStatus` by polling (2.5 s, only while the page is watched and the app is visible). Open jobs are looked up whenever a maintenance page is shown.
- **Results** (`JobResult`): succeeded, failed (with a known cause where the output gives one), plan changed, wrong system, interrupted, not started and unknown. Only an end marker written by the job itself counts as success.
- **Several systems:** a guided run goes through the selected systems one after the other, asks for each plan and stops at the first problem.
- **Release upgrades:** `upgrade_providers.dart` collects facts from the system, the node and the backup overview; `assessUpgrade` (pure) turns them into checks with the levels ok, info, warning and blocker. The console guide bar (`features/terminal/console_guide.dart`) types one step at a time.
- **Areas** (`areas.dart`): system upgrades (from stored reports), node certificates, container templates and the update history. They open the same pages as nodes and instances do.

## Docker

`core/docker/`, `data/docker/`, `app/docker_providers.dart`,
`features/docker/`. Reasons: [ADR 0028](adr/0028-docker.md).

- **Ways:** `LiveDockerBackend` gets a `ScriptRunner` from `LiveMaintenanceBackend.runner`, so finding and proving a system is the same code.
- **Look:** script → `DockerInventory`, kept in memory only (`dockerProvider`). Numbers (`DockerSummary`) are stored with the records and feed `SystemState`, badge and overview.
- **Update or go back:** `changeDockerUnit` (`docker_flow.dart`) is the only way in: `DockerPlan` → confirmation → `startDocker` → the same detached job, `JobStatus` and `JobPage` as for packages (`JobKind`).
- **Start, stop, restart:** `DockerController.act`, sent once, refused while a job is open; the state is read again whatever the answer was.

## Files

`core/files/`, `data/files/`, `app/file_*.dart`, `features/files/`. Reasons:
[ADR 0029](adr/0029-files-over-sftp.md), [ADR 0031](adr/0031-write-into-existing-files.md)
[ADR 0032](adr/0032-files-as-main-view.md),
[ADR 0034](adr/0034-files-across-systems.md)
[ADR 0035](adr/0035-compact-file-pages.md)
and [ADR 0036](adr/0036-container-files-through-the-node.md).

- **`RemoteFs`** is the small set of steps every place offers ([ADR 0040](adr/0040-one-file-manager-for-all-kinds-of-storage.md)); `SftpFs`, `SmbFs`, `WebDavFs`, `DeviceFs` and `DemoFiles` implement it. `FileTraits` says what a place cannot do. Those that only take whole files are a `WholeFileFs`. All rules (no overwriting unasked, counting before deleting, writing into existing files with a way back, resuming) are in `FileOperations` above it, so the demo and the tests go through the same ones.
- **Connections:** `FileConnections` keeps one per host while a page or transfer holds it, and closes it 45 s later. They end with a switch of the server or the removal of the host.
- **Shares:** a `FileHost` is an `SshHost` or a `ShareHost` (SMB, WebDAV, folder of the phone). `shareHostsProvider` keeps them, `shareOpenersProvider` opens them, `LiveShareSetup` finds, settles and diagnoses them for `share_page.dart`. A new kind is a class and an entry in `shareOpenersProvider`.
- **SMB** ([ADR 0045](adr/0045-own-smb-client.md)): `SmbClient` over an `SmbTransport`, in the app an isolate of its own. **WebDAV** ([ADR 0046](adr/0046-own-webdav-client.md)): `WebDavClient` on the TLS rules of the Proxmox client; `WebDavFinder` and `NextcloudLogin` for setting up.
- **Finding them** ([ADR 0047](adr/0047-finding-shares-on-known-systems.md)): `shareDiscoveryProvider(kind)` takes the running systems and their addresses from Proxmox, `ShareFinder` asks there: `SocketTransport.greet` for SMB, `WebDavScout` for clouds. Neither signs in.
- **Folder of the phone** ([ADR 0041](adr/0041-folders-of-the-phone.md)): `DeviceFs` → `FolderBridge.kt`.
- **Places:** `/files` is the first page of the tab (`FilesHomePage`), `/files/:host` the files of a host in it, `/host-files/:host` the same page above the tabs, opened from a system or the terminal.
- **First page:** `recentFilesProvider` (host, path and time, nothing else), `fileFavoritesProvider(hostId)`, `filePlacesProvider(hostId)` (which well-known directories exist) and `fileTransfersProvider`. `SystemList` puts systems and SSH hosts together from `knownSystemsProvider` and `systemHostsProvider`; `fileHomeProvider` keeps what is pinned and unfolded. It opens no connection. `SshHostList` is shared with the terminal.
- **System → SSH host:** `fileHostProvider(target.key)`: `MaintenanceRecords.fileLinks`, otherwise the host of maintenance. Only a proposal: `FileLinks.check` decides each time before the files open. A host proves itself (`verifyHost`), or the user has confirmed it for the same system (`EditableConfig.identityMarks`, node certificate) and host key. Maintenance and Docker never read `fileLinks`.
- **Containers through their node:** `containerFilesProvider(serverId)` holds whether it is switched on and which containers were opened (id, marks). `containerHostsProvider` turns them into `SshHost.container` places, `fileHostsProvider` is both kinds together; terminal and maintenance only know `sshHostsProvider`. `SshConnector._openContainer` signs in to the node, lets it prove itself on that connection, and starts the command of `ContainerCommand`; `SftpFs` then speaks SFTP over its pipes and sends a sign of life every 25 seconds. `openContainer` in `features/files/container_access.dart` is the only way in for a screen.
- **Questions:** `CriticalPath` and `FileOperations.concernsOf` say what a path is part of (system, mounted storage), `features/files/careful.dart` asks.
- **Diagnosis:** `diagnoseSsh` is a stream of steps; `buildSshServerScript` looks from inside, through the update access.
- **Browser:** `fileBrowserProvider((host, tab))` holds path, list, filter and selection; `run` executes an operation and never repeats one.
- **Tabs:** `fileTabsProvider` holds which host and directory each tab shows and which one is beside the other from 720 dp on. Tabs own no connection. `FileTabsPage` hands the row of tabs and the first menu entries to `FilePane`, so bar and menu are the same with one tab and with many; with two panes it shows them once, above both.
- **Clipboard:** `fileClipboardProvider` is one for all tabs and remembers the host with its address and host key. It empties when the host leads elsewhere.
- **Transfers:** `fileTransfersProvider` works through a queue, independent of pages. A `_Job` knows whether and where it can go on, and is written down for the time after a restart ([ADR 0043](adr/0043-transfers-that-survive-the-app.md)). Copies to another system use `TreeCopy`: list everything, build under a hidden name (`NewTree`), read back, then rename.
- **Archives, analysis, trash:** `ArchiveReader`, `ArchiveExtraction`, `ArchiveCreation`, `DiskUsage` and `Trash` in the core, all on `RemoteFs`. `Mount` reads `/proc/self/mounts` to stay on one file system.
- **Setting up SSH:** `sshSuggestionsProvider` collects names and addresses Proxmox knows; `add_connection.dart` is the wizard for terminal and files. `SshObstacle` says why a connection failed.
- **Phone:** `DeviceFiles` → `FilesBridge.kt`, Android's pickers and content URIs only.
- **Screens** call `FileActions`, where every question is asked.

## Synchronisation

`core/sync/`, `data/sync/`, `app/sync_*.dart`, `features/sync/`. Reasons:
[ADR 0042](adr/0042-folder-synchronisation.md).

```
SyncTree (both sides) + SyncState (what was the same last time) + SyncRules
   └─▶ SyncPlan (items, trouble, alarms; only reads) ─▶ SyncEngine.run ─▶ SyncReport
```

- **`SyncRunner`** opens both sides, compares, runs and writes the history; at most one run at a time in the whole
  app. `SyncController` starts it for a screen and while the app is open.
- **By schedule:** `SyncBridge.kt` plans jobs, `SyncJobService.kt` starts an engine without a screen that runs
  `syncInBackground` → `runScheduledSync`. It has no prompter: whatever needs an answer is left.

## Without a Proxmox server

`noServerProvider` ([ADR 0044](adr/0044-without-a-proxmox-server.md)) lets `features/standalone/` take the place of
the views that need one. Routes and tabs stay the same.

## Node page

`features/nodes/node_page.dart`, reached from the node cards of the systems (`features/instances/node_card.dart`).
It shows only what the API reports: status (CPU, RAM, swap, load, uptime,
kernel, PVE version, CPU model), node RRD, interfaces with bridges, VLANs and
addresses (read-only; the interface the app is connected through is marked),
disks with SMART and ZFS, the update state (opens Maintenance), package sources,
recent tasks, and reboot/shutdown. Power actions need Sys.PowerMgmt, show the
node and the running guests, and require typing the node name.

## Dashboard alerts

`computeAlerts` (`app/alerts.dart`) is a pure function over the overview,
recent tasks, storage data and the backup overview. Rules:

| Alert | Rule |
|---|---|
| Connection | the last refresh failed; shows the time of the last good data |
| Node offline | a cluster node reports `offline` |
| Storage full | ≥ 85 % warning, ≥ 95 % critical; shared storages counted once |
| Backup failed | a `vzdump` task failed in the last 7 days and no later successful backup of the same guest on the same node exists; multi-guest failures stay listed until they leave the window |
| Backup overdue | `guestBackupStatuses` reports *overdue* (see Backup management); guests without history are not flagged |
| Disk | SMART failed or ≥ 90 % rated life used (critical); ≥ 80 % used or ≥ 70 °C (warning) |
| ZFS | `DEGRADED` (warning); `FAULTED`, `UNAVAIL`, `REMOVED`, `OFFLINE` (critical) |

**SSD wear.** PVE's `disks/list` reports `wearout` as the *remaining* life in
percent (NVMe: `100 − Percentage Used`). The app converts it to *used* life
once, in the model. Missing or unparsable values stay unknown and never
raise an alert. The Proxmox API exposes no CPU temperature, so the app does
not show one; network throughput comes from the node RRD (`netin`/`netout`).

## Security

- **TLS (`core/proxmox/tls.dart`):**
  - `PinnedHttpClientFactory` creates `dart:io` HttpClients for REST and the terminal WebSocket.
  - A profile **with a pin** uses a `SecurityContext` without trusted roots, so every handshake reaches `badCertificateCallback`, which accepts the certificate *only* if its SHA-256 matches the pin and the host matches. A session-resumed or CA-valid certificate can no longer skip the pin check.
  - A profile **without a pin** uses the system trust store and normal validation.
  - `SocketCertificateProbe` fetches the certificate for review without sending any data.
- **Secrets:** `SecretStore` (Keystore/Keychain). `ServerProfile` contains no secrets. `BoundSecrets` stores each secret as `gnb1:<binding>:<secret>`, where the binding is derived from host, port, user/token and auth method (SSH: host, port, user, auth method). A secret whose binding no longer matches the profile is never sent and is purged on connect. Editing a profile carries the secret over only when the identity is unchanged.
- **Demo isolation:** demo mode uses its own SSH host list and never reads real profiles, pins or secrets.
- **Recents:** Android 13+ shows no app screenshot in the task switcher (`setRecentsScreenshotEnabled(false)`); older versions use `FLAG_SECURE` while the app lock is on. With the app lock on, the UI is also covered while inactive.
- **Tickets:** renewed after 60 minutes, before the 2-hour expiry. The CSRF token is sent on writes only.
- **App lock:** `AppLockGate` sits above the navigator and listens to lifecycle events. It re-locks after the configured grace period.

Details and threat model: [ADR 0005](adr/0005-tls-pinning-and-secrets.md).

## Terminal

- `TerminalSessionsController` keeps xterm `Terminal` buffers and sessions alive across tab switches. It closes them all when the server changes. Several tabs can point at the same target.
- **Output buffering:** session output goes through `TerminalOutput`, a single-subscription stream that buffers everything received before the terminal view listens. Broadcast streams dropped early output (the login prompt) before.
- **Live sessions (termproxy):**
  1. `POST …/termproxy` returns a port and ticket.
  2. The app opens a WebSocket `…/vncwebsocket` (subprotocol `binary`).
  3. It sends `user:ticket\n`. The session counts as connected only when the first frame starts with `OK`; anything else closes it as an authentication failure.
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

## Remote access

`RemoteAccessController` (`app/remote_access.dart`, ADR 0024) decides how the
active server is reached, for servers with a VPN profile:

```
direct (local, internet) ─▶ other VPN ─▶ own tunnel ─▶ blocked / unreachable, with the reason
```

- `core/vpn/`: configuration, parser, networks, keys, archives. Pure Dart.
- `data/vpn/`: `VpnPlatform` (seam to Android, later iOS) and the profile store. Keys only in `SecretStore`.
- `android/…/vpn/`: `TunnelHost` (one tunnel per process), `Networks`, `DirectProbe`, `VpnBridge`, `QrScanActivity`.
- Sessions call `prepare()` before they sign in; it throws `ServerPathException` when there is no way. `route` changes when connections have to be made anew; `NetworkWatcher` then drops the pool.

## VM consoles

`core/vnc/` (ADR 0025) is a small RFB client. `vmConsole()` of the repository
opens it over the pinned connection; `features/vm_console/` draws the picture
and sends touches and keys.

## Diagnostics and updates

- **Diagnostics log** (`data/diagnostics/`, `app/diagnostics.dart`):
  - `DiagnosticsLog` keeps the newest 300 events in the key-value store.
  - `diagnosticsRecorderProvider` records state changes of the session, the network and the terminal tabs. Tabs get anonymous labels such as "lxc console #2".
  - `installErrorHooks` adds uncaught Flutter and platform errors, with up to five app stack frames.
  - Errors are recorded with `describeError()`: the error type plus explicitly allowed technical fields (HTTP status, OS error number, timeout, pinned/self-signed, SSH failure kind). Free-form messages, which can carry server replies, names or shell output, are never stored.
  - Every remaining message also goes through `sanitize()`, which removes secrets, URLs, addresses, user IDs, UUIDs, random strings and host names, then every server, node, guest and SSH host name the app knows.
  - Terminal content never reaches the log.
- **Update check** (`data/updates/`, `app/updates.dart`, ADR 0011 and 0030):
  - `UpdateService` makes anonymous GitHub requests with a host allow-list checked on every redirect, a size limit and streaming SHA-256.
  - `newestFor()` picks the release: pre-releases only for an installed beta.
  - `verifyApk()` is pure logic. It checks the checksum, app ID, versionCode and signer, or a v3 lineage.
  - `PlatformBridge` (method channel `dev.gatget.node/platform`, `MainActivity.kt`) reads package facts, hands the APK to the system installer through a `FileProvider`, and opens the share sheet.
- **Silent LXC consoles** (`core/proxmox/console_diagnosis.dart`, `features/terminal/quiet_console.dart`):
  - A confirmed session without visible output for 4 s gets a hint that is not an error.
  - The hint lists causes derived from the container's console settings and offers to send Enter. Nothing is sent automatically.
  - termproxy attaches to an existing console and does not replay a login prompt printed before the attach.

## Localization

- ARB files live in `lib/l10n/`, one per language (ADR 0017): English (template), German, Spanish, French, Indonesian, Brazilian Portuguese, Russian and simplified Chinese.
- `AppSettings.supportedLanguages` lists the choices; without a choice the app follows the system and falls back to English.
- `flutter gen-l10n` writes `lib/l10n/generated/`. The generated files are committed, and CI checks them for drift.
- `test/l10n/translations_test.dart` checks keys, placeholders and plural categories of every language.
- Labels for Proxmox concepts (task types, OS types, storage types) live in `ui/labels.dart`.

## Testing strategy

| Level | What | Where |
|---|---|---|
| Unit | API client with `MockClient` (auth, TFA, renewal, errors, cert mismatch), models, endpoint parsing, TLS helpers | `test/core/` |
| Unit | Maintenance engine: script rules, plan parsers, job states, support data, readiness; live backend with a fake SSH connection | `test/core/maintenance/`, `test/data/` |
| Unit | Demo repository behavior, management operations, alerts, SSH host keys, terminal reconnect and quiet consoles, network detection, diagnostics sanitizer and log, release parsing and APK verification, history series | `test/data/`, `test/app/`, `test/features/` |
| Widget | Full app in demo mode: onboarding, all tabs, German/dark, app lock, back navigation, wizards, management flows, terminal/SSH, dashboard history, diagnostics, updates (fake GitHub and fake Android) | `test/widget/` |
| Layout | Every main view, wizard and maintenance page at 320/360/393 dp, text ×1.0–1.5, in all languages; collects overflows | `test/widget/*responsive*`, `*layout*` |
| Flows | What a person does, from the first start to a node restart: as widget tests on a small phone with large text, and on Android emulators | `integration_test/`, `test/e2e/` |
| Release build | The shrunk APK used from the outside: touch, back key, rotation, killed process, device PIN | `tool/emulator/smoke.py` |
| Real Proxmox VE | The live code against a disposable installation | `tool/pve/` |
| Real Docker | The Docker scripts against disposable daemons with a registry of their own | `tool/docker/` |
| Real SSH servers | The file manager against disposable OpenSSH and Dropbear servers | `tool/sftp/` |
| Real shares and clouds | SMB, WebDAV and copies between systems against disposable Samba, Nextcloud, Apache, nginx, rclone and SFTPGo | `tool/smb/`, `tool/webdav/`, `tool/shares/` |
| Scripts | The real scripts in disposable containers with apt, dnf and an SSH server (manual) | `tool/maintenance/` |
| Visual | Screenshot renderer with real fonts (manual) | `tool/screenshots/` |

`flutter test` touches no network. No test uses real credentials. Details, and
what is simulated: [testing.md](testing.md).
