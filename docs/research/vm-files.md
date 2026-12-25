# Files of virtual machines through the QEMU guest agent: what is possible

*As of 2026-12-25. An investigation only: nothing of this is in the app, and
nothing in here was measured. What comes from a source says so; what is a
conclusion says so too.*

## The question

Files of containers open through their node since 0.11.0
([ADR 0036](../adr/0036-container-files-through-the-node.md)). Can the app do
the same for a VM, with the guest agent it uses for updates already?

## Answer in short

**Not in the same way.** A container is a process of the node, so the app can
hold a pipe to a program inside of it. A VM is another computer. The agent
answers one request at a time, and none of its requests lists a folder.

- **Small and useful:** show and save *one known file*, up to 16 MiB for
  reading and some ten KiB for writing. That is not a file manager.
- **Possible, not proven:** run the VM's own `sftp-server` for a moment with
  each request (see "Packets in batches"). It would keep the rules for files the
  app has, and be slow.
- **Better today:** SSH in the VM. The app sets it up in a few taps, and the
  diagnosis of 0.11.0 says what is missing, by looking through the agent.

**Recommendation:** no file manager over the agent. First try "packets in
batches" with a disposable VM. If it holds, offer it for looking, downloading and
small changes only.

## What the agent offers

| Request | Limits | For files |
|---|---|---|
| `agent/file-read` | 16 MiB per call [1]. Since February 2026 with offset and count [1]; older servers give only the beginning | read one file whose path is known |
| `agent/file-write` | about 40 KiB seen by a user on 7.1 [2]; replaces the file at once | no: a break in between leaves half a file, owner and access list are not looked at |
| `agent/exec` with `input-data`, `agent/exec-status` | input is handed over once at the start, output is there when the program has ended, 16 MiB each for output and errors [3] | commands, or packets in batches |
| `fsfreeze`, `get-fsinfo` | – | which file systems there are |

No request lists a folder, renames, deletes, or changes an owner. All of that needs
`exec`, that is, commands. Commands with paths in them are what ADR 0029 and 0034 rejected.

## Packets in batches

`sftp-server` reads packets from its input and answers on its output. It does not
mind if all packets of a step come at once. So one step of the app could be one
`agent/exec` of `sftp-server`, with the packets as input and the answers as output.
A conclusion from how both work, **not tried**:

- **For:** the same protocol, no path in a command line, no guessing of output.
  The handles, checks and attributes of SFTP stay.
- **Against:** a handle does not outlive its step. The app protects a file by keeping
  it open between looking and writing (ADR 0031). Within one batch the
  answers are not known yet, so the check "is this still the same file?" cannot stand
  before the write. **Saving safely is not possible with that alone**; new
  files in a private folder and a rename at the end would be.
- **Binary data:** the API takes text. Whether every byte survives input and output
  unchanged has to be measured first; if not, it ends here, because SFTP is binary.
- **Speed:** each step starts a program and asks for its end at least once. A
  folder may take a second, a large file minutes.

## Rights

An API token is enough, unlike with containers. Up to Proxmox VE 8 the right is
`VM.Monitor`; version 9 has `VM.GuestAgent.FileRead`, `.FileWrite` and
`.Unrestricted`, the last one for `exec` [4]. Whoever has
`.Unrestricted` is root in the VM. `.FileRead` alone would allow a real
"look only", decided by the server.

## Risks

1. Inside the VM the agent is root (Linux) or SYSTEM (Windows). A mistake reaches everything.
2. Some systems switch requests off (Red Hat and its relatives block `exec` and the
   file requests in the settings of the agent; from memory, not looked at).
3. The answer comes from the VM: as untrusted as any other server.
4. Big answers go through the API process of the node and are held in memory.
5. A lost answer to a write is *unknown*. Repeating is not allowed (ADR 0015).
6. Windows: other paths, other rights; `sftp-server` only with the optional OpenSSH server.

## Also considered

- **Disk of the VM on the node** (`qemu-nbd`, `guestmount`): two systems on one
  file system damage it. Never while the VM runs.
- **vsock** to an `sftp-server` in the VM: a real pipe, but needs an
  additional device and a service in the VM: a change to foreign systems.
- **Serial console:** a terminal is no way for the content of files.
- **`file-restore`** reads files from backups on a Proxmox Backup Server, for
  containers and VMs alike. Useful for "get one file back", a topic of its own.

## If it is looked at again

1. Measure with the disposable VM of `tool/pve/`: do all 256 byte values survive `input-data`
   and `out-data`? Time per step, largest input, several steps at once.
2. Only if so: a `RemoteFs` over batches, for looking and downloading, and new files.
3. An ADR of its own that says which of the promises of ADR 0031 do not hold there.

## Sources

1. Proxmox, [file-read with offset and count, applied February 2026](https://lore.proxmox.com/all/20260226123122.60418-1-info@ebner-markus.de) and the [first version with 16 MiB](https://pve.proxmox.com/pipermail/pve-devel/2018-June/032732.html).
2. Proxmox forum, [limits of file-read and file-write](https://forum.proxmox.com/threads/proxmox-api-file-read-file-write-limitations.105556/). The exact limit was not found.
3. QEMU, [`qga/commands.c`](https://qemu.googlesource.com/qemu/+/refs/heads/block/qga/commands.c).
4. Proxmox, [new privileges instead of `VM.Monitor`](https://lore.proxmox.com/all/20250717133711.84715-1-f.ebner@proxmox.com).
