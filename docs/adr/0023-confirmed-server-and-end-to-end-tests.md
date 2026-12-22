# 0023 – Actions belong to the confirmed server; tests on real systems

**Status:** Accepted · **Date:** 2026-12 · Amends
[0014](0014-identity-bound-secrets-and-guarded-writes.md); amends the test
rule in `AGENTS.md`

## Context

Two independent reviews before the first public beta found that the guard
against a server switch started too late. An action was bound to the active
server when its confirmation was tapped, not when the dialog opened. If the
active server changed while a dialog was open, a confirmation that showed one
server could have acted on a guest with the same number on another.

Also, everything that changes a server had only been tested against the demo,
against simulated servers and in containers.

## Decision

1. **The server is fixed when the dialog opens.** Every changing action
   carries the ID of the server it was started for. The task runner refuses
   it when another server is active by then. Confirmations name the guest and
   the server.
2. **Changing the active server closes what lies on top**: dialogs, sheets
   and pages without an address of their own, in every tab.
3. **One way to open sheets** (`showAppSheet`). A test forbids others.
4. **A lost answer stays unknown** in all actions, not only in maintenance.
5. **Text from the clipboard is shown before it reaches a shell** when it has
   more than one line or control characters, whichever way it is pasted.
6. **Tests against a real Proxmox VE, but only a disposable one.**
   `tool/pve/disposable_pve.sh` installs Proxmox VE in a virtual machine for
   one CI run. It listens on 127.0.0.1 only; its passwords are random and
   vanish with it. The live tests refuse any other target. Real servers and
   real credentials stay forbidden in tests.
7. **The main flows run on Android emulators**, inside the app (demo data)
   and, for the shrunk release build, from the outside.

## Consequences

- Pages with an address stay open after a server switch and show the data of
  the new server.
- The end-to-end workflows are slow. They run only when their own files
  change. Before a release they must run on the commit to be released.
- An emulator does not replace a phone: Samsung's system, real biometrics,
  Wi-Fi and mobile networks remain manual tests.
