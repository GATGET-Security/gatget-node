# 0003 – Riverpod 3 without codegen, go_router with five tabs

**Status:** Accepted · **Date:** 2026-12

## Context

The app needs:

- async data with periodic refresh
- a connection state machine
- per-entity providers (guest by VMID)
- easy overriding in tests

Navigation needs persistent tab stacks and deep links, e.g. into the
terminal with a target.

## Decision

- **flutter_riverpod 3**, using `Notifier` / `FutureProvider.autoDispose.family` *without* code generation. This keeps the build simple and approachable for contributors.
- `ProviderScope(retry: null)`: no automatic retries.
- **go_router** with `StatefulShellRoute.indexedStack` and five branches: Overview, Instances, Terminal, Storage, Settings.
  - Onboarding and add-server routes sit outside the shell.
  - A redirect sends users without servers to the welcome page.

## Consequences

- No `build_runner` step, so fast iteration.
- Slightly more verbose provider declarations than with codegen.
- Tab state (scroll position, open terminal sessions) survives tab switches.
