# ADR 0035: Compact file pages, one place for every control

**Status:** accepted · 2026-12-25 · Supersedes in
[0034](0034-files-across-systems.md) how the first page is laid out and how
tabs show (part of points 6, 7 and 12). What the pages may do, and every check
before a system is opened, stays as it is.

## Context

0.10.0 was tried on a real phone. Everything was there, but the first page was
long: open folders, a foldable group per server with another one inside, a list
of folders in one column, and the history. With a second tab a "+" and the menu
changed places. SSH hosts without a name were all called "root@…".

## Decision

1. **One list of systems.** Pinned ones, then the systems of each server that
   have an SSH connection, then other SSH servers. Captions name the groups;
   nothing has to be opened first. Systems without a connection are one line
   below, unfolded on request, by the search, or as long as nothing is set up.
2. **No list of open folders on the first page.** A system says how many tabs it
   has, and opening it leads back to the one used last instead of making another.
3. **Quick access as tiles**, two in a row on a phone, one with very large
   letters, up to four on a tablet. The six needed most show, the others
   are behind "More places". Places of the user always show.
4. **The history is folded up** and says how many files it holds.
5. **A connection goes by the name of its system** once it is proven or
   confirmed to be that system and has no name of its own (or only that of the user). Otherwise
   the address is its name. User and address are the second line. Two of the
   same name also show what tells them apart. The name is a label: which system it is
   is still checked as before (ADR 0032, ADR 0034).
6. **The bar at the top is the same with one tab and with many:** back, system,
   search, menu. The tabs are a line below it, only if there are
   several, each with folder and system. "New tab" is the first entry of the menu
   and nowhere else. The star is next to the path, because it is about the folder.
   With two panes there is one way back and one menu above both; it is about the side in use.
7. **Two lines per file.** Permissions and owner are a setting of the view, off
   at first; the details of a file show them as before.

Rejected: tabs on the first page as well (two places for the same thing), a "+"
next to the tabs (moves with them, and there is a "+" for files already),
switching tabs by swiping (rows of folders and paths scroll sideways as well).

## Consequences

- Folded groups of 0.10.0 are forgotten; pinned systems, places, history and
  open tabs are kept.
- Whoever wants permissions in the list switches them on once.
