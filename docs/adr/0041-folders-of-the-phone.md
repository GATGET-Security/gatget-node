# 0041 – Folders of the phone without a storage permission

Status: Accepted (0.13.0). Extends 0029.

## Context

Copying and synchronising with the phone needs a folder that stays accessible.
Android offers "access to all files" (`MANAGE_EXTERNAL_STORAGE`) or a folder the
user picks in Android's own dialog (Storage Access Framework).

## Decision

1. **Only folders the user picks**, with a permission Android keeps
   (`takePersistableUriPermission`). No storage permission, as before.
2. **Only Android's own storage** (internal, memory card, USB). The folders of
   other apps (cloud apps) are refused: their files appear and vanish behind a
   network the app cannot see, and lengths and dates are often not known.
3. **Paths instead of addresses.** `FolderBridge.kt` finds each document by its path below
   the picked folder. `.` and `..` are refused, and `Android/` is never deleted.
4. **The permission is looked at each time.** Taken back, folder deleted, card out:
   the app says that the folder cannot be reached and offers to pick it again.
5. **Removing the folder in the app gives the permission back** and touches no file.

## Consequences

- Upper and lower case are the same there, and dates cannot be set: copies carry
  the date of the copy.
- Android refuses the top of the internal storage and "Download" itself since
  version 11. A folder inside works.
- Slower than direct access: each file costs a few questions to Android.
