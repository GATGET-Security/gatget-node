# Files of virtual machines through the QEMU guest agent: what is possible

*Investigated on 2026-12-25, measured on 2026-12-26 with the disposable VM of
`tool/pve/` (Debian, Proxmox VE 9 and 8 in a nested machine). Nothing of this is
in the app. Decision: [ADR 0038](../adr/0038-files-of-vms-stay-with-ssh.md).*

## The question

Files of containers open through their node since 0.11.0
([ADR 0036](../adr/0036-container-files-through-the-node.md)). Can the app do
the same for a VM, with the guest agent it uses for updates already?

## Answer in short

**It works, but not well enough to rely on.** SSH stays the way to the files of a VM.

A container is a process of the node, so the app can hold a pipe to a program inside
of it. A VM is another computer. The agent answers one request at a time, and an
answer that is too large takes it away for everybody.

What was built for the measurement: the VM's own `sftp-server`, kept running between
the requests by a small watchdog, and one `agent/exec` for each step. Folders, reading and
writing came out right to the last byte. Against it:

1. **An answer that is too large (from 2 MiB on 9, from 4 MiB on 8) fails, and the agent is gone for up to
   17 seconds.** Backups
   (freezing the file systems), a clean shutdown and the display of addresses use the same
   agent. In the first run it was still away when the next requests came.
2. **A lost answer cannot be asked for again.** Proxmox hands the result of a command out
   once. If the phone loses its connection right then, a write is *unknown* and a session
   is out of step.
3. **It stops whenever a backup starts:** while the file systems are frozen, commands are refused.
4. **Slow:** half a second for each step, 235–443 KiB/s down, 81–90 KiB/s up. 100 MB take about four
   to seven minutes down and 20 minutes up. SSH in a home network is typically many times faster (not measured here).
5. **It leaves something in the VM:** a process of root and a folder in `/run`, for up to
   two and a half minutes if the app vanishes. It also needs Perl or Python there.
6. **Always root (SYSTEM in Windows),** and nothing in the log of Proxmox: 0 of 50 tasks
   told of it. With SSH the account decides, and the VM writes down who came.

## Measured

| What | Result |
|---|---|
| All 256 byte values as text, in and out | unchanged on 8 and 9 |
| An empty command | 61–493 ms, one look for the answer is enough |
| Largest input | 64 KiB; more is refused (`Parameter verification failed`) |
| Largest answer | PVE 9: 1.5 MiB in 5.0–5.5 s works, 2 MiB does not (`got timeout`). PVE 8: 3 MiB in 6.1 s works, 4 MiB does not |
| Agent back after an answer of 4 / 8 / 17 MiB | PVE 9: 1.9–3.2 / 5.7–6.4 / 15.9–16.7 s. PVE 8: 0.5 / 0.6 / 4.0 s |
| Asking twice for an answer | the second time: `PID … does not exist` |
| 8 commands at once | all right, 0.9–3.0 s |
| All packets in one request, input closed at the end | useless: 0, 0, 0, 2, 0 of 8 answers. `sftp-server` leaves as soon as its input ends |
| The same, input held open for a second | 8 of 8, but no handle outlives the request |
| Session: start, `/etc` (145 entries), a folder with 2,000 files | 1.1–1.5 s, 1.4–1.6 s, 1.9–2.3 s |
| Session: read 20 MiB, 256 KiB to 1 MiB for each step | PVE 9: 66–87 s, PVE 8: 46–67 s, checksum right |
| Session: write 2 MiB, 44 KiB for each step | 23–25 s, checksum right |
| While the file systems are frozen | `guest-exec has been disabled`; goes on afterwards |
| Session left alone for 150 s | nothing left on 8 and 9. After an orderly end this was not seen: that question failed each time because of the idle connections (fixed in 0.12.0) |
| `agent/file-write` | 60 KiB at most; writes through a link into its target |
| `agent/file-read` of 20 MiB | breaks off (`Broken pipe` or no answer in time) |

The session took a second attempt: a minimal Debian has no `MIME::Base64`, so its program
had to do without. It was measured twice on version 9 and once
on version 8. The times are those of a slow nested machine; the limits are not.

Repeat it with `PVE_PROBE=1` and `tool/pve/vm_files_probe.dart`.

## What is simpler now instead

Setting up SSH for a VM takes its address from the agent already. Since 0.12.0:

- Addresses of bridges *inside* the VM (Docker, Podman, Kubernetes, libvirt) are left out. Mostly
  one remains, and nothing has to be chosen.
- If nobody answers at the saved address, the connection check compares it with the one
  Proxmox reports, and offers that. The user saves it, and confirms the host key again.

The account and its password or key remain. Putting a key into the VM through the
agent would do away with that step as well, but it would open a permanent way in as
root with a right that was given for updates. Not without a decision of its own.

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
A conclusion from how both work, written before the measurement:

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

- Worth a new look if Proxmox streams answers, or offers a channel to a program in the VM.
- "Get one known file" (`agent/file-read`) might be possible for small files, without the risks of
  writing. The size that is safe was not measured.

## Sources

1. Proxmox, [file-read with offset and count, applied February 2026](https://lore.proxmox.com/all/20260226123122.60418-1-info@ebner-markus.de) and the [first version with 16 MiB](https://pve.proxmox.com/pipermail/pve-devel/2018-June/032732.html).
2. Proxmox forum, [limits of file-read and file-write](https://forum.proxmox.com/threads/proxmox-api-file-read-file-write-limitations.105556/). The exact limit was not found.
3. QEMU, [`qga/commands.c`](https://qemu.googlesource.com/qemu/+/refs/heads/block/qga/commands.c).
4. Proxmox, [new privileges instead of `VM.Monitor`](https://lore.proxmox.com/all/20250717133711.84715-1-f.ebner@proxmox.com).
