# 0007 – Native terminal via termproxy, VM consoles in the browser

**Status:** Accepted · **Date:** 2026-12

## Context

The mockups show a dedicated terminal tab. The official app embeds the web
UI's xterm.js/noVNC in a web view. That costs a large dependency, feels
non-native and makes keyboard handling on phones awkward.

## Decision

- Use the pure-Dart `xterm` package and the Proxmox **termproxy** protocol directly for node shells and LXC consoles.
- Add an extra-keys row (Esc, Tab, sticky Ctrl/Alt, arrows, `|`, `/`, `~`, ^C) and a keyboard toggle. The font size is adjustable.
- Keep sessions alive across tab switches. Several sessions can be open and are shown as chips.
- **VMs** have no serial console by default. The console button opens the web UI's noVNC console (`?console=kvm&novnc=1`) in the browser.
- A native SPICE/VNC client is out of scope for 0.1.

## Consequences

- Smaller APK, native rendering, good soft-keyboard handling.
- termproxy with API tokens needs real-world validation. Node shells typically require `Sys.Console` and may be restricted for tokens. Tracked in STATUS.md.
