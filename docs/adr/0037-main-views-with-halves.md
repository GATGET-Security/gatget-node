# ADR 0037: One place for everything, main views with two halves

**Status:** accepted · 2026-12-26 · Supersedes in
[0021](0021-maintenance-as-main-view.md) and [0032](0032-files-as-main-view.md)
where storage and backups are reached and what the main views are called.

## Context

Storage and backups moved to the overview when the files got a main view. The
overview became a second navigation: it listed the nodes, the maintenance, the
storage and the backups, and the backups were listed once more in the storage.
What the overview is for, whether all is well, was further down.

## Decision

1. **Five main views:** Overview, Systems, Maintenance, Terminal, Data. The number
   stays, each is one tap away.
2. **Two halves where two things belong together:** Maintenance has *Updates* and
   *Backups*, Data has *Files* and *Storage*. A rounded bar right below the heading,
   the same in both (`AreaPage`). Heading and bar stay while the content scrolls. A tap or a
   swipe changes the half. A row that scrolls sideways keeps the swipe for itself.
3. **Both halves stay as they are** while the other one is open. The one opened last is
   kept in the settings. A half nobody sees asks no server.
4. **An address can name the half:** `/maintenance?tab=backups`, `/files?tab=storage`. Without
   it, the last one opens. Pages below a main view belong to its first half. The
   addresses of earlier versions lead to the new places.
5. **The overview shows health:** alerts first, then load, instances, favorites and
   activity. These four cards can be moved and hidden. The connection and the alerts
   cannot: nobody should be able to hide a failed backup by accident.
6. **Pending updates are an alert,** because their entry on the overview is gone: a notice,
   or a warning with security updates or a failed one. Every alert leads to where it is solved.
7. **Nodes are systems.** They stand above the instances, framed and named as a node. A
   filter for type or state is about instances and hides them; the search finds both.
8. **Only the active server is shown.** With several servers, the heading names it and leads
   to the others. Showing the nodes of all servers would mean connecting to all of them unasked.

Rejected: seven main views (too narrow for a phone), a menu "More" (one tap more, and
nobody looks into it), a dashboard with free sizes (much to set up, little gained),
hiding alerts (see 5).

## Consequences

- The page of a node is below *Systems* (`/instances/node/…`), and back leads there.
- SMART values are read from the drive when somebody opens it, not with the list.
- If a link to the storage takes the place of open folders, *Files* leads back to them.
