# 0001 – Greenfield Flutter app instead of forking an existing client

**Status:** Accepted · **Date:** 2026-12

## Context

The official Proxmox app (`pve_flutter_frontend`) and the other open-source
clients were evaluated; see `docs/research/client-evaluation.md`. The official
app is Flutter but has three problems for us:

- It is AGPL-3.0.
- It uses a code-generation-heavy rxdart/built_value architecture with very large widgets and almost no tests.
- Its console runs in an embedded web view.

The other clients are unmaintained, out of scope (ServerBox) or too small.

## Decision

- Build a new Flutter app with our own small, pure-Dart Proxmox API client (`lib/core/proxmox`).
- Use the existing clients only as *protocol and UX references*. No code is copied.

## Consequences

- We control the architecture, the testability, the UX and the license.
- More initial work. This was mitigated by a narrow, typed client that covers exactly the endpoints the app needs.
- Protocol details (TFA, termproxy) must be validated against real PVE versions. This is tracked as validation debt.
