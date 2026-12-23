# ADR 0029: Files over SFTP

**Status:** accepted · 2026-12-23

## Context

Looking after a server often means changing one configuration file, fetching a
log or bringing a file over. So far that needed the terminal or a second app.
The app already has SSH hosts with checked host keys, stored credentials and
VPN connections (ADR 0008, 0014, 0024).

## Decision

**SFTP over the SSH hosts that are already there.** The same connection code,
the same question about a new host key, the same `SecretStore`, the same VPN.
Nothing is executed on the server and nothing is configured there: a server
without SFTP is said to have none, and the terminal keeps working. No new
dependency: `dartssh2` speaks SFTP.

**Reached where the host is:** a folder on each SSH host in the terminal tab,
the menu of an open SSH session, and an entry on a node or guest that has an
SSH host assigned. No tab of its own.

**Nothing is overwritten or deleted without an answer to exactly that.**

- Creating, renaming, copying and moving never overwrite. If a name exists, the app asks: keep both, overwrite (files only, never folders) or leave out.
- Deleting counts first. The question names path, number of files and folders, and size; more than 100 entries need the number typed. Exactly what was counted is deleted; what came later stays and is reported.
- Links are deleted, never followed. Paths the system needs and mounted file systems are refused.

**Text files are saved in one step.** The new content goes into a hidden file
next to the old one, in a directory only the signed-in user can enter. It gets
owner and permissions of the old one, is read back, and then takes its place (`posix-rename`). So a cut connection leaves either the old or
the new file. Before that, the file is compared with what was opened; a change
by someone else is shown instead of overwritten.

- The former version stays as `.name.<UTC time>.gatget.bak`: hidden and with an ending of its own, so directories such as `conf.d` do not read it. The app never deletes one by itself.
- If owner or permissions cannot be kept, or the directory is not writable, nothing is changed. The user may then agree to write into the file directly, and is told what that means.
- Limit 512 KiB; of larger files only the end is shown. Binary files are not opened. Line ends and a byte order mark stay.

**Transfers are streamed** in pieces of 32 KiB, one transfer after the other.
Uploads go into a hidden file as well and take their name only when they are
complete.
After an interruption, uploads and downloads go on where they stopped, a few
times by themselves and then when the user says so; a source that changed in
the meantime starts no mixture. Copies on the server go through the phone,
since SFTP has no command for it. A move to another file system is a copy
and a deletion afterwards, and is confirmed as that. Originals go only if
every copy has the full size and no original changed meanwhile.

**Other users of the server are not trusted.** A directory may belong to
someone who swaps names while root works in it.

- Owner, permissions and time of a file are set on the open file, never on its name.
- New content and copied folders are private from the first moment; final permissions come last.
- Before deleting and at every step of a copy, each directory must still be where it was at the start. What a copy reads must still have the owner and permissions that were counted. Going on with an upload needs the hidden directory and file of the user who made them.
- Names are shown with control characters, invisible characters and changes of the reading direction written out.
- A host that was edited to be another system gets nothing that was queued for the old one.

**No write is repeated on a guess.** If the answer to a change is lost, the
app says that it does not know, and the list is read again.

**The phone's storage only through Android's own pickers** (Storage Access
Framework): no storage permission, no access to anything the user did not
choose. Switching the server ends connections and transfers.

Rejected: `scp` or shell commands for copying and deleting (free text into a
shell, different on every system), a storage permission, a cache of opened
files on the phone (they often hold secrets), syntax highlighting (a
dependency for little use on a phone), a foreground service for transfers
(needs a permanent notification and more permissions; the screen stays on
instead).

## Consequences

- Transfers need the app in the foreground. If Android ends it, partial uploads stay as hidden `.gatget.tmp` directories.
- Exchanging a file gives it a new inode: hard links to it, ACLs and extended attributes are not kept. A file whose ACL is stricter than its permissions can become readable for more users, and SFTP does not even tell that there is an ACL. Also, a container that mounts this single file sees the old one until it restarts.
- The app acts with the rights of the SSH user. There is no `sudo`.
- Names that are not valid UTF-8 are shown but not changed.
- Servers without `posix-rename` need two steps for the exchange; if the connection breaks between them, the old content lies next to it in the hidden directory. The app remembers that place, also when it is closed, and puts the old file back when it connects the next time. If something else took the name meanwhile, the old file is kept as a former version.
- SFTP has no way to delete, to rename or to change a directory other than by name. Between the check and the step, a user with write access there has a few milliseconds to swap it. The same is true of `sftp` and `scp`.
- Mounted file systems are told apart by what `statvfs` says. Bind mounts of the same file system are not recognised, and servers without `statvfs` are named in the question before deleting.
