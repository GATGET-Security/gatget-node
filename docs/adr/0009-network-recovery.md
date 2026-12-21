# 0009 – Network change detection without a connectivity plugin

**Status:** Accepted · **Date:** 2026-12

## Context

On phones the network changes all the time: Wi-Fi to mobile data, VPN up or
down, short outages. Pooled HTTPS connections then point at a route that no
longer exists, and requests hang until their timeout. Terminal WebSockets and
SSH connections break.

`connectivity_plus` would report these changes, but its Linux implementation
pulls in `dbus` and `nm`, which are MPL-2.0. That conflicts with the
permissive-only policy in ADR 0004.

## Decision

- **Detection.** While the app is in the foreground, `NetworkWatcher` reads the local interfaces every 5 s with `dart:io` (`NetworkInterface.list`). This needs no permission and sends no traffic.
  - IPv4 addresses are compared as they are.
  - IPv6 is compared by /64 prefix only, because privacy addresses rotate on the same network.
  - An empty set means offline.
- **Recovery on a change, or after resuming from a pause of 30 s or more:**
  - drop the HTTP connection pool (`ResettableHttpClient.reset`),
  - reload the overview, or reconnect a session that failed with a connection error,
  - probe open terminal sessions and retry interrupted ones at once.
- **Fallback that does not depend on detection.** Every request that fails with a socket error or timeout also drops the pool, so the next try uses a fresh connection.
- **Stale data.** Screens keep the last data and mark it with a banner that names its time. The dashboard shows this in the alerts section instead.

## Consequences

- No new dependency and no new permission.
- If a device restricts interface listing, detection silently does nothing. The error-driven fallback, resume handling and terminal reconnects still work. This is validation debt.
