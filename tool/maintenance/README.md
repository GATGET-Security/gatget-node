# Trying the maintenance scripts

The app sends the shell scripts of `lib/core/maintenance/scripts.dart` to
managed systems. `print_script.dart` prints them, so they can be tried in a
**disposable** container. Never point this at a system you care about.

```bash
docker run -d --name gn-test ubuntu:24.04 sleep infinity
gn() { dart run tool/maintenance/print_script.dart "$@" | docker exec -i gn-test /bin/sh -s; }

gn check-refresh            # package lists, plan, digest, identity
gn start 0123456789abcdef <ident> <digest>
gn status 0123456789abcdef  # repeat until "result=" appears
gn readiness                # facts for a release upgrade
gn identity
```

Worth repeating after changes to the scripts:

- a plan that changed after the check (`plan-changed`, nothing installed),
- a second start with the same id (`duplicate`) and another id (`active`),
- another package manager holding the lock (`busy`), and package lists that
  change while a job waits for it (`plan-changed`),
- `APT::Get::Assume-Yes "true"` in `/etc/apt/apt.conf.d`: a check must not
  install anything,
- `docker restart gn-test` while a job runs (reported as interrupted),
- half a script piped to `sh` (syntax error, nothing runs).

## The whole way through SSH

`ssh_e2e.sh` starts a disposable container with an SSH server, a node
certificate and a stand-in for `pct`, and runs the real backend of the app
against it: rights and identity checks, `pct exec`, an installation whose
connection is cut right after the start, and finding that job again.

```bash
tool/maintenance/ssh_e2e.sh
```

It connects to 127.0.0.1:2222 only and is not part of CI.

## The way through the Proxmox console

`console_e2e.sh` does the same without SSH: the original
`proxmox-termproxy` with a root login shell, and the app's own terminal
connection in front of it. Build `proxmox-termproxy` from the Proxmox source
(repository `pve-xtermjs`) and pass its path:

```bash
TERMPROXY=/path/to/proxmox-termproxy tool/maintenance/console_e2e.sh
```

## Restarts

Needs a disposable container with systemd as its first process:

```bash
gn boot                     # identity, boot id, what stands in the way
gn restart <ident> <boot>   # restarts the container
```

Worth repeating: a wrong identity (`wrong-system`), the boot id from before
an earlier restart (`other-boot`), a running `dpkg` and `systemd-inhibit`
(`busy`). In these cases nothing may restart.
