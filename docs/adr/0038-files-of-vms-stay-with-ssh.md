# ADR 0038: Files of VMs stay with SSH

**Status:** accepted · 2026-12-26

## Context

Containers open through their node (ADR 0036). For a VM the only comparable way is the
QEMU guest agent. It was tried with a disposable VM on real Proxmox VE 9 and 8:
[research/vm-files.md](../research/vm-files.md).

## Decision

1. **No file manager through the guest agent.** It can be made to work, but an answer of a few MiB takes
   the agent away for seconds, from backups and clean shutdowns too; the answer to a write
   can get lost for good; it stops during every backup; and it is slow. A file manager that is right most of the time is
   not good enough for the files of a server (ADR 0029, ADR 0031).
2. **Nothing half:** no "look only" version either. It would share the first problem and
   raise the expectation of the rest.
3. **SSH gets easier instead:** the address comes from the agent, without the bridges inside the VM, and
   the connection check notices when it has changed. The user saves a new
   address; the host key is confirmed again, saved secrets do not go there.
4. **The app puts no key into a VM** through the agent. That right was given for updates.

## Consequences

- A VM needs an SSH account for its files, as before.
- The measurement stays in `tool/pve/`, runs only on request, and can be repeated with a new
  version of Proxmox.
