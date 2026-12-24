# Design notes and deviations from the mockups

The four mockups (light and dark: Dashboard, Instances, Instance detail
"Fileserver", Terminal, Storage, Settings) are the visual reference.

## What was kept

- The card-based layout and dark/light palettes:
  - dark background `#0C1218`, cards `#141C25`
  - light background `#EEF2F7`, white cards
  - blue accent, green "running" status
- The dashboard structure: a server card with "updated … ago" and a refresh button, a **load** card (CPU, RAM, storage bars with sparklines), instance counters, favorites.
- Instance rows: icon, name, "LXC 100", status dot with label, CPU/RAM.
- The detail page: status pill, type/ID/node, IP with copy button, three large action tiles, a resources card, navigation rows (Hardware, Network, Backups, Task log).
- Outline icon style (Lucide) and the German wording of the mockups (Übersicht, Instanzen, Auslastung, Speicher, …).

## Deviations and reasons

| # | Mockup | Implementation | Reason |
|---|---|---|---|
| 1 | Bottom navigation with a "Mehr" (more) entry | Five tabs: **Übersicht, Instanzen, Wartung, Terminal, Dateien**; storage and backups are a section of the overview, settings a gear (ADR 0021, 0032) | The terminal is a primary daily tool in the mockups, so it deserves one-tap access. A "more" overflow hides settings behind an extra, vague step. |
| 2 | Separate "Fingerabdruck" (fingerprint) and "App-Sperre" (app lock) settings | One **App lock** switch (biometrics *or* device PIN) plus "Lock after" | Two switches for one concept confuse users. The device-PIN fallback prevents lockouts on devices without biometrics. |
| 3 | Action row "Konsole · Neustart · Ausschalten" | **Konsole · contextual primary action · Aktionen** | The primary action follows the state: *Reboot* when running, *Start* when stopped, *Resume* when paused. Destructive actions (shutdown, force stop) live in the *Actions* sheet with confirmation, so they cannot be triggered by accident. |
| 4 | Sizes like "GB" | **IEC units (GiB, TiB)** | Matches the Proxmox web UI exactly, so numbers can be compared 1:1. |
| 5 | Storage card with a usage sparkline | Usage bar plus fragmentation, no sparkline | Proxmox exposes no cheap per-pool history. A fake trend would be misleading. |
| 6 | Server name only on the dashboard | **Server switcher card** on the overview and the other views about a server, plus a server picker sheet | Users with several servers or clusters must always know which one they are looking at. |
| 7 | Terminal shows a single session | Session chips, a **target picker** (node shell, running LXCs), an extra-keys row (Esc/Tab/Ctrl/Alt/arrows) and a keyboard toggle | Phones lack these keys. Without them a terminal is barely usable. |
| 8 | Not covered | **Onboarding** (welcome, add server, certificate review, TFA) and a **demo mode** | Required for a real first run and for safe testing (no real credentials). |
| 9 | Not covered | **Certificate review sheet** with SHA-256 fingerprint and a "changed certificate" warning | Security: self-signed Proxmox certificates must be trusted explicitly, never blindly. |
| 10 | Demo data in the mockups shows only LXCs | The demo also has VMs (Home Assistant with guest agent, a stopped Windows 11) and a template | Exercises every UI state: VM console in the browser, agent IPs, templates, stopped guests. |
| 11 | "Mehr" menu items on the dashboard | An overflow menu with *Tasks* and *Manage servers* | Keeps the header clean while making the full task list reachable. |

## Accessibility and usability notes

- Touch targets are at least 44–48 dp. Extra keys are 48×44 dp.
- Status is shown with a color **and** a text label (never color alone).
- Every icon-only button has a tooltip and a semantics label.
- Long-press on an instance row opens the actions sheet, as a shortcut for power users.
- Pull-to-refresh on data lists. The configurable auto refresh is 10 s by default and can be turned off.
