# 0031 – Write into existing files instead of exchanging them

**Status:** Accepted · **Date:** 2026-12 · Supersedes in [0029](0029-files-over-sftp.md): saving "in one step", overwriting by exchange, permissions of former versions and copies, and moving to another file system

## Context

0029 saved a file by putting a new one in its place. That is safe against a cut
connection, but the new file has none of what belongs to the old one except
owner and permissions: no access list (ACL), no extended attributes, no
security label, no other names (hard links).

SFTP cannot help. It neither copies these nor shows that they exist. With an
ACL, even the permissions it does show mean something else: the group part is
the upper limit for everyone on the list. A file that shows `rw-r--r--` may be
closed for a user who could read its replacement. So a warning cannot be
specific, and nobody would notice.

## Decision

**An existing file always stays the same file.** Its content is written into
it, by saving, uploading and copying alike. Everything else is kept by the
system itself, whatever it is and whatever file system it is on.

**Protection against half-written files** no longer comes from the exchange:

1. New and old content are first written completely into a directory only the signed-in user can enter, next to the file, and checked.
2. There must be room for the new content, and the open file must be the one that was looked at, with the content that was read.
3. The app writes down where that directory is, then writes into the file, cuts it to size and reads it back.
4. An error is undone at once with the old content; that this has begun is written down before. After a cut connection, or if the app was ended, the next connection looks at the file: the beginning of the new content followed by the rest of the old one is what a broken write leaves, and exactly that is finished (or undone, if the user cancelled or undoing had begun). Anything else was written by someone else and stays; the old content is then kept as a former version.

**Another user may own the directory** while root works in it, and swap every
name in the moment between two steps. Therefore:

- The files in the private directory have random names only the app knows. A forged directory does not have them, so nothing from it is ever used. Only an attempt that had begun to overwrite is recovered, and only if the directory is still the same and the file has the same owner: names seen before that help nobody.
- Before content goes into one of them, the app makes sure that it was created in the private directory. A directory that is not private is refused, except on file systems that choose the permissions themselves (`/etc/pve`).
- What is read to be kept comes from the open file, and only if that has the owner and permissions of the file looked at before.
- Copied directories get owner and permissions through an open handle, and only if they still have the unusual permissions the app made them with.

**Files over 8 MiB are not overwritten.** Writing takes too long, and both
contents have to fit twice. The app says so and offers to keep both.

**Moving replaces nothing.** Within a file system it stays a rename, which keeps
all attributes. To another file system the app only copies and leaves the
original, as deleting it would delete attributes the copy does not have.

**What is made from an existing file is private.** Former versions, a file that
is saved again after someone deleted it, and copies can only be opened by their
owner. For copies the user may choose the permissions of the original instead,
and is told why that could open them for more users.

New files and uploads under a new name get what the system gives new files,
including the ACL a directory hands on.

Rejected:

- **`getfacl`/`setfacl`, `cp --preserve` or `rsync` over SSH:** a shell with free text, often not installed, not allowed for SFTP-only users, and incomplete without root.
- **Refusing files with an ACL:** SFTP does not tell which these are.
- **`copy-data` of OpenSSH 9**, which would copy on the server: the library offers no public way to send it, and many servers do not have it. It would allow larger files later.
- **A warning with the old way:** see above.

## Consequences

- ACLs, extended attributes, labels, owner, permissions and hard links of overwritten files are kept, tested with real ones. Containers that mount a single file see the change.
- A program that reads the file in the moment it is written may see a part of it. The exchange did not have this. The same is true of `cp`, `scp`, `sftp` and most editors.
- If the connection breaks in that moment, the file is incomplete until the app connects again. Both contents are on the server meanwhile, in `.name.<random>.gatget.tmp`.
- Whoever may not write to the file cannot save it, also if they own the directory. Before, that replaced the file.
- A program that is running cannot be overwritten; the system refuses it.
- Linux takes file capabilities away when a file is written, as with every other program. That only takes rights away. The special permission bits are set again.
- Copied folders stay private where the server cannot open a folder to set its permissions. If the user asked for the permissions of the original, the app says so.
- Cutting a file that became shorter would take away a line another program adds in that moment. The app looks right before and then takes the change back; one round trip of the connection remains.
- In a directory where nothing can be created there is no protection. The user has to agree to that first, as before.
- Permissions for the group also apply to everyone on an ACL. The page for changing them says so.
