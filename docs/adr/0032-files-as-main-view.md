# ADR 0032: Files as a main view, storage in the overview

**Status:** accepted · 2026-12-24 · Supersedes "No tab of its own" in
[0029](0029-files-over-sftp.md) and the list of tabs in
[0021](0021-maintenance-as-main-view.md)

## Context

The file manager was reached through a folder icon at an SSH host in the
terminal. Whoever did not know it did not find it, and there was no place for
favorites, files opened before and running transfers of more than one host.
The storage tab, one of five, is looked at when something is wrong; the
overview tells about that anyway. In the long run the app is to look after
more than Proxmox: Linux machines, Docker and other systems.

## Decision

1. **Tabs:** Overview, Instances, Maintenance, Terminal, Files.
2. **Storage and backups are pages below the overview.** They have a section
   there with the space used and the last backup. The load card and the
   alerts about disks and storages lead there too. The pages themselves are
   the same as before.
3. **The first page of Files belongs to no Proxmox server.** It shows saved
   SSH hosts, quick access, favorites, files opened last and transfers. It connects to
   nothing by itself and works when the Proxmox server does not answer.
4. **One list of SSH hosts.** Terminal and Files show the same one with the
   same credentials, and each leads to the other. There is no second kind of
   connection to look after.
5. **Two places for the same host.** The tab keeps where the user was. From a
   node, a guest or the terminal the files open above the tabs, and back
   leads to that page. They share the connection, not the directory.
6. **A node, VM or container can have an SSH host for files.** Without a choice, the
   one of maintenance is proposed, and checked in the same way before it is used. The choice is stored apart, since the
   account needs no root rights here and maintenance must not use one that
   did not prove what it is.
   - The app compares the certificate of the node, or the MAC addresses of the guest, with what Proxmox says. Another machine is refused.
   - An account without a shell or the rights to show that cannot prove it, neither can a system that shows nothing to compare (BSD). Then the user is told so, and decides.
   - The choice ends when the SSH host is changed to another address, or when the app deletes the guest.
   - Numbers of guests and names of nodes are used again. So the app also remembers what identified the system: the MAC addresses and the hardware UUID of a guest, the certificate of a node. It compares them each time before the files open. Without a match the host has to prove itself again, or the user confirms it, after being told that the system changed. If Proxmox does not answer, nothing is assumed either.
   - The app does not offer root for this, enables no SSH and configures nothing on the server.
7. **The history is a list of places:** host, path and time of up to 30 text
   files that were opened. It holds no content, stays on the phone (the app has no
   backups), and can be cleared or switched off. Deleting an SSH host, or
   changing where it leads, removes its entries. The demo keeps none.
8. **Quick access shows only what is there.** After connecting, the app asks for ten
   well-known directories and remembers which exist.

**Room for more:** pages and rules know only `RemoteFs` and `FileConnection`,
not SSH. Assignments use the same keys for systems as maintenance and Docker.
Another protocol or kind of system needs a new implementation of these, not
another file manager.

Rejected: a sixth tab (too narrow at 320 dp), storage in the settings (it is
no setting), looking for SSH servers in the network, connecting to all hosts
to show whether they are reachable (asks for passwords, needs battery and
data), remembering folders that were visited.

## Consequences

- Storage takes one tap more than before.
- The proof is made when the host is assigned and when the system looks
  different. In between, the marks from Proxmox and the host key make sure
  that both ends are the same. Changing all network devices of a container,
  or a renewed node certificate, means one more proof.
- Two guests restored from the same backup without new addresses have the
  same marks and the same host key. Nothing tells them apart.
- A path can say something about the user. Who does not want it to be kept
  switches the history off.
