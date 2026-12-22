# 0019 – Updates through the root session of Proxmox

**Status:** Accepted · **Date:** 2026-12 · **Amends:** 0015

## Context

Since 0.4.0 the app installs updates over SSH. Users signed in to Proxmox as
`root@pam` still had to set up a second connection first, and API token
users had no other way at all. Proxmox has no API call that installs
packages. Its web interface opens a console (`termproxy`) that runs
`pveupgrade --shell`: an interactive `apt-get dist-upgrade` in which a person
answers the questions. All alternatives are compared in
[update-management.md](../research/update-management.md).

Typing an update into an interactive shell and reading the screen was ruled
out: prompts, echo, line editing and login shells differ, a cut connection
leaves half a command behind, and the result can only be guessed.

## Decision

1. **The shell is replaced, not driven.** For a password session of
   `root@pam`, Proxmox opens a root shell on the node. The app
   - sends one harmless line that prints a random word. Only a shell answers
     with that word alone on a line. At a login or password prompt nothing is
     typed at all. Without the answer the app stops;
   - then sends one line that replaces the shell (`exec`) with a small
     program without prompt, echo and line editing;
   - from then on sends commands with length and SHA-256 over this
     connection. An incomplete or altered command is not run. Answers are
     encoded, and every line carries the random word;
   - runs each command in a session of its own (`setsid`), without the
     terminal and without the random word. `pct exec` would hand both to the
     container, and a program in there could then type into the root shell of
     the node.
2. **Everything above stays as it is.** It is one more `SshExec` for the
   engine of ADR 0015/0018: the same scripts, the proof of the node by
   `pve-ssl.pem` and host name, the digest of the confirmed plan, the
   detached job on the system, "unknown" for a lost answer, no second
   attempt. Containers are reached with `pct exec`, as over SSH.
3. **An assigned SSH host goes first.** It works without an open root
   session and with fewer entries in the task log of Proxmox.
4. **Signed in with a token or another user:** the app can ask once for the
   `root@pam` password (and second factor) when something is to be
   installed. The password goes to the same pinned server only, is not
   stored and is not offered from a saved profile. The session lives in
   memory, is used only for this console, and ends with the server
   connection. The normal sign-in stays the active one, with its rights.
5. **No usable shell** (own login shell, message with a question, very slow
   sign-in): the app leaves the console alone for a few minutes and says so.
   The node stays readable through the API, and the app offers SSH or the
   Proxmox console as a clearly marked guided alternative, whose result it
   does not follow.

## Consequences

- With `root@pam`, updates of nodes and containers need no setup.
- Each connection appears as a console task (`vncshell`) in Proxmox. The
  app keeps one per node open while it works and reuses it.
- API tokens never get this shell, not even `root@pam!token`. Proxmox gives
  them a login prompt; the app does not try.
- An independent review before the release found the terminal within reach of
  the commands (see 1, last point) and a detached job that held up its own
  answer. Both are fixed and covered by the test against the original
  `termproxy`.
- Tried against the original `proxmox-termproxy` in a container, not yet on
  a real node (STATUS.md).
