# 0016 – Release upgrades are prepared and guided, not executed

**Status:** Accepted · **Date:** 2026-12

## Context

A release upgrade (Debian 12 → 13, Ubuntu 22.04 → 24.04, Proxmox VE 8 → 9)
is a different kind of change than package updates:

- It changes package sources, removes packages and asks questions whose
  right answer depends on the system (database migration, changed
  configuration, services to restart).
- It cannot be undone. The way back is a restore.
- For containers, the node's `pve-container` must know the new release or
  the container does not start any more.
- We could run a real Ubuntu 22.04 → 24.04 upgrade in a disposable
  container. We could not validate Debian 12 → 13, a real Proxmox node or
  real guests in the development environment.

## Decision

1. **Detection and preparation are complete.** The assistant knows the next
   officially supported release (one step only), support periods, and checks:
   free space, pending updates, held or broken packages, a busy package
   manager, package sources and foreign packages, `pve-container` support,
   services with their own migration steps, the last backup with its result
   and verification, data that no backup contains, and snapshots.
2. **Blockers block.** With an open blocker the assistant does not go on. A
   warning needs an explicit confirmation.
3. **A backup comes first.** The assistant can create one and waits for the
   real end of the Proxmox task. If the task fails or its result is
   unknown, the assistant does not continue. A snapshot can be added and is
   called what it is: not a backup.
4. **The upgrade itself runs in a guided console.** The app types one
   documented command at a time into the terminal; the user reads it and
   presses Enter. Questions of the package manager are answered by the
   user. The app does not run the upgrade on its own.
5. **Proxmox nodes get a readiness check only:** the official checklist
   (`pve8to9 --full`), read and grouped by severity, plus the link to the
   official instructions.
6. **The end is checked, not assumed:** the app reads the release again and
   looks for broken packages, failed services and a needed restart.

## Consequences

- An unattended upgrade is not offered, although parts of it would work.
  Enabling it for a path requires: a validated run on real systems, a tested
  way back, and a new ADR.
- LXC consoles run under `dtach` on the node and survive a lost connection.
  SSH shells do not; the assistant asks to use `tmux` or `screen` there.
- Support dates and upgrade paths are data in the app
  (`core/maintenance/os_release.dart`) with a date. A release the app does
  not know is "unknown", never "unsupported".
