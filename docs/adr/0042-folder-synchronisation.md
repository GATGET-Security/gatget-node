# 0042 – Synchronising two folders

Status: Accepted (0.13.0).

## Context

Two folders on any two systems are to be kept the same, in one or both directions, by hand or by
a clock. Every mistake here destroys data in both places at once, and often nobody looks.

## Decision

1. **A plan first.** `SyncPlan` compares both sides with what was the same last
   time (`SyncState`) and lists what would happen. The first page shows it before
   anything is done. It only reads.
2. **What is only on one side is never lost by accident.**
   - Deleting is off. "Put aside" moves files to `.gatget-removed/<date>/`. "For good"
     has to be chosen.
   - A deletion only follows if the file was the same on both sides before. Without that knowledge it
     is a new file, and it is copied.
   - If the user wants a one-way destination to stay different, that is written down as
     a difference, not as an agreement. A new version of the source is a new question.
   - One-way synchronisation never writes to the source.
3. **A conflict is not decided by guessing.** Changed on both sides means asking. The user may
   choose a rule; the version that loses is put aside, unless deletion is "for good".
4. **Every step is checked right before it happens:** both files must still be what
   the plan saw. New content is built under a hidden name, read back and compared, then named.
   A file that a broken run overwrote only in part is repaired first. As long as that is not
   possible, it is left alone on both sides and reported: half a file is nobody's newer version.
5. **Alarms stop runs nobody watches:** a side that is suddenly empty, or many
   deletions at once (more than a quarter and 20, or half of a small folder). The user sees the
   plan and decides. If the connection breaks and the comparison then finds many more deletions
   than they saw, the run stops.
6. **What was remembered belongs to these two folders on these two systems.** Another address, user or
   path begins anew, and beginning anew never deletes.
7. **The clock is Android's `JobScheduler`,** not a package and not a permanent service. A
   quarter of an hour is the least. Conditions: Wi-Fi only (default), only while charging.
8. **Without a screen nobody is asked.** An unknown host key, a missing password, a
   conflict or an alarm is left for later and written into the history. The app does not start
   its VPN in the background (ADR 0024) and signs in to no Proxmox server. Containers through
   their node and hosts behind the app's VPN are synchronised while the app is open.
9. **Links are left alone**, on both sides.

## Consequences

- Android decides when a job really runs. Battery savers of some makers stop it entirely; the page
  shows when it ran last.
- Replacing a file larger than 8 MiB creates a new file: owner and access lists may be others
  afterwards. That has to be allowed in the pair; otherwise such files are reported.
- Two files whose length and date are the same count as unchanged. Where dates are coarse, a change
  within that step and of the same length is not seen.
- In the first run, files over 1 MiB with the same length and date count as the same without being
  read: a phone's photos would take hours. Should one differ, the version that is replaced or deleted
  first is put aside, even if deletion is "for good".
- If Android ends the app in the middle of copying small files, a hidden `*.gatget.tmp` may remain.
  It is never copied, and never deleted by guessing.
- Android's storage may show a folder it cannot read as an empty one. Then only the alarms and
  "put aside" stand between that and a deletion.
- Not a backup: a file damaged on one side is damaged on the other after the next run.
