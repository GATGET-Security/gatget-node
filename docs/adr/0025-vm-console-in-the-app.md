# 0025 – VM consoles inside the app

**Status:** Accepted · **Date:** 2026-12-22 · Supersedes the VM part of [0007](0007-native-terminal.md)

## Context

VM consoles opened noVNC in the browser: another sign-in on a small screen,
another certificate warning, and no way through a VPN that belongs to this
app alone (ADR 0024).

## Options

- **noVNC in a WebView:** needs the ticket as a cookie in the WebView, cannot check our pinned certificate reliably, and brings MPL code.
- **An existing Dart VNC package:** none that is maintained, permissive and takes a WebSocket.
- **An RFB client of our own:** the protocol is public (RFC 6143) and small, if only what QEMU sends is supported.

## Decision

`lib/core/vnc/` speaks RFB 3.8 over Proxmox's `vncproxy` and `vncwebsocket`,
on the same pinned connection as everything else. It was written from the RFC;
no code of noVNC or other viewers was used.

- ZRLE, Raw and CopyRect; sizes change with the VM. Every length is checked before memory is used, and work is done in slices; a broken picture or a flood ends the console, not the app.
- Keys go as positions of a PC keyboard (QEMU extension). The phone sends characters, so the app has to know the layout set in the VM: US, German or French.
- The clipboard of the VM is ignored. Text is typed into the VM only after all of it was shown, with every Enter and what the layout lacks.
- The browser stays as an option. While the tunnel is in use, the app says before that it cannot work there.

## Consequences

- No sound, no file transfer, no shared clipboard. SPICE-only displays are not supported.
- Characters that the chosen layout does not have are left out, and the app says so.
- Layouts of the same language differ in their dead keys (German "no dead keys", French on Windows). There `^`, `` ` ``, `´` and `~` can come out with a space too much or on the next letter.
