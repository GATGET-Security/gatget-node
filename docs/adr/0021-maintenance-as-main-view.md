# 0021 – Maintenance as a main view, settings behind a gear

**Status:** Accepted · **Date:** 2026-12 · Amends the list of tabs in [0003](0003-state-and-navigation.md)

## Context

The update center started as a page below the dashboard. It turned out to be
used often, while the settings, one of the five tabs, are opened rarely.
Upgrades, certificates, templates and the update history were scattered over
the pages of single systems or missing from the overview.

## Decision

1. **Tabs:** Overview, Instances, Maintenance, Terminal, Storage. The
   settings are pages above the tabs, opened with a gear at the top right of
   the five main views. Detail pages and open terminal sessions do not show
   it: their actions concern what is on the screen.
2. **One view, two levels.** Maintenance starts with what is due and the
   actions for all systems, then lists the systems, then four areas: system
   upgrades, node certificates, container templates, update history. An area
   is an entrance, not a second implementation: it uses the providers and
   pages that nodes and instances use.
3. **One definition of "needs maintenance"** (`SystemState.needsAttention`):
   updates to install, a confirmed restart, or an update that failed or got
   lost. The badge, the headline and the short list use it. Recommendations,
   systems never checked and systems switched off do not count.
4. **The badge asks nothing.** The navigation bar is always visible, so a
   normal provider would keep the overview loading forever. A weak listener
   is no way out: reading the listening provider starts the request all the
   same. Pages therefore hand what they loaded to `lastSeenProvider`, and the
   badge combines that with the stored results.

## Consequences

- Before the first overview is loaded, there is no badge. That is not the
  same as "nothing to do", and the maintenance view says "not checked".
- The badge can be as old as the last check. It shows what the app knows, and
  the maintenance view shows when it was checked.
- `/dashboard/maintenance` no longer exists; the app has no external links to
  it.
