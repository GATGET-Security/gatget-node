# 0044 – Using the app without a Proxmox server

Status: Accepted (0.13.0). Extends 0037.

## Context

SSH, SMB, WebDAV and folders of the phone need no Proxmox. The app demanded a server first.

## Decision

1. **One app, the same five main views.** No second mode with a navigation of its own,
   and nothing to choose that could not be changed later.
2. **The welcome page has three ways:** connect Proxmox, begin without, try the demo.
3. **Views about Proxmox say what they are for** and offer to add a server. They show no
   empty numbers and no errors.
4. **The overview shows connections, synchronisation and the VPN** instead of nodes.
5. **The VPN of the app can be switched on by hand** there, since there is no server whose
   reachability would decide it. It ends like before with the app.
6. **A server added later** brings the usual views back. Connections, tabs and pairs stay.

## Consequences

- `noServerProvider` is the one place that decides. The demo never counts as "without".
