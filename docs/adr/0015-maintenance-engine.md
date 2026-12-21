# 0015 – Update management without an agent on the managed systems

**Status:** Accepted, amended by [0018](0018-maintenance-engine-hardening.md) · **Date:** 2026-12

## Context

0.4 lets the app look for and install updates on Proxmox nodes, containers
and VMs. What Proxmox itself offers (checked against the sources of PVE 8
and 9):

- The API lists pending node packages (`GET /nodes/{node}/apt/update`),
  refreshes the lists, returns changelogs and repositories. It has **no
  call that installs** packages. The web UI opens a terminal with
  `pveupgrade` through `termproxy` (`cmd=upgrade`), which only accepts a
  `root@pam` password login, never an API token.
- That terminal dies with its connection. On a phone, a lost connection in
  the middle of `dpkg` is the normal case, not the exception.
- There is no API call to run a command in a container. `pct exec` exists on
  the node only.
- For VMs the guest agent can run commands (`agent/exec`), if it is
  installed, enabled and the account may use it.

## Decision

1. **SSH to the node is the way for nodes and their containers.** One SSH
   host is assigned to a node; containers use the same connection with
   `pct exec`. No container needs its own access. VMs use an assigned SSH
   host or the guest agent. Hosts outside Proxmox use their SSH entry. The
   API stays the fallback for a read-only list of node updates.
2. **No agent, no installed files beyond job state.** The app sends a shell
   script to `/bin/sh -s` on stdin. The command line consists of constants
   and a validated VMID. Parameters are limited to `[a-z0-9-]` and assigned
   at the top. The body is one function called on the last line, so half a
   script runs nothing. The scripts print a marker protocol with an end
   marker; output without it is not interpreted.
3. **The machine proves that it is the right one** before the first use of
   a connection: a node by the fingerprint of its API certificate, a VM by a
   MAC address of its configuration. Every check returns an identity digest
   of the system; starting an update needs the same digest again.
4. **What was confirmed is what runs.** A check computes the plan with the
   package manager's own simulation and returns its digest. The job
   computes the plan again and stops with "plan changed", before changing
   anything, if it differs.
5. **Installation is a detached job on the managed system** (`systemd-run`,
   else `setsid`), so it does not depend on the phone. State and output are
   kept in `/var/log/gatget-node` (root only, the last 10 jobs).
   - The app chooses the job id and saves it **before** sending. A request
     without an answer is looked up by id, never sent again.
   - A lost connection, a missing answer or an unreadable state is
     *unknown*: neither success nor failure.
   - Only one job per system; a second start reports the running one.
   - A restart of the system during a job is recognised by its boot id and
     reported as interrupted.
6. **The package manager decides.** `apt-get upgrade --with-new-pkgs` for
   Debian and Ubuntu guests, `dist-upgrade` for Proxmox nodes (as
   `pveupgrade` does), `dnf upgrade`, `apk upgrade`. Locks are waited for
   with apt's own timeout and never removed. Changed configuration files
   are kept and listed afterwards. Questions with consequences are not
   answered: such packages are left for the guided console.
7. **Never automatic:** restarts, service restarts, changes of package
   sources, repairs, starting stopped guests, installing an agent, release
   upgrades (ADR 0016), retries of a write.
8. **Rights are used, not extended.** Root login or a `sudo` that already
   works without a password. The app never sends a password to `sudo` and
   changes no role or token.
9. **Checks happen on request.** Results are stored with their time.
   The overview shows stored results and opens no connection. "Check all"
   works on two systems at a time. SSH connections close after 45 s idle.

### Considered and rejected

| Option | Why not |
|---|---|
| `termproxy` with `cmd=upgrade` as the main way | no token login, no result, dies with the connection |
| An own service on every system | another thing to install, update and secure |
| Ansible or unattended-upgrades as backend | useful tools, but a dependency on the managed system |
| Showing every package question in the app | dpkg questions have no stable protocol; keeping the file and reporting it is safe and documented |
| Windows Update through the agent | no reliable result, restarts are part of the process, no way to test it here |
| Recognising apps such as Pi-hole or Nextcloud by name | names prove nothing; every app has its own update path |

## Consequences

- Installing updates needs SSH as root (or password-less sudo) to the node.
  With an API token alone the app shows node updates and guides from there.
- A process started by the guest agent runs with the rights of the agent
  (root). `VM.GuestAgent.Unrestricted` (PVE 9) or `VM.Monitor` (PVE 8) is
  therefore as powerful as a root login in the guest. The app says so.
- Output of managed systems is untrusted: it is limited in size, stripped of
  control sequences and shown as plain text. It is not written to the
  diagnostics log and not stored on the phone.
- The scripts are tested against real `apt`, `dnf` and an SSH server in
  disposable containers (`tool/maintenance/`), not in CI.
