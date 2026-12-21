# 0018 – Hardening of the maintenance engine

**Status:** Accepted · **Date:** 2026-12 · **Amends:** 0015

## Context

An independent review of the engine described in ADR 0015, before 0.4.0
reached anyone, found cases in which it did not keep its own promises. Each
one was reproduced in a disposable container or a test before it was fixed.

## Decision

ADR 0015 stays valid with these changes:

1. **A check cannot install, whatever the system is set to.** With
   `APT::Get::Assume-Yes "true"` in its configuration, `apt-get
   --assume-no` installs. Checks therefore only simulate, refresh and
   query; sizes come from the package index. A test allows no other
   `apt-get` call in reading scripts.
2. **A node is proven by `pve-ssl.pem` and its host name.** Proxmox makes
   this certificate for each node. A custom one (`pveproxy-ssl.pem`) may be
   a wildcard shared by all nodes and proves nothing.
3. **The plan is compared after waiting, on a copy.** The job first waits
   until no package manager is running, then copies the package lists and
   uses this copy both for the comparison and for the installation. A
   refresh in between cannot bring in packages nobody confirmed. While a
   job is open, the app does not refresh the lists itself.
4. **dnf: listed by the app, installed in the console.** `dnf check-update`
   is not the transaction: new dependencies, replaced packages and new
   signing keys only show up in `dnf upgrade`, and `-y` would accept them
   all. A failed query is an error, not "up to date".
5. **State lives in `/var/lib/gatget-node`,** not below `/var/log`, where
   log services may write on some systems. It must be a real directory owned
   by root. Starting is serialised with a lock of its own, and nothing
   starts if the state cannot be written completely.
6. **Proxmox products are recognised on every way** (also PBS and PMG, also
   a node added as a plain SSH host): always `dist-upgrade`, never the
   Debian upgrade assistant.
7. **More honest outcomes.**
   - A guest agent that does not answer the start in time: *unknown*.
   - A job the system had confirmed but no longer knows: *could not be
     determined*, not "never started".
   - An answer from another machine than the one the job was started on is
     ignored.
   - The user can stop looking for an outcome. That changes nothing on the
     system, which still refuses a second job while the first one runs.
8. **Text from managed systems is limited** before it is stored.

## Consequences

- Fedora and RHEL-like systems need one more step (the console), with the
  full transaction in front of the user.
- A node whose host name differs from its node name is refused. Proxmox
  itself requires both to be equal.
- The copy of the package lists uses hard links where possible, so it takes
  next to no space. It is removed when the job ends.
- Without `flock` (part of util-linux and BusyBox) the app starts nothing.
