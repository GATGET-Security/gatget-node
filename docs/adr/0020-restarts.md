# 0020 – Restarts: need, confirmation and proof

**Status:** Accepted · **Date:** 2026-12

## Context

The app showed "restart needed" but offered no way to act on it. The hint
itself mixed up three things: a system that says so, a kernel that is merely
installed, and a check that could not tell. The last one was stored as "no".

## Decision

1. **Four answers instead of yes and no.**

   | Shown | When |
   |---|---|
   | needed | the system says so itself (`/run/reboot-required`), or a newer kernel is installed that it would start next |
   | recommended | programs still use replaced files; or the Proxmox API lists a newer kernel, without saying whether it will be started |
   | not needed | everything above was checked and nothing found |
   | unknown | something could not be checked, or the system started after the check |

   A pinned older kernel does not count as a needed restart. Results stored by
   0.4 as "no" are read as "unknown".
2. **Proxmox restarts what it manages.** Node, VM and container go through
   the API (`reboot`), also if an SSH host is assigned. Only hosts outside
   Proxmox get a script: it proves the system and the boot it was confirmed
   for, refuses while packages are installed, and asks for a normal restart.
   The app never forces one, and never restarts by itself. One exception is
   out of its hands: when a container has not shut down in time, Proxmox
   switches it off for a reboot. The app asks for 10 minutes instead of the
   short default and says so in the dialog.
3. **One sheet for all.** It checks rights, running guests by name, guests
   that will not start again, high availability, cluster majority, locks,
   running tasks and package managers. What could not be read is named.
   - Never possible: while an update runs on it or in a guest on it, while
     a package manager works, while Proxmox holds a lock, without the right,
     during another restart.
   - Only with an extra switch: running backups, migrations and other tasks,
     or a program on a node that asks not to shut down. On an SSH host such a
     program always prevents it: the script takes no consent.
   - Restarting a node also needs its name typed in.
   - A check older than a minute is repeated. If something new came up, the
     user confirms again.
4. **Sent once, proven afterwards.** A lost connection is expected and says
   nothing. The app reports "restarted" only when the uptime (SSH hosts: the
   boot id) shows a start after the request; "running" or an uptime of zero
   prove nothing. A request without an answer – including an error of a
   gateway in between – is never repeated; if the system simply keeps
   running, the app says so. A guest that shut down and stays off is named as
   such. Nothing is concluded while the app is in the background and nobody
   looks.
5. **Afterwards the stored result is renewed** without refreshing package
   lists, so the hint disappears when the need is gone.

## Consequences

- While a restart is under way, the app starts no update on the same system,
  its node or its guests.
- Without `Sys.Audit` Proxmox lists only the user's own tasks. The sheet says
  so instead of "nothing is running".
- The majority is judged by the visible nodes. A QDevice is not visible.
- The detection of a pinned kernel relies on file names of
  `proxmox-boot-tool` that still have to be confirmed on a real node.
