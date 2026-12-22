# 0022 – No forced container restart without consent; second hardening of the root session

**Status:** Accepted · **Date:** 2026-12 · Supersedes the exception in
decision 2 of [0020](0020-restarts.md) (container switched off after 10
minutes); amends [0019](0019-root-session-channel.md)

## Context

Proxmox ends a container reboot by force when the container has not shut down
within the given time. 0.5.0 only made that time longer. Whoever tapped
"Restart" had not agreed to a hard stop.

The root session was also reviewed a second time. The isolation of the
terminal held. Seven points around it did not meet the promises of ADR 0019.

## Decision

1. **Waiting has no practical end.** The app requests container reboots with
   a timeout of about 23 days. If the container is still running after two
   minutes, the app says so and offers three ways: keep waiting; cancel the
   restart (ends the Proxmox task, the container keeps running); or switch
   off and restart. The last one needs a second confirmation that names the
   consequences. Only then does the app end the waiting task, look again,
   and send a reboot with a timeout of five seconds.
2. **A waiting restart is found again** after the app was closed, through the
   task list of Proxmox. A second request is refused, not queued.
3. **Fixed environment for containers.** `pct exec` hands its environment on.
   It now runs under `env -i` with constants, so nothing root's profile
   exports reaches a container.
4. **Answers are complete or an error.** Lines of an answer are numbered and
   end with a marker. A line that something else on the terminal swallowed is
   noticed instead of making the answer shorter.
5. **Containers do not count as the node.** Locks, package managers and
   replaced libraries are only read from processes of the same process
   space. A package manager in a container is shown before a node restart and
   needs consent; it cannot prevent the restart.
6. **A container that does not answer is given up** ten seconds before the
   app stops waiting (`timeout`, only when signed in as root directly). The
   console stays usable. A command that was never sent, because the console
   broke before its turn, is sent over a new one. One that was sent is never
   sent again.
7. **The probe answers no questions.** Nothing is typed while the last line
   looks like one: any prompt ending in `:` or `?`, a passphrase, `[y/n]`.
8. **No address in errors of the console connection**, whatever ends it: it
   contains the ticket.

## Consequences

- While a restart waits, Proxmox keeps the container locked, also for
  backups. The dialog says so.
- After cancelling, the container may still go off later: it was asked to.
- Restarting or shutting down a **node** is different: Proxmox switches off
  guests that are too slow, usually after three minutes, and the API has no
  option against it. The dialog says so before the confirmation.
- An unusual shell prompt that ends in `:` or `?` is taken for a question.
  The app then asks for another way to the node.
- **Known limit:** over SSH, a node proves itself with its host name and the
  fingerprint of `pve-ssl.pem`. Both are public. A hostile SSH host that the
  user assigns to a node by mistake could imitate them and send false
  reports. It gains no access to the real node. The console through Proxmox
  is not affected.
