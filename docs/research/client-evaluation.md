# Evaluation of existing Proxmox mobile clients

*Date: December 2026. Basis for ADR 0001 (greenfield) and ADR 0002 (license).*

## Method

The candidates were evaluated by:

- reading source code where it was available
- reading license files, dependency manifests and the commit history
- checking the feature set against our goals

The goals:

- excellent mobile UX
- strong security defaults
- permissive licensing compatible with app stores
- long-term maintainability

Some upstream hosts (git.proxmox.com, F-Droid) were not reachable from the
build environment. In those cases public GitHub/GitLab mirrors and packaging
metadata were used. Version numbers refer to what those sources showed.

## Candidates

### 1. Official "Proxmox Virtual Environment" app (`pve_flutter_frontend`)

| Criterion | Finding |
|---|---|
| Technology | Flutter. BLoC with `rxdart`, `built_value`/`built_collection` code generation, `provider`. A shared `proxmox_dart_api_client` package. Console via `flutter_inappwebview` (embedded noVNC/xterm.js web pages). |
| License | **AGPL-3.0-or-later** (per `debian/copyright`) |
| Code quality | Works, but is dated in structure: very large widgets (e.g. `main_layout_slim.dart` ~1,230 lines), mixed UI and state logic, heavy codegen boilerplate. Very little automated test coverage (the inspected fork contains essentially a template test). |
| Security | Ticket auth plus API-token support in the API client, TFA. Certificate handling relies on the platform or user acceptance. |
| Maintainability | Maintained by Proxmox at a low cadence. The architecture (rxdart BLoC + built_value) adds friction for contributors. ~84 Dart files in the app. |
| Features | Broad: cluster/node/guest views, power actions, console (web view), tasks, storage, some config editing. |
| UX | Functional, desktop-like information density. Less optimized for one-handed use. |

**Verdict:** an excellent *protocol reference*: it shows endpoints, the TFA
flow and termproxy usage. It is not a code base to fork. AGPL would force
AGPL on the whole app, the architecture would need a rewrite to reach our UX
goals, and an embedded web view console contradicts the native-feel goal.

### 2. ServerBox (`lollipopkit/flutter_server_box`)

| Criterion | Finding |
|---|---|
| Technology | Flutter, very active (~9k★). Generic SSH server monitor. Proxmox support via a Rust FFI crate. |
| License | **AGPL-3.0** |
| Quality / maintenance | Active and polished, but a large, general-purpose scope (SSH, Docker, SFTP, …). |
| Relevance | Confirmed the termproxy WebSocket protocol (verified against PVE 9.x). Not Proxmox-first; the UX is centered on SSH servers. |

**Verdict:** useful confirmation of the console protocol. Out of scope and
AGPL, so no reuse.

### 3. ProxDroid (`gitlab.com/jonasled_/proxdroid`)

Native Java, **GPL-3.0-or-later**, last activity around 2023. Small feature
set, dated UI.

**Verdict:** unmaintained. No reuse.

### 4. Community Flutter forks (`liamcottle/pve_flutter_frontend`, `pve-flutter-zh`, …)

These are forks of the official app (2022 and later), under the same AGPL
license. They were helpful to see which dependencies current upstream uses.

**Verdict:** same constraints as the official app.

### 5. Opaque / remote-desktop-clients (`iiordanov`)

A SPICE/VNC client with Proxmox integration. **GPL-3.0**.

**Verdict:** a possible *external* app for graphical VM consoles via intents
later. No code reuse.

### 6. Smaller projects

| Project | Notes |
|---|---|
| `Canary233/PVE_Manager` | Flutter, MIT, very early (a handful of stars) |
| `peiralabs/peira` | Apache-2.0, early stage |
| `CrashxZ/pve-pocket` | Java, GPL-3.0 |

**Verdict:** too early or too small to build on. The licenses would allow
reuse, but there is nothing substantial to reuse.

### 7. Proprietary iOS apps (ProxMate, ProxMobo, Proxly, …)

These are closed source. They were reviewed only as UX inspiration: a quick
server switcher, prominent status, big action buttons.

## Reusable building blocks (permissive packages)

| Need | Choice | License |
|---|---|---|
| Terminal emulator | `xterm` 4.x (pure Dart, renders natively) | MIT |
| State management | `flutter_riverpod` 3 | MIT |
| Routing | `go_router` | BSD-3 |
| Secure storage | `flutter_secure_storage` | BSD-3 |
| Biometrics | `local_auth` | BSD-3 |
| Icons | `lucide_icons_flutter` | ISC/MIT |
| HTTP | `http` + `dart:io` `HttpClient` (for pinning) | BSD-3 |

## Decision

Build a **greenfield Flutter app** with a small, pure-Dart API client of our
own, under **Apache-2.0**. Existing AGPL/GPL clients are used strictly as
protocol and UX references, and no code is copied. See ADR 0001 and ADR 0002.
