# ADR 0039: One second look at a silent guest agent

**Status:** accepted · 2026-12-26

## Context

In a run on Proxmox VE 8 (`proxmox.yml`, run 51932077358) one live test failed with
`agentNotRunning`, although the agent of the VM was running. The journal of the node had
`VM 200 qmp command 'guest-ping' failed - got timeout` at that second. The same
commit passed on the same version in the release run.

Before Proxmox hands a command to the agent, it pings the agent and waits 3 seconds
(`assert_agent_available`, `qga_check_running` in `PVE/QemuServer/Agent.pm`). Without an answer it
says `QEMU guest agent is not running`. So a VM that is only busy looks like
one without an agent, and in both cases **the command was never handed over**.

A timeout of the command itself reads differently (`qga command 'guest-exec' failed - got timeout`).
Then the command may be running.

## Decision

1. **Scripts that only read are sent once more**, after 2 seconds, and only after exactly the answer
   that the agent is not running. Then the app reports it.
2. **Everything else is never sent twice:** no start of an update, no action of Docker, no check that
   fetches package lists. That holds although the answer proves that nothing was
   handed over: the rule "no retry of a write" (ADR 0015) stays free of exceptions.
3. **Never after a timeout of the command**, not for reading either.
4. The caller says that it reads: `LiveMaintenanceBackend.reader` instead of `runner`. Whoever says nothing gets
   the way without a second attempt.

## Consequences

- A VM without a running agent is reported up to 5 seconds later.
- A VM that stays silent for longer is still reported as "not running". The app cannot tell the two apart.
