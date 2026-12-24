# ADR 0034: Files across systems, tabs, archives, trash

**Status:** accepted · 2026-12-24 · Supersedes in
[0032](0032-files-as-main-view.md) the first page (point 3: it now also lists the
systems of each server) and "remembering folders that were visited" for open tabs.
The rules for writing, deleting and copying of [0029](0029-files-over-sftp.md)
and [0031](0031-write-into-existing-files.md) stay.

## Context

The file manager handled one SSH host at a time. For everyday work people still
needed a computer: moving files between a container and the NAS, finding what
fills a disk, unpacking a backup of a configuration. Many programs solve this
with commands on the server (`cp`, `tar`, `du`, `scp`). The app does not run
commands for files: they differ between systems, need a shell that SFTP accounts
often lack, and every path in a command line is a risk.

## Decision

1. **Everything stays SFTP.** Copies between systems, archives and the analysis
   use the same small set of steps (`RemoteFs`) as before. The content streams
   through the phone, encrypted on both ways, and is not stored on it. This
   costs data and time, and the app says so.
2. **A copy between two systems never becomes a move.** The original stays, even if
   the user picked "move". Deleting something here because it probably arrived
   there is not worth the risk; the user can delete it after a look.
3. **A folder appears when it is complete.** It is built under a hidden name
   that only the signed-in user can open, and gets its name at the end. A broken
   connection on either side is continued from where it was. A file of the source that
   changed meanwhile is sent anew, and an archive that changed ends the attempt: the rest
   of another version would make a mixture of both.
4. **Reading back is on by default** for copies between systems: the other side
   sends every file once more, and its checksum has to match. It can be switched
   off because it doubles the data.
5. **What does not carry over:** owners and special permissions (a number is
   somebody else there), access lists (SFTP does not show them), links that lead out
   of the folder. Copies are private unless the user decides otherwise.
6. **Tabs** hold a host and a directory each, at most eight. Connections belong to hosts, not to
   tabs, and end when nobody looks for a while. Two next to each other from 720 dp
   on. Tabs are not kept when the app ends.
7. **Which system it is** shows everywhere: a badge with letter and colour of the
   host in tabs, title, clipboard, transfers and questions.
8. **Archives (ZIP, TAR, TAR.GZ)** are unpacked into a new folder only, after a look at the
   content. Paths that lead out, absolute or endless paths, links to the outside, devices,
   and names that appear twice are left out and counted. Sizes, checksums and the ratio
   are checked while unpacking; an archive made to swell is refused. Nobody else can write
   to what was unpacked. No new dependency: the formats are small, and `dart:io` has deflate.
9. **Trash** after the FreeDesktop specification, so that desktops and servers share it:
   in the home directory, or at the top of another disk. The app only uses a trash that belongs
   to the signed-in user and is closed to others. Moving there is a rename: within one file
   system, with all attributes. Where this is not possible (network shares, other disks without
   a safe trash), the app says so and offers only to delete for good. It never empties the
   trash by itself.
10. **Storage analysis** adds up the sizes SFTP reports. It stays on one file system, leaves out
    what the kernel makes up, follows no links, and deletes nothing.
11. **A terminal in a directory** is the one place where a path reaches a shell: the user's own.
    It goes in single quotes; paths with control characters, backslashes,
    exclamation marks (csh) or unreadable names are refused, and so are those of Windows.
12. **Systems of servers that are not connected** are listed from memory: kind, name, number.
    Nothing is asked, and what is not known (running or not) is not shown.
13. **Setting up SSH** starts with the question what it leads to. The app fills in name and
    addresses that Proxmox knows, proposes saved hosts, and still checks that a host is the system.
    It enables nothing and takes over no root password.
14. **Every way from the first page into a system checks it**, as ADR 0032 demands: files,
    quick access, analysis and terminal. For a server the app is not connected to nobody
    can check, so the user is asked.
15. **Where another user could exchange a directory on the way** (their own, or one others
    may write to), the app looks where a new file ended up before its first byte. SFTP cannot
    ask both at once: an empty file may stay behind elsewhere, never content, and a link of
    a copied folder may end up there. A file that broke off is only continued if the open
    file is private and begins with the same content.

**Room for more:** SMB and WebDAV need another `FileConnection`, other systems another
`SystemKind`. Everything above works with `RemoteFs`. A Proxmox server is still needed to
get into the app; dropping that is a decision of its own.

Rejected: `rsync`/`scp` from server to server (needs keys of one server on the other), commands
for packing and copying (see above), moving between systems, a trash the app invents on its own,
unpacking into existing folders, showing PDFs (needs a large native library that reads untrusted
files; the download opens them in the app the user trusts), keeping tabs across restarts.

## Consequences

- Copies between two servers in one rack are as slow as the phone's connection.
- Files with holes, like disk images, count with their full size in the analysis.
- ZIP archives with encryption or rare methods, and all other formats (7z, RAR, XZ, ZST), are not unpacked.
- Transfers still need the app to stay open.
