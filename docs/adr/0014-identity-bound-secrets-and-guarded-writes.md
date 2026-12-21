# 0014 – Identity-bound secrets, strict pinning and guarded writes

**Status:** Accepted · **Date:** 2026-12 · Refines the TLS and secret parts of [0005](0005-tls-pinning-and-secrets.md)

## Context

An independent review of 0.2.1 (commit `41f8bb2`) confirmed several gaps.
Each was reproduced against the code before it was fixed:

- A stored token secret or password stayed keyed by profile id. After the
  host, port, user or auth method of a profile changed, the old secret
  could be sent to the new target. SSH hosts had the same problem.
- With a pin, `badCertificateCallback` only ran for certificates the
  system store rejected. A CA-valid certificate for the same host name, or
  a resumed TLS session, skipped the pin comparison. This applied to REST
  and the terminal WebSocket.
- Unknown permissions (not yet loaded or unreadable) were treated as
  granted.
- Confirmed action parameters were read again after `await`s. A server
  switch or a second tap could run an action twice or against another
  target. Delete did not re-check whether an archive had been protected
  in the meantime.
- Raw error messages, which can carry server replies and names, reached
  the persistent diagnostics log.

## Decision

1. **Secrets are bound to an identity.** `BoundSecrets` stores
   `gnb1:<binding>:<secret>`, where the binding is a hash over host, port,
   user/token id and auth method (SSH: host, port, user, auth method). A
   secret whose binding does not match the profile it is read for is
   never returned, and is deleted when the app connects. Editing a profile
   keeps the secret only when the identity is unchanged; otherwise the
   user enters it again. Entries from older versions (no binding) are
   adopted for the identity they are first read with; they could only be
   saved after a successful sign-in to exactly that target.
2. **A pin is the only trust anchor of a pinned profile.** Pinned clients
   use a `SecurityContext(withTrustedRoots: false)`, so every certificate
   goes through the fingerprint and host check, for REST and WebSocket.
   Profiles without a pin keep the system trust store.
3. **Permissions are three-valued** (`granted`, `denied`, `unknown`). The
   UI blocks only on `denied`; `unknown` is shown as such and the server
   decides.
4. **Writes are frozen and guarded.** The parameters shown in a
   confirmation are copied before any `await`. `runTask` takes the server
   id the user confirmed against and an action key; it refuses when the
   active server changed and drops a duplicate start while the first is
   in flight. Destructive writes re-read the state they depend on
   (protection flag, config digest, prune set) right before sending.
5. **Nothing destructive happens automatically.** Prune shows Proxmox's
   own simulation, needs a typed count and re-simulates before deleting.
   Restores, deletes and node power actions always need an explicit
   confirmation that names the target.
6. **Diagnostics record structured error data only** (`describeError`):
   error type and an allow-list of technical fields. No free text.

## Consequences

- Changing a profile's host, port, user or auth method requires entering
  the secret again. That is intended.
- A pinned server whose certificate is replaced by a CA-signed one fails
  until the user reviews and pins the new certificate, or removes the pin.
- Actions started just before a server switch are refused rather than run
  on the new server. Callers must pass `serverId`; this is covered by tests
  for the destructive flows.
- The diagnostics log is less descriptive for unknown error types. A type
  name and status code are usually enough to locate a problem.
