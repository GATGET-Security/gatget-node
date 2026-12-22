# 0024 – Remote access with a WireGuard tunnel of the app's own

**Status:** Accepted · **Date:** 2026-12-22

## Context

Away from home a Proxmox server is not reachable unless the user first opens a
VPN app. Many routers, the FRITZ!Box among them, already have a WireGuard
server. Android runs one VPN per user (and work profile) at a time.

## Decision

### Tunnel

- The official library `com.wireguard.android:tunnel` (Apache-2.0) on Android's `VpnService`. No WireGuard code of our own. Its root variant (`wg-quick`) contains GPL binaries; the app neither uses nor ships them.
- **Only GATGET Node uses the tunnel** (`addAllowedApplication`). Other apps keep their network. The configuration's own app lists are dropped.
- **Home networks only** by default. If a configuration routes everything, as a FRITZ!Box may export it, the import narrows it to the private networks and says so.
- Always-on is declined in the manifest: with Android's lockdown it would cut off every other app. Android 7.0 to 8.0 ignore that entry; there the user must not switch it on.
- Nothing is installed on the server, there is no service in between, no telemetry.

### Who decides, and by what

`RemoteAccessController` (`app/remote_access.dart`) looks for the way in this
order. The own VPN always comes last.

1. **The server answers directly:** use that. "Answers" means a TLS handshake with the pinned certificate, or one the system trusts. Names of Wi-Fi networks and addresses decide nothing, because half the world uses 192.168.178.0/24. No request and no sign-in is sent for this.
2. **Another VPN is active:** use it if the server answers through it. Otherwise the app stays disconnected and explains why, with a way to Android's VPN settings.
3. **Otherwise** the tunnel starts, unless the user switched the automatic off or disconnected by hand.

While the tunnel is up, a probe bound to the network below looks whether the
server answers directly again (`DirectProbe`: handshake only, pinned
certificate). The app goes back after 4 s of that, or 30 s if it had just
left. Open terminals, VM consoles, running checks and restarts hold the change
back.

### Another VPN is never replaced unasked

`VpnService.prepare()` disconnects another VPN at once if the user confirmed
ours before. The app therefore looks for other VPNs before each call. Only
"Connect" on a profile offers to replace one, after a question that says so.

- **Remaining gap:** Android shows only VPNs that are connected. One that is just connecting, or connecting again after a change of network, is invisible and would be replaced. After another VPN ended, the app therefore waits 15 s before it starts its own by itself. Android has no call that closes the gap.
- The consent to replace a VPN counts for one attempt.
- A VPN in the work profile is also listed as another VPN. Automatic then stays off; connecting by hand works.

If the tunnel is stopped from outside, the app looks what happened. Another
VPN: wait until it is gone, then check again. None: the user stopped it in
Android's settings, which counts as disconnecting by hand; if another VPN
shows up within a minute, it was that one after all. Android may forget
its permission after a change of VPN; the app then says so and never opens the
question on its own.

### Quiet operation

No polling at home, no background service. Networks report their changes; a
failed start is tried again after 20 s and 60 s, then only after a change. Two
minutes in the background end the tunnel (30 minutes if something is running).

### Secrets

Private and preshared keys are only in `SecretStore`, bound to the profile
(ADR 0014). `WgConfig` cannot hold them, so nothing that prints or stores a
profile can leak them. The library gets the full text in memory only. The
editor and the QR scanner block screenshots. Imports are bounded in size and
number, and commands in a file (`PostUp` …) are ignored and named.

## Consequences

- TLS pinning and SSH host keys work as before; the tunnel is only a way.
- Two servers with the same address (two FRITZ!Boxes) work: each has its profile, and changing the server changes the tunnel and drops all connections.
- The browser cannot use the tunnel. VM consoles moved into the app (ADR 0025).
- For a server with a host *name*, looking for it away from home sends that name to the DNS server of the network there, as opening the app without a VPN does.
- With a DNS server in the profile, all names the app looks up during the tunnel go there, including `github.com` for the update check.
- New permissions: `ACCESS_NETWORK_STATE`, `CAMERA` (only for the QR scanner, asked for then), and Android's VPN question.
- The APK grows by the Go library, about 3 MB per architecture.
- **Google Play:** apps that use `VpnService` must declare it, encrypt the traffic and say so in the listing. Remote access tools are a permitted use. It needs the declaration form and probably a video.
- **Android 17** (target SDK 37) asks for permission to reach the local network. Direct connections at home will need it.

### iOS, later

The Dart side only knows `VpnPlatform`; iOS needs another implementation of
it. The limits there:

- A tunnel runs in a separate extension (`NEPacketTunnelProvider`) and needs the Network Extensions entitlement, thus a paid developer account.
- **A tunnel for one app only needs device management (MDM).** Without it, split tunnelling by network is possible, but all apps could reach the home network. The app must then say so.
- Keys have to be shared with the extension through a keychain access group.
- iOS also replaces another VPN when one starts, and does not tell which one is active. Rule 2 needs another way to detect it.
- The WireGuard library for Apple platforms is MIT-licensed.
