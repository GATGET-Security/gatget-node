# 0043 – Transfers that survive a restart of the app

Status: Accepted (0.13.0). Extends 0029 and 0034.

## Context

A transfer could go on after a broken connection, but not after Android had
ended the app. The unfinished file stayed on the server, and nobody knew of it.

## Decision

1. **Unfinished transfers are written down** (`files.transfers`): systems by id and
   binding, paths, sizes, how far it is, and the names of unfinished files. No content, no secret.
2. **Nothing begins by itself after a restart.** They are listed as interrupted. A tap
   connects and goes on.
3. **Going on is only right if both ends are what they were.** The source must have the same length and
   date (copies: the same list), and what has arrived is compared with the beginning of
   the source. Downloads remember a checksum for every 8 MiB: after a power failure the phone may
   lack what it was given last, and the transfer goes on behind the last piece that is right. Otherwise the transfer begins again, never with half of each version.
4. **An answer does not outlive the app.** Who agreed to replace a file agreed for the file that was
   there then. After a restart the app asks again.
5. **Arrived means compared.** Uploads and copies are read back, downloads are
   compared by checksum, before the file gets its name. Until then it has a hidden one.
6. **What only arrives as a whole** (WebDAV without parts) starts again after a break.
   On a Nextcloud, large files are sent in parts, and those go on.

7. **A scheduled run in the background knows nothing of transfers** and tidies nothing up: only the
   open app knows which hidden files it still needs.

## Consequences

- Reading back costs time and data. It can be switched off, but is the default.
- An unfinished file remains on the server if the user removes the system from the
  app. Its name ends with `.gatget.tmp`.
