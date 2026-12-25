# ADR 0036: Files of containers through their node

**Status:** accepted · 2026-12-25 · Makes one exception to
[0029](0029-files-over-sftp.md) ("no command on the server"): the one fixed
command described here. Everything else in 0029, 0031 and 0034 stays.

## Context

Every container needed an SSH server and an account of its own before the app
could show its files. The owner asked for full file management, reading *and*
writing, through the SSH access to the Proxmox host. What is possible was
investigated and measured before: [container-files.md](../research/container-files.md).
Its advice to begin with reading only was not followed, on the owner's wish; what
it demanded before writing (a clean end, a security review) was done first.

## Decision

1. **SFTP with the container's own server, started inside the container.** The
   app opens no path on the node, so a link in a container cannot lead to a file of the
   node. All of `FileOperations` works unchanged: safe saving, former
   versions, trash, access lists, archives, copies between systems.
2. **One fixed command.** A small program in Perl (which Proxmox itself needs)
   is sent along; only the name of the node, the number, the marks of the container and a
   time limit are put in, each checked against a narrow pattern. No path, no name
   of a file, nothing typed. Nothing is written to the node.
3. **What the program does.** It looks whether the container is on this node, is the
   expected one and is running; starts `pct exec <number> -- sftp-server` with an empty
   environment and pipes of its own; passes the bytes on; looks **a second time**
   before the first answer goes out, so a container exchanged during the start
   gives nothing; and **ends everything it started** when the app closes, is cut
   off or says nothing for two minutes (the app reports every 25 seconds). That settles the
   leftover processes seen on 8.4.
4. **Which container it is.** The MAC addresses of its network cards, from the server's
   configuration, are compared on the node each time. Only without a card the name of its
   disk counts, which is used again with the number: the app says so and asks once.
   A different container under a known number starts without tabs, history or favorites.
   The machine at the other end proves to be the node with its certificate, on the same
   connection, before each session (ADR 0015, 0032).
5. **Off until switched on, per server,** after a page about the risks and a tick.
   Then no warnings for everyday work: a small sign shows the rights of root. Questions come
   where something can break:
   - overwriting and deleting, as before, with system and full path
   - files the system or the sign-in depends on (`CriticalPath`, a help against
     slips and not complete), also for SSH hosts: changing, moving, replacing them,
     putting something there, or a folder that holds them. A folder counts as a home
     with keys if `.ssh` lies directly in it, not if it is further down
   - deleting such a file, or more than 100 entries: the name or number has to be typed
   - mounted storage: named, and not deleted across its border (ADR 0029)
6. **Both ways stay.** An SSH host of its own can have fewer rights and goes
   first where it was assigned. "Via Proxmox" is one tap away, and back.
7. **SSH diagnosis on request only.** Step by step: name, port, greeting, sign-in, SFTP.
   What the server offers comes from its own refusal. Reasons it does not give are
   named as possibilities. A look *inside* the system (is a server installed, running,
   which rules) goes through the update access and only reads.

Rejected: `/proc/<pid>/root`, `pct mount` (links lead to the node), `pct pull`/`push`,
commands with paths, installing `sftp-server` (changes foreign systems), a helper
file on the node (would have to be kept up to date and removed), beginning with reading
only (see above), asking before every write (nobody reads the tenth question).

## Consequences

- **Whoever has the unlocked phone has root in every container.** The access to
  the node allowed that before; now it is two taps. The app lock matters more.
- The rights in the container cannot be limited this way.
- Only running containers with `sftp-server`. The app names what is missing.
- A migration or a restart ends the session. The next one asks the node again; unfinished
  transfers go on as after any lost connection.
- Proxmox writes no task for it. The program leaves a line in the log of the node
  when it opens and closes (number of the container, no paths).
- VMs: no counterpart, see [vm-files.md](../research/vm-files.md).

## Review

An independent agent tried to break it before the release: nine findings, the
worst an older kind of mistake in the new owner change (the name could be exchanged
for `/etc/passwd` between the look and the change; proven, fixed: the open file is
compared, with size and time). The check of the fixes found one more of that kind:
changing permissions by name, for what cannot be opened. That now only happens
where nobody else can exchange the name. All are fixed with tests.
