# 0040 – One file manager for servers, shares, clouds and the phone

Status: Accepted (0.13.0). Extends 0029, 0034 and 0036; their rules for writing
and deleting stay.

## Context

The file manager knew one kind of place: a Unix system over SFTP, or a
container behind its node (which is SFTP as well). SMB shares, WebDAV servers
and folders of the phone can do less, or other things: no permissions, no
writing in the middle of a file, names without upper and lower case.

## Decision

1. **One interface, `RemoteFs`.** Everything above it (lists, tabs, search,
   editor, archives, trash, analysis, transfers, synchronisation) is written once.
   The rules for safe changes stay in `FileOperations`, never in a protocol.
2. **`FileTraits` says what a place can do.** Rights, links, writing from any
   position, setting dates, upper and lower case, forbidden names, precision of
   dates. The screens leave out what is not there; they do not offer it and fail.
3. **What the place cannot do is not imitated** if the result would be worth
   less than it looks. Without writing in the middle an interrupted upload starts
   again, and the app says so. Without exchanging two names in one step, the former
   file is moved aside first and put back if the rest fails.
4. **`FileHost`** is what they have in common in lists, favourites and tabs:
   `SshHost` (SSH, containers) and `ShareHost` (SMB, WebDAV, folder of the phone).
   Secrets are bound to kind, address and user (ADR 0014). If one of them
   changes, the secret is gone.
5. **Checked against real servers, not against documents.** What a server does
   with a rename onto an existing name, or with dates, decides the traits.
6. **Names are taken as they are.** A name the target does not allow is not
   silently changed in a copy of a folder: the file is left out and counted. Only
   a name nobody typed (a file sent from the phone) is adapted.

## Consequences

- A new kind of storage is one class and one entry in `shareOpenersProvider`.
- Trash is only there where a system has one. On shares and clouds, deleting is
  final for the app; a Nextcloud has its own trash.
- Names longer than 255 bytes are refused everywhere, although Windows would
  take some of them. Most NAS systems would not.
