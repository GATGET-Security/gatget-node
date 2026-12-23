# 0028 – Docker and Compose, inside the maintenance engine

**Status:** Accepted · **Date:** 2026-12 · Extends [0015](0015-maintenance-engine.md) and [0022](0022-consent-before-force.md)

## Context

Many homelabs run most of their software in Docker, inside containers and VMs
that the app maintains already. An image has no "update" the way a package
has: a newer image means a new container. The app can judge neither the data
nor the release notes of the software. Until now the app left Docker out
([research](../research/update-management.md#docker-and-compose)).

## Decision

**The same ways, the same job.** Docker is reached like packages: root
console, `pct exec`, SSH, guest agent, with the same proof of the system. An
update of containers is the detached job of ADR 0015 with its state directory,
lock, plan digest and history. So there is never a package update and a
container update at the same time, and a lost connection or answer means the
same as before.

**Only the local socket, through the `docker` command.** Scripts set
`DOCKER_HOST` to the socket of the system. Nothing is opened to the network,
no daemon setting is changed, and Docker or Compose is never installed. What
is missing is named.

**The unit is what a person maintains:** a Compose project as a whole, or a
container on its own.

**The system asks the registries,** with the sign-ins stored on it, and only
when the user looks for updates. The app itself contacts none (priority 3).
The digest of the used tag is compared; nothing is downloaded for that. Images
pinned to a digest and images built on the system are left alone.

**An update** is planned anew when the user opens it, shown, and confirmed.
The job makes the plan again and compares the digest, which covers images,
containers and the content of the Compose files. It pulls first and checks
that it got exactly the image that was confirmed. A download can take long, so
files and containers are compared once more; only then it touches containers. In the end the containers have to run, and be healthy where they
say so. Otherwise the result is a failure.

- *Compose:* `up -d --no-build --pull never --no-deps` with exactly the files
  the project was started with, for the running services. Before, Compose says
  itself what it would touch (`--dry-run`). Further running services are shown.
  A network or volume it would replace, or a container that is not running,
  rules the update out. A service whose image was built again on the system is
  left alone. Changes in the files
  since the last start are shown before. Files that a container could have
  written, or that an image names in its labels, are refused, because they
  would decide what root runs.
- *A container on its own* is made again through the API on the local socket
  with its settings. What came from the old image comes from the new one.
  Settings that cannot be carried over safely (`--rm`, links, networks or
  processes shared with others, macvlan networks, unnamed volumes requested by mount) rule an update out.

**The way back is part of every update.** Compose: the replaced image gets a
second name, `gatget-node/previous-compose:<project>.<service>`. On its own:
the old container stays, stopped, as `<name>.gatget-previous`. If the new one
does not even start, or the system shuts down in between, the old one is used
again at once, also when going back; nobody wants a container that cannot run.
Only one of the two ever starts on its own. If it runs badly, the user decides. Going back is
a job like an update, and keeps the version it leaves. It does not bring data
back; the app says so and offers a backup of the guest before.

**Start, stop and restart** use the lock of the jobs, so they never run next
to an update.

**Nothing is deleted.** No image, volume, network or data, and no
`--remove-orphans`, also when the `.env` of a project asks for it. `docker rm` is used for a container the job made that
never ran, and for a kept former version when the user removes exactly that.

**Secrets stay there.** Environment variables and commands of containers are
not read into the app, and not into files or arguments on the system.

**In the app** Docker has no tab of its own. It is an area of the maintenance
center, an entry on systems that have it, and one number together with the
packages: a system with newer images needs maintenance.

Rejected: the Docker API over TCP or SSH forwarding (a second way with full
rights next to the proven one), a helper container such as Watchtower (runs
all the time and updates without asking), `docker compose pull && up` typed
into a console (no plan, no check, no way back), deleting old images after an
update.

## Consequences

- Old images take up space until the user removes them on the system.
- Projects whose files are kept inside a tool (Portainer, Dockge in a volume) are shown and started or stopped, but updated there.
- Swarm services, Home Assistant and Kubernetes containers are shown as managed by their program.
- Podman and rootless Docker are recognised at most, not managed.
- A job that is cut off in the middle of a Compose project (power failure, shutdown) leaves the state Compose left. Compose itself continues from there; the app says "interrupted" and shows what runs.
- From Docker 29 on, a fixed MAC address cannot be told from a generated one. Both are carried over; the former container is stopped by then.
- An independent review before the first release found 16 weaknesses, most shown on a real Docker (networks replaced unseen, files changed during the download, failed ways back). A second independent check of the fixes found six of them incomplete: a preview that failed counted as harmless, going back could give a neighbour with the same image name an older version, a shutdown could leave the service down although the way back was reported. All are fixed, with tests against Docker 24, 28 and 29.
- A preview that does not run to its end rules the update out. Projects whose files use inline `configs` are affected with some versions of Compose.
- A power failure in the short moment of the exchange can leave a container stopped as `<name>.gatget-swap`. The app names it and changes nothing on its own.
- A container with `curl` missing on its system cannot be updated on its own; Compose projects can.
