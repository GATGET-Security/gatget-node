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
   - It is checked each time before the files open, not only when it is chosen: numbers of guests, names of nodes and addresses are all used again, and clones often share a host key. A host that proved to be the system has to prove it again.
   - If nobody can tell and the user confirmed the host, the app remembers what identified both: the MAC addresses and hardware UUID of the guest or the certificate of the node, and the host key. While they are the same, it does not ask again. After a change it asks, and says that the system looks different. If Proxmox does not answer, it asks as well.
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
- Opening the files of a system takes one more SSH command or connection than
  opening them from the Files tab.
- A confirmed host stays a decision of the user. If a clone with the same host
  key takes over its address, nothing tells: that takes an account that can
  prove it (a shell in a guest, root on a node). The same goes for a guest restored a second time with the
  same MAC addresses.
- An open page that lost its connection connects again to the same address and
  host key, without another proof.
- A path can say something about the user. Who does not want it to be kept
  switches the history off.
