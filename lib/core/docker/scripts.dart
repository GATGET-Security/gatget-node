/// Shell scripts for Docker on managed systems.
///
/// The rules of `core/maintenance/scripts.dart` apply, plus these (ADR 0028):
///
/// * Everything goes through the `docker` command and the local socket of the
///   system itself, whatever context its configuration selects. Nothing is
///   opened to the network, installed or configured.
/// * Environment variables, commands and labels of containers may hold
///   passwords. They never leave the system; only [_inventory]'s fields do.
/// * An update keeps what it replaces: the old image gets a second name, or
///   the old container is kept, stopped. No image, volume, network or data is
///   deleted. `docker rm` only ever removes a container this job created and
///   that never ran, or the kept one when the user asks for exactly that.
/// * The registry is asked by the system, like for every pull. The app
///   itself never talks to a registry.
library;

import '../maintenance/scripts.dart';
import 'model.dart';

/// Shell parameters that name a container or a project.
String _unit(DockerUnit unit) {
  final id = unit.id;
  final valid = switch (unit.kind) {
    DockerUnitKind.container => isContainerId(id),
    DockerUnitKind.project => isProjectName(id),
  };
  if (!valid) throw ArgumentError.value(id, 'unit');
  return "KIND='${unit.kind.name}'\nUNIT='$id'";
}

String _ident(String ident) {
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(ident)) throw ArgumentError.value(ident, 'ident');
  return scriptParam('IDENT', ident);
}

/// Everything about Docker on a system: containers, images, volumes and
/// networks. Read-only. With [updates] the system also asks the registries
/// which image each used tag stands for now; nothing is downloaded.
String buildDockerInventoryScript({required bool updates}) =>
    wrapScript('UPDATES=${updates ? 1 : 0}\n$_env', '$_images\n$_inventory');

/// CPU, memory and I/O of running containers. Read-only.
String buildDockerStatsScript() => wrapScript(_env, r'''
kv proto 1
kv docker "$(docker_state)"
sec stats
timeout 30 docker stats --no-stream --no-trunc --format '{{.ID}}|{{.CPUPerc}}|{{.MemUsage}}|{{.MemPerc}}|{{.NetIO}}|{{.BlockIO}}|{{.PIDs}}' 2>/dev/null | head -n 500 | out
sec end
''');

/// The last lines a container wrote. Read-only.
String buildDockerLogsScript(String containerId, {int lines = 300}) =>
    wrapScript('${_unit(DockerUnit.container(containerId))}\nLINES_MAX=${lines.clamp(10, 2000)}\n$_env', r'''
kv proto 1
kv docker "$(docker_state)"
l=$(timeout 30 docker logs --timestamps --tail "$LINES_MAX" "$UNIT" 2>&1); kv rc "$?"
sec log
printf '%s\n' "$l" | tail -c 262144 | out
sec end
''');

/// Starts, stops or restarts a container or project, or removes the kept
/// former version of a container.
String buildDockerActionScript({required DockerUnit unit, required DockerAction action, required String ident}) =>
    wrapScript(
      '${_unit(unit)}\n${scriptParam('ACT', action.token)}\n${_ident(ident)}\n$_env',
      '$openJobHelper$_action',
    );

/// What an update of [unit] – or, with [restore], going back – would do.
/// Read-only; the digest stands for exactly this plan.
String buildDockerPlanScript(DockerUnit unit, {bool restore = false}) =>
    wrapScript('${_unit(unit)}\nACT=${restore ? 'restore' : 'update'}\n$_env', '$_images\n$_plan\n$_printPlan');

/// Runs the plan detached from the connection, with the same guarantees as a
/// package update (see `buildStartScript`).
String buildDockerJobScript({
  required DockerUnit unit,
  required String jobId,
  required String ident,
  required String planDigest,
  bool restore = false,
}) => buildJobScript(
  jobId: jobId,
  ident: ident,
  params: [scriptParam('PLAN', planDigest), _unit(unit), 'ACT=${restore ? 'restore' : 'update'}'],
  helpers: '$_env\n$_images\n$_plan',
  supported: r'''
P=docker
[ "$(docker_state)" = ok ] || { kv start unsupported; sec end; return; }
''',
  worker: _worker,
);

const _env = r'''
SOCK=/var/run/docker.sock
PATH=$PATH:/snap/bin
unset DOCKER_CONTEXT DOCKER_TLS DOCKER_TLS_VERIFY DOCKER_CERT_PATH DOCKER_DEFAULT_PLATFORM DOCKER_API_VERSION
unset COMPOSE_FILE COMPOSE_PROJECT_NAME COMPOSE_PROFILES COMPOSE_ENV_FILES
DOCKER_HOST=unix://$SOCK; DOCKER_CLI_HINTS=false; COMPOSE_PROGRESS=plain; COMPOSE_MENU=false
# Set, not unset: otherwise the .env of a project decides.
COMPOSE_REMOVE_ORPHANS=false
# Sign-ins for private registries lie there; a detached job has no HOME.
HOME=${HOME:-/root}
export PATH DOCKER_HOST DOCKER_CLI_HINTS COMPOSE_PROGRESS COMPOSE_MENU COMPOSE_REMOVE_ORPHANS HOME
docker_state() {
  # A Docker without root has its own socket, one for each user.
  own=
  for f in /run/user/*/docker.sock; do [ -S "$f" ] && own=$f; done
  if ! has docker; then
    if [ -S "$SOCK" ]; then echo no-cli
    elif [ -n "$own" ]; then echo rootless
    elif has podman; then echo podman
    else echo none; fi
    return
  fi
  case "$(docker --version 2>/dev/null)" in *[Pp]odman*) echo podman; return ;; esac
  if e=$(timeout 20 docker version --format '{{.Server.Version}}' 2>&1); then
    # Podman can also answer behind the socket of Docker.
    case "$(timeout 20 docker version --format '{{range .Server.Components}}{{.Name}} {{end}}' 2>/dev/null)" in
      *[Pp]odman*) echo podman ;;
      *) echo ok ;;
    esac
    return
  fi
  case "$e" in
    *'permission denied'*) echo denied ;;
    *) if [ ! -S "$SOCK" ] && [ -n "$own" ]; then echo rootless; else echo down; fi ;;
  esac
}
''';

/// What the registry has, and whether a container uses it.
const _images = r'''
T0=$(date +%s)
CACHE=
nl='
'
# Digest a tag stands for in its registry, or "!reason".
remote() {
  a=
  if has curl; then
    a=$(timeout 25 curl -q -sS --noproxy '*' --unix-socket "$SOCK" "http://localhost/distribution/$1/json" 2>&1)
    g=$(printf '%s' "$a" | sed -n 's/.*"digest":"\(sha256:[0-9a-f]\{64\}\)".*/\1/p' | head -n 1)
    if [ -n "$g" ]; then echo "$g"; return; fi
  fi
  # Uses the sign-ins stored on the system.
  if docker buildx version >/dev/null 2>&1; then
    a=$(timeout 40 docker buildx imagetools inspect --format '{{.Manifest.Digest}}' "$1" 2>&1)
    # Older versions ignore the format and print an overview.
    g=$(printf '%s\n' "$a" | sed -n 's/^\(Digest: *\)\{0,1\}\(sha256:[0-9a-f]\{64\}\)$/\2/p' | head -n 1)
    if [ -n "$g" ]; then echo "$g"; return; fi
  elif ! has curl; then
    echo '!tool'; return
  fi
  case "$(printf '%s' "$a" | tr 'A-Z' 'a-z')" in
    *toomanyrequests*|*'too many requests'*|*429*) echo '!limit' ;;
    *unauthorized*|*denied*|*'authentication required'*|*'no basic auth'*|*401*|*403*) echo '!auth' ;;
    *'not found'*|*'manifest unknown'*|*'no such manifest'*) echo '!missing' ;;
    *) echo '!network' ;;
  esac
}
# Name of a repository the way Docker shortens it.
familiar() {
  r=${1%%@*}
  case "${r##*/}" in *:*) r=${r%:*} ;; esac
  r=${r#index.docker.io/}; r=${r#docker.io/}; r=${r#library/}
  printf '%s' "$r"
}
image_id() { docker image inspect --format '{{.ID}}' "$1" 2>/dev/null; }
digests() { docker image inspect --format '{{range .RepoDigests}}{{println .}}{{end}}' "$1" 2>/dev/null; }
has_digest() { [ "$1" = "$2" ] || digests "$1" | grep -qF "@$2"; }
# Whether an image came from the registry its name points to. One built on
# this system may share its name with a stranger's image.
pulled_from() {
  case "$(docker image inspect --format '{{json .Identity}}' "$2" 2>/dev/null)" in
    *'"Pull"'*) ;;
    *'"Build"'*) return 1 ;;
  esac
  [ -z "$(docker image inspect --format '{{index .Config.Labels "com.docker.compose.project"}}' "$2" 2>/dev/null)" ] || return 1
  w=$(familiar "$1")
  for g in $(digests "$2"); do [ "$(familiar "$g")" = "$w" ] && return 0; done
  return 1
}
# Image name and image of a container: sets S (state), R (digest or reason)
# and FULL (name with tag).
image_state() {
  S= R= FULL=$1
  case "$1" in
    *@sha256:*) S=pinned; return ;;
    ''|sha256:*|*..*|[!A-Za-z0-9]*|*[!A-Za-z0-9._/:-]*) S=local; return ;;
  esac
  case "$2" in "sha256:$1"*) S=local; return ;; esac
  case "${1##*/}" in *:*) ;; *) FULL=$1:latest ;; esac
  if ! pulled_from "$FULL" "$FULL" && { [ -n "$(image_id "$FULL")" ] || ! pulled_from "$FULL" "$2"; }; then S=local; return; fi
  R=$(printf '%s\n' "$CACHE" | awk -v r="$FULL" '$1 == r { print $2; exit }')
  if [ -z "$R" ]; then
    if [ "$(($(date +%s) - T0))" -gt 200 ]; then R='!skipped'; else R=$(remote "$FULL"); fi
    CACHE="$CACHE$nl$FULL $R"
  fi
  case "$R" in '!'*) S=unknown; return ;; esac
  if has_digest "$2" "$R"; then S=current
  elif has_digest "$(image_id "$FULL")" "$R"; then S=pulled
  else S=update; fi
}
''';

const _inventory = r'''
kv proto 1
kv uid "$(id -u)"
kv ident "$(ident)"
kv now "$(date +%s)"
X=$(docker_state)
kv docker "$X"
if [ "$X" != ok ]; then sec end; return; fi
kv version "$(docker version --format '{{.Server.Version}}' 2>/dev/null)"
root=$(docker info --format '{{.DockerRootDir}}' 2>/dev/null)
kv root "$root"
kv driver "$(docker info --format '{{.Driver}}' 2>/dev/null)"
kv compose "$(docker compose version --short 2>/dev/null)"
sec space
df -Pk "${root:-/}" 2>/dev/null | tail -n 1 | out
rows() { grep '^{' | head -n "$1" | out; }
# An image can ask for any number of ports and volumes. Those of one
# container must not crowd out the others; published ports come first.
fair() { awk -F'"' -v n="$1" 'c[$4]++ < n'; }
ids=$(docker ps -aq --no-trunc 2>/dev/null | head -n 400)
each() { [ -n "$ids" ] && docker inspect --type container --format "$1" $ids 2>/dev/null; }
sec containers
each '{"id":{{json .ID}},"name":{{json .Name}},"ref":{{json .Config.Image}},"image":{{json .Image}},"state":{{json .State.Status}},"health":{{if .State.Health}}{{json .State.Health.Status}}{{else}}null{{end}},"exit":{{json .State.ExitCode}},"oom":{{json .State.OOMKilled}},"error":{{json (printf "%.300s" .State.Error)}},"created":{{json .Created}},"started":{{json .State.StartedAt}},"finished":{{json .State.FinishedAt}},"restarts":{{json .RestartCount}},"policy":{{json .HostConfig.RestartPolicy.Name}},"net":{{json .HostConfig.NetworkMode}},"privileged":{{json .HostConfig.Privileged}},"autoremove":{{json .HostConfig.AutoRemove}},"mem":{{json .HostConfig.Memory}},"cpus":{{json .HostConfig.NanoCPUs}},"project":{{if index .Config.Labels "com.docker.compose.config-hash"}}{{json (printf "%.200s" (index .Config.Labels "com.docker.compose.project"))}}{{else}}""{{end}},"service":{{json (printf "%.200s" (index .Config.Labels "com.docker.compose.service"))}},"oneoff":{{json (printf "%.10s" (index .Config.Labels "com.docker.compose.oneoff"))}},"files":{{json (printf "%.900s" (index .Config.Labels "com.docker.compose.project.config_files"))}},"swarm":{{json (printf "%.200s" (index .Config.Labels "com.docker.swarm.service.name"))}},"hass":{{json (printf "%.60s" (index .Config.Labels "io.hass.type"))}}}' | rows 400
sec ports
each '{{$c := .ID}}{{range $p, $b := .NetworkSettings.Ports}}{{if $b}}{{range $b}}{"c":{{json $c}},"port":{{json $p}},"ip":{{json .HostIP}},"host":{{json .HostPort}}}{{println}}{{end}}{{else}}{"c":{{json $c}},"port":{{json $p}}}{{println}}{{end}}{{end}}' | grep '^{' | awk '/"host":/ { print; next } { r[++n] = $0 } END { for (i = 1; i <= n; i++) print r[i] }' | fair 100 | rows 2000
sec mounts
each '{{$c := .ID}}{{range .Mounts}}{"c":{{json $c}},"type":{{json .Type}},"name":{{json .Name}},"src":{{json .Source}},"dst":{{json .Destination}},"rw":{{json .RW}}}{{println}}{{end}}' | grep '^{' | fair 100 | rows 2000
sec nets
each '{{$c := .ID}}{{range $n, $e := .NetworkSettings.Networks}}{"c":{{json $c}},"net":{{json $n}},"ip":{{json $e.IPAddress}}}{{println}}{{end}}' | rows 2000
sec images
docker image ls -q --no-trunc 2>/dev/null | sort -u | head -n 500 | xargs -r docker image inspect --format '{"id":{{json .ID}},"tags":{{json .RepoTags}},"created":{{json .Created}},"size":{{json .Size}},"os":{{json .Os}},"arch":{{json .Architecture}},"version":{{json (printf "%.100s" (index .Config.Labels "org.opencontainers.image.version"))}},"source":{{json (printf "%.300s" (index .Config.Labels "org.opencontainers.image.source"))}}}' 2>/dev/null | rows 500
sec volumes
docker volume ls -q 2>/dev/null | head -n 500 | xargs -r docker volume inspect --format '{"name":{{json .Name}},"driver":{{json .Driver}},"path":{{json .Mountpoint}},"created":{{json .CreatedAt}},"project":{{json (index .Labels "com.docker.compose.project")}}}' 2>/dev/null | rows 500
sec networks
docker network ls -q --no-trunc 2>/dev/null | head -n 200 | xargs -r docker network inspect --format '{"name":{{json .Name}},"driver":{{json .Driver}},"internal":{{json .Internal}},"subnets":"{{range .IPAM.Config}}{{.Subnet}} {{end}}","project":{{json (index .Labels "com.docker.compose.project")}}}' 2>/dev/null | rows 200
if [ "$UPDATES" = 1 ]; then
  kv updates 1
  sec remote
  each '{{.Config.Image}}|{{.Image}}' | sort -u | {
    while IFS='|' read -r ref img; do
      image_state "$ref" "$img"
      printf '%s|%s|%s|%s\n' "$ref" "$img" "$S" "$R"
    done
  } | out
fi
sec end
''';

const _action = r'''
kv proto 1
kv docker "$(docker_state)"
if [ "$(ident)" != "$IDENT" ]; then kv action wrong-system; sec end; return; fi
# As long as this runs, no update starts, and the other way round.
if [ "$(id -u)" = 0 ] && has flock; then
  umask 077
  if mkdir -p "$D" && [ ! -L "$D" ] && [ "$(stat -c %u "$D")" = 0 ] && chmod 700 "$D" && printf '' >"$D/lock"; then
    exec 9>"$D/lock"
    flock -n 9 2>/dev/null || { kv action busy; sec end; return; }
  fi
fi
if open_job >/dev/null; then kv action busy; sec end; return; fi
# The state is only readable for root; everyone sees that a job runs.
if [ "$(id -u)" != 0 ] && grep -qa '/var/lib/gatget-node/[^/]*[.]sh' /proc/[0-9]*/cmdline 2>/dev/null; then kv action busy; sec end; return; fi
cd /
case "$KIND $ACT" in
  'container start'|'container stop'|'container restart')
    r=$(docker "$ACT" "$UNIT" 2>&1); rc=$?
    ;;
  'container remove-kept')
    n=$(docker inspect --type container --format '{{.Name}} {{.State.Running}}' "$UNIT" 2>/dev/null)
    case "$n" in
      *'.gatget-previous false') r=$(docker rm "$UNIT" 2>&1); rc=$? ;;
      *) r='not a kept container'; rc=1 ;;
    esac
    ;;
  'project start'|'project stop'|'project restart')
    ids=$(docker ps -aq --no-trunc --filter "label=com.docker.compose.project=$UNIT" --filter label=com.docker.compose.oneoff=False --filter label=com.docker.compose.config-hash)
    if [ -z "$ids" ]; then r='no containers'; rc=1
    # Without a file, Compose takes the order from the containers.
    elif docker compose version >/dev/null 2>&1; then r=$(docker compose -p "$UNIT" "$ACT" 2>&1); rc=$?
    else r=$(docker "$ACT" $ids 2>&1); rc=$?; fi
    ;;
  *) r=unsupported; rc=1 ;;
esac
if [ "$rc" = 0 ]; then kv action ok; else kv action failed; fi
sec output
printf '%s\n' "$r" | tail -n 20 | out
sec end
''';

/// Finds out what an update (or going back) means for the unit. Sets
///
/// * `ITEMS`: `service|container|state|image name|image|S|R` per container,
/// * `BLOCKS`: reasons that rule it out,
/// * `DRIFT`: services whose definition changed since they were started,
/// * `ALSO`: further running services Compose would replace or restart,
/// * `RESTARTS`: pairs of a service and one it restarts with,
/// * `FIXED`: digest of everything that must stay as it is until the change,
/// * `TEXT`: everything the user's confirmation covers.
const _plan = r'''
block() { case " $BLOCKS " in *" $1 "*) ;; *) BLOCKS="$BLOCKS $1" ;; esac; }
label() { docker inspect --type container --format "{{index .Config.Labels \"$1\"}}" $2 2>/dev/null | sort -u; }
prev_image() { printf 'gatget-node/previous-compose:%s.%s' "$UNIT" "$1"; }
# Compose with exactly the files the project was started with.
dc() (
  cd "$WD" || exit 1
  n=$#
  set -f; IFS=,
  for f in $ENVF; do set -- "$@" --env-file "$f"; done
  for f in $FILES; do set -- "$@" -f "$f"; done
  IFS=' '
  while [ "$n" -gt 0 ]; do set -- "$@" "$1"; shift; n=$((n - 1)); done
  exec ${LIMIT:+timeout $LIMIT} docker compose -p "$UNIT" --project-directory "$WD" "$@"
)
# As many of each service as there are now.
scales() {
  for v in $UP; do
    c=$(printf '%s' "$ITEMS" | awk -F'|' -v s="$v" '$1 == s' | grep -c .)
    [ "$c" -le 1 ] || printf ' --scale %s=%s' "$v" "$c"
  done
}
# Lets Compose itself say what it would touch; $1 is an option for `up`.
# Compose without --dry-run does not replace networks or volumes either.
preview() {
  ALSO= SIDE=
  # It may wait forever for a service that only runs once.
  a=$(LIMIT=30; dc --dry-run up -d --no-build --pull never $1 $(scales) $UP </dev/null 2>&1)
  case $? in
    0) ;;
    # What it says until then still counts.
    *) case "$a" in *'unknown flag: --dry-run'*) return ;; esac; SIDE=preview ;;
  esac
  case "$a" in *"exists but doesn't match"*) block resources ;; esac
  printf '%s\n' "$a" | grep -qE 'Network .* (Remov|Recreat|Stopp)' && block resources
  ch="$DRIFT $(printf '%s' "$ITEMS" | awk -F'|' '$6 == "update" || $6 == "pulled" || $6 == "restore" { print $1 }' | tr '\n' ' ') "
  for w in $(printf '%s\n' "$a" | sed -nE 's/^.*Container ([a-zA-Z0-9][a-zA-Z0-9_.-]*) +(Recreate|Creat|Start|Stopping|Restarting|Remov).*$/\1/p' | sort -u); do
    # Between two of its own restarts: Compose starts it, as Docker would.
    case "$(docker inspect --type container --format '{{.State.Status}} {{.RestartCount}}' "$w" 2>/dev/null)" in
      *' 0'|'') ;;
      'running '*|'restarting '*)
        printf '%s\n' "$a" | grep -qE "Container $(printf '%s' "$w" | sed 's/[.]/[.]/g') +(Recreat|Creat|Stopp|Restart|Remov)" || continue ;;
    esac
    w=$(label com.docker.compose.service "$w" | grep . || label com.docker.compose.service "$(printf '%s' "$w" | sed 's/^[0-9a-f]\{12\}_//')")
    case "$ch" in *" ${w:-?} "*) continue ;; esac
    case " $UP " in *" ${w:-?} "*) case " $ALSO " in *" $w "*) ;; *) ALSO="$ALSO $w" ;; esac ;; *) SIDE=side-effects ;; esac
  done
  # Compose restarts these along with what they need, but only says so once
  # the new image is here.
  for k in 1 2 3 4 5; do
    for w in $RESTARTS; do
      case "$ch $ALSO " in *" ${w#*:} "*) ;; *) continue ;; esac
      case "$ch $ALSO " in *" ${w%%:*} "*) continue ;; esac
      case " $UP $MOVED " in *" ${w%%:*} "*) ALSO="$ALSO ${w%%:*}" ;; esac
    done
  done
  ALSO=$(for w in $ALSO; do echo "$w"; done | sort | tr '\n' ' ')
}
# `service:needed` for every dependency with `restart: true`, from the
# definition as Compose writes it out.
restarts() {
  { dc --profile '*' config 2>/dev/null || dc config 2>/dev/null; } | awk '
    /^[^ ]/ { top = $1; next }
    top != "services:" { next }
    /^  [^ ]/ { svc = $1; sub(/:$/, "", svc); key = ""; next }
    /^    [^ ]/ { key = $1; next }
    key == "depends_on:" && /^      [^ ]/ { dep = $1; sub(/:$/, "", dep); next }
    key == "depends_on:" && /^        restart: true$/ { gsub(/["\047]/, "", svc); gsub(/["\047]/, "", dep); print svc ":" dep }' |
    grep -E '^[a-zA-Z0-9._-]+:[a-zA-Z0-9._-]+$'
}
plan_project() {
  ids=$(docker ps -aq --no-trunc --filter "label=com.docker.compose.project=$UNIT" --filter label=com.docker.compose.oneoff=False --filter label=com.docker.compose.config-hash 2>/dev/null)
  if [ -z "$ids" ]; then block gone; return; fi
  FILES=$(label com.docker.compose.project.config_files "$ids")
  WD=$(label com.docker.compose.project.working_dir "$ids")
  ENVF=$(label com.docker.compose.project.environment_file "$ids")
  docker compose version >/dev/null 2>&1 || { block no-compose; return; }
  case "$FILES$WD$ENVF" in *"$nl"*) block files-differ; return ;; esac
  # Labels of an image end up on its containers. An image that brings these
  # could make the app run a file of its choice.
  for i in $(docker inspect --type container --format '{{.Image}}' $ids | sort -u); do
    [ -z "$(docker image inspect --format '{{index .Config.Labels "com.docker.compose.project.config_files"}}{{index .Config.Labels "com.docker.compose.project.working_dir"}}{{index .Config.Labels "com.docker.compose.project.environment_file"}}{{index .Config.Labels "com.docker.compose.config-hash"}}' "$i" 2>/dev/null)" ] ||
      { block untrusted; return; }
  done
  root=$(docker info --format '{{.DockerRootDir}}' 2>/dev/null)
  [ -n "$FILES" ] && [ -d "$WD" ] || { block files-missing; return; }
  o=$IFS; IFS=,; set -f
  for f in $FILES $ENVF; do
    case "$f" in /*) ;; *) block files-missing ;; esac
    [ -f "$f" ] && [ -r "$f" ] || block files-missing
    # Files containers can write to do not decide what runs here.
    case "$(readlink -f "$f" 2>/dev/null)" in "${root:-/var/lib/docker}"/*) block untrusted ;; esac
    TEXT="$TEXT${nl}file $f $(sha256sum <"$f" 2>/dev/null)"
  done
  set +f; IFS=$o
  [ -z "$BLOCKS" ] || return
  [ -f "$WD/.env" ] && TEXT="$TEXT${nl}env $(sha256sum <"$WD/.env" 2>/dev/null)"
  hashes=$(dc --profile '*' config --hash '*' 2>/dev/null) || hashes=$(dc config --hash '*' 2>/dev/null) || { block config; return; }
  UP= OFF= MOVED= USES=
  RESTARTS=$(restarts)
  # By now the name stands for another image here, e.g. one built again.
  # Compose would use it; such a service is left alone.
  moved() { p=$(image_id "$1"); [ -n "$p" ] && [ "$p" != "$img" ] && MOVED="$MOVED $svc"; }
  for i in $ids; do
    v=$(docker inspect --type container --format '{{.State.Status}}|{{index .Config.Labels "com.docker.compose.service"}}|{{index .Config.Labels "com.docker.compose.config-hash"}}|{{.Image}}|{{.Config.Image}}' "$i" 2>/dev/null)
    s=${v%%|*}; v=${v#*|}; svc=${v%%|*}; v=${v#*|}; h=${v%%|*}; v=${v#*|}; img=${v%%|*}; ref=${v#*|}
    case "$svc" in ''|[!a-zA-Z0-9]*|*[!a-zA-Z0-9._-]*) block name; return ;; esac
    # A replacement Compose had made when it was cut off, e.g. by a power
    # failure. The one it was made for still runs.
    if [ "$s" = created ] && [ -n "$(label com.docker.compose.replace "$i")" ]; then block leftover; return; fi
    if [ "$ACT" = restore ]; then
      p=$(image_id "$(prev_image "$svc")")
      case "${ref##*/}" in *:*) n=$ref ;; *) n=$ref:latest ;; esac
      if [ -n "$p" ] && [ "$p" != "$img" ]; then S=restore; R=$p; USES="$USES$n $p 1$nl"
      else
        USES="$USES$n $img 0$nl"
        S=current; R=
        # Going back must not bring something newer to another service.
        moved "$ref" && continue
      fi
      case "$s $S" in running*|restarting*|*' restore') ;; *) continue ;; esac
    else
      case "$s" in running|restarting) ;; *) OFF="$OFF $svc"; continue ;; esac
      image_state "$ref" "$img"
      case "$S" in update|pulled) ;; *) moved "$FULL" && continue ;; esac
    fi
    n=$(printf '%s\n' "$hashes" | awk -v s="$svc" '$1 == s { print $2; exit }')
    if [ -z "$n" ]; then block service-gone
    elif [ "$n" != "$h" ]; then case " $DRIFT " in *" $svc "*) ;; *) DRIFT="$DRIFT $svc" ;; esac; fi
    case " $UP " in *" $svc "*) ;; *) UP="$UP $svc" ;; esac
    ITEMS="$ITEMS$svc|$i|$s|$ref|$img|$S|$R$nl"
    TEXT="$TEXT${nl}hash $svc $h $n"
  done
  # Going back gives the name its former image, for every service that uses
  # it. One of them would silently get an older version than it has.
  [ -z "$(printf '%s' "$USES" | awk '{ if ($1 in i && i[$1] != $2) x[$1] = 1; i[$1] = $2; if ($3) r[$1] = 1 } END { for (n in x) if (n in r) print n }')" ] || block same-image
  [ -n "$ITEMS" ] || block stopped
  # Some of several alike are stopped: Compose would start or remove them.
  for v in $OFF; do case " $UP " in *" $v "*) block stopped ;; esac; done
  for v in $MOVED; do case " $UP " in *" $v "*) block side-effects ;; esac; done
  [ -z "$BLOCKS" ] || return
  # Dependencies stay as they are. Older versions of Compose then see a
  # changed definition; for them it is the other way round.
  NODEPS=--no-deps
  preview "$NODEPS"
  [ -z "$BLOCKS" ] || return
  if [ -n "$ALSO$SIDE" ]; then
    NODEPS=; preview
    if [ -n "$SIDE" ]; then NODEPS=--no-deps; preview "$NODEPS"; fi
  fi
  case "$SIDE" in '') ;; preview) block preview ;; *) block side-effects ;; esac
}
plan_container() {
  v=$(docker inspect --type container --format '{{.State.Status}}|{{.Name}}|{{.Image}}|{{.HostConfig.AutoRemove}}|{{.HostConfig.NetworkMode}}|{{len .HostConfig.Links}}|{{len .NetworkSettings.Networks}}|{{.Config.Image}}' "$UNIT" 2>/dev/null)
  if [ -z "$v" ]; then block gone; return; fi
  s=${v%%|*}; v=${v#*|}; NAME=${v%%|*}; NAME=${NAME#/}; v=${v#*|}; img=${v%%|*}; v=${v#*|}
  rm=${v%%|*}; v=${v#*|}; net=${v%%|*}; v=${v#*|}; links=${v%%|*}; v=${v#*|}; nets=${v%%|*}; ref=${v#*|}
  case "$NAME" in ''|[!a-zA-Z0-9]*|*[!a-zA-Z0-9_.-]*|*.gatget-*) block name; return ;; esac
  [ -z "$(label com.docker.compose.config-hash "$UNIT")" ] || { block compose; return; }
  for k in com.docker.swarm.service.id io.hass.type io.kubernetes.pod.uid; do
    [ -z "$(label "$k" "$UNIT")" ] || { block managed; return; }
  done
  PREV=$(docker inspect --type container --format '{{.ID}}' "$NAME.gatget-previous" 2>/dev/null)
  # Left by a change that was cut off. One that never ran holds nothing.
  for k in new swap; do
    case "$(docker inspect --type container --format '{{.State.StartedAt}}' "$NAME.gatget-$k" 2>/dev/null)" in
      ''|0001-*) ;;
      *) block leftover ;;
    esac
  done
  # Containers that use the network or processes of this one, or have a link
  # to it, would lose them.
  modes='{{.HostConfig.NetworkMode}}{{println}}{{.HostConfig.PidMode}}{{println}}{{.HostConfig.IpcMode}}'
  all=$(docker ps -aq --no-trunc)
  k=$(printf '%s' "$NAME" | sed 's/[.]/[.]/g')
  docker inspect --type container --format "$modes" $all 2>/dev/null | grep -qxE "container:($UNIT|$k)" && block shared-network
  docker inspect --type container --format '{{range .HostConfig.Links}}{{println .}}{{end}}' $all 2>/dev/null | grep -qE "^/?$k:" && block links
  if [ "$ACT" = restore ]; then
    [ -n "$PREV" ] || { block nothing; return; }
    S=restore; R=$(docker inspect --type container --format '{{.Image}}' "$PREV")
    TEXT="$TEXT${nl}previous $PREV"
  else
    [ -z "$PREV" ] || block kept
    has curl || block no-curl
    [ "$rm" = false ] || block autoremove
    [ "$links" = 0 ] || block links
    docker inspect --type container --format "$modes" "$UNIT" | grep -q '^container:' && block shared-network
    api=$(docker version --format '{{.Server.APIVersion}}' 2>/dev/null); api=${api#1.}
    [ "$nets" -le 1 ] || [ "${api%%.*}" -ge 44 ] || block networks
    for k in $(docker inspect --type container --format '{{range .NetworkSettings.Networks}}{{println .NetworkID}}{{end}}' "$UNIT"); do
      case "$(docker network inspect --format '{{.Driver}}' "$k" 2>/dev/null)" in macvlan|ipvlan) block networks ;; esac
    done
    # An unnamed volume requested this way cannot be carried over by name.
    docker inspect --type container --format '{{range .HostConfig.Mounts}}{{if eq (printf "%s" .Type) "volume"}}{{if not .Source}}unnamed{{end}}{{end}}{{end}}' "$UNIT" | grep -q unnamed && block volumes
    case "$s" in running|restarting) ;; *) block stopped; return ;; esac
    image_state "$ref" "$img"
  fi
  ITEMS="$NAME|$UNIT|$s|$ref|$img|$S|$R$nl"
}
plan() {
  ITEMS= BLOCKS= DRIFT= ALSO= TEXT="$ACT $KIND $UNIT"
  plan_"$KIND"
  if [ -n "$ITEMS" ] && ! printf '%s' "$ITEMS" | grep -qE '\|(update|pulled|restore)\|[^|]*$'; then block nothing; fi
  # One that keeps restarting is seen in either state.
  DIGEST=$(printf '%s\n%s\n%s\n' "$TEXT" "$(printf '%s' "$ITEMS" | sed 's/^\([^|]*|[^|]*\)|restarting|/\1|running|/')" "$ALSO" | sort | sha256sum | cut -c1-64)
  FIXED=$({ printf '%s\nalso %s\n' "$TEXT" "$ALSO"; printf '%s' "$ITEMS" | awk -F'|' '{ print $1, $2, $5, ($6 == "update" || $6 == "pulled" || $6 == "restore") }'; } | sort | sha256sum | cut -c1-64)
}
''';

const _printPlan = r'''
kv proto 1
kv uid "$(id -u)"
kv ident "$(ident)"
X=$(docker_state)
kv docker "$X"
if [ "$X" != ok ]; then sec end; return; fi
plan
kv digest "$DIGEST"
sec items
printf '%s' "$ITEMS" | out
sec blocks
for i in $BLOCKS; do echo "$i"; done | out
sec drift
for i in $DRIFT; do echo "$i"; done | out
sec also
for i in $ALSO; do echo "$i"; done | out
sec files
printf '%s\n' "$FILES" | tr ',' '\n' | grep . | out
sec space
df -Pk "$(docker info --format '{{.DockerRootDir}}' 2>/dev/null)" 2>/dev/null | tail -n 1 | out
sec end
''';

const _worker = r'''
[ "$(docker_state)" = ok ] || { st cause daemon; fin failed; }
plan
[ "$DIGEST" = "$PLAN" ] && [ -z "$BLOCKS" ] || fin plan-changed
due() { printf '%s' "$ITEMS" | awk -F'|' '$6 == "update" || $6 == "pulled" || $6 == "restore"'; }
total=$(due | grep -c .)
# Containers after the change; also written when it failed half way.
report() {
  case "$KIND" in
    project) now=$(docker ps -aq --no-trunc --filter "label=com.docker.compose.project=$UNIT" --filter label=com.docker.compose.oneoff=False --filter label=com.docker.compose.config-hash) ;;
    container) now=$(docker inspect --type container --format '{{.ID}}' "$NAME" 2>/dev/null) ;;
  esac
  { sec units; [ -n "$now" ] && docker inspect --type container --format '{{.Name}}|{{.State.Status}}|{{if .State.Health}}{{.State.Health.Status}}{{end}}|{{.State.ExitCode}}' $now | sed 's/^\///' | out; } >"$J.result" 2>/dev/null
}
bad() { st cause "$1"; report; fin failed; }
looks() { docker inspect --type container --format '{{.ID}} {{.State.Status}} {{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}} {{.RestartCount}}' "$1" 2>/dev/null; }
# Waits until the given containers run – and say so, if they have a health
# check. Those of a project that were not touched count as they were before.
# Sets BAD and WAIT.
settle() {
  st phase check
  b=$(date +%s)
  while :; do
    sleep 3
    BAD=0 WAIT=0 e=$(($(date +%s) - b))
    for i in $(settled_ids); do
      l=$(looks "$i")
      r=$(printf '%s\n' "$BEFORE" | awk -v i="$i" '$1 == i { print $4 }')
      if [ "$KIND" = project ]; then
        case "$nl$BEFORE$nl" in *"$nl$l$nl"*) continue ;; esac
        # Not touched, and in trouble before: says nothing about the change.
        case " $TOUCHED " in *" $i "*) ;; *)
          case "$(printf '%s\n' "$BEFORE" | awk -v i="$i" '$1 == i { print $2, $3, $4 }')" in
            ''|'running healthy '*|'running - 0') ;;
            *) continue ;;
          esac ;;
        esac
      fi
      case "${l#* }" in
        'running healthy '*) ;;
        'running - '*) [ "${l##* }" -le "${r:-0}" ] || BAD=1 ;;
        'running starting '*) WAIT=1 ;;
        *) BAD=1 ;;
      esac
    done
    [ "$e" -ge 10 ] && [ "$BAD$WAIT" = 00 ] && return
    [ "$e" -ge 40 ] && [ "$BAD" = 1 ] && return
    [ "$e" -ge 180 ] && return
  done
}
finish() {
  settle
  [ "$BAD" = 1 ] && bad unhealthy
  report
  [ "$WAIT" = 1 ] && st warn starting
  fin ok
}

if [ "$ACT" = update ]; then
  st phase pull
  k=0
  here=$(docker version --format '{{.Server.Os}}/{{.Server.Arch}}' 2>/dev/null)
  printf '%s' "$ITEMS" | awk -F'|' '$6 == "update" && !seen[$4]++' >"$J.progress"
  many=$(grep -c . "$J.progress")
  # Names of their own: at the end of the list, `read` empties them.
  while IFS='|' read -r w_svc w_id w_s w_ref w_img w_S w_R; do
    k=$((k + 1))
    st item "$k/$many $w_svc"
    case "${w_ref##*/}" in *:*) FULL=$w_ref ;; *) FULL=$w_ref:latest ;; esac
    old=$(image_id "$FULL")
    # Emulated on purpose: stay with that architecture.
    a=$(docker image inspect --format '{{.Os}}/{{.Architecture}}' "$w_img" 2>/dev/null)
    if [ -n "$a" ] && [ "$a" != "$here" ]; then docker pull --platform "$a" "$FULL"; else docker pull "$FULL"; fi || bad pull
    if ! has_digest "$(image_id "$FULL")" "$w_R"; then
      # Published in this very moment: not what the user confirmed.
      [ -n "$old" ] && docker tag "$old" "$FULL"
      fin plan-changed
    fi
  done <"$J.progress"
fi
rm -f "/var/lib/gatget-node/${JOB:?}.progress"
# The download may have taken long. Files and containers must still be the
# ones the user confirmed.
[ "$(plan >/dev/null; [ -n "$BLOCKS" ] || echo "$FIXED")" = "$FIXED" ] || fin plan-changed
BEFORE=$(for i in $(printf '%s' "$ITEMS" | cut -d'|' -f2) $PREV; do looks "$i"; done)
# Restarted along with others, but the same containers.
TOUCHED=$(for v in $ALSO; do printf '%s' "$ITEMS" | awk -F'|' -v s="$v" '$1 == s { print $2 }'; done | tr '\n' ' ')

if [ "$KIND" = project ]; then
  st phase recreate
  settled_ids() { for v in $UP; do docker ps -aq --no-trunc --filter "label=com.docker.compose.project=$UNIT" --filter "label=com.docker.compose.service=$v" --filter label=com.docker.compose.oneoff=False --filter label=com.docker.compose.config-hash; done; }
  due >"$J.progress"
  while IFS='|' read -r svc id s ref img S R; do
    case "${ref##*/}" in *:*) FULL=$ref ;; *) FULL=$ref:latest ;; esac
    if [ "$S" = restore ]; then docker tag "$R" "$FULL" || bad recreate; fi
    # The image that is replaced stays available under a second name.
    docker tag "$img" "$(prev_image "$svc")" || bad recreate
  done <"$J.progress"
  rm -f "/var/lib/gatget-node/${JOB:?}.progress"
  st item "$total/$total $UNIT"
  # Compose names unset variables. In an .env file with an unquoted `$` that
  # is a piece of a password, and this output goes to the app.
  exec 4>&1
  rc=$({ { dc up -d --no-build --pull never $NODEPS $(scales) $UP 2>&1; echo $? >&3; } |
    while IFS= read -r x; do case "$x" in *'variable is not set'*) ;; *) printf '%s\n' "$x" ;; esac; done >&4; } 3>&1)
  exec 4>&-
  [ "$rc" = 0 ] || bad recreate
  finish
fi

settled_ids() { docker inspect --type container --format '{{.ID}}' "$NAME"; }
st item "1/1 $NAME"
policy=$(docker inspect --type container --format '{{.HostConfig.RestartPolicy.Name}}{{if .HostConfig.RestartPolicy.MaximumRetryCount}}:{{.HostConfig.RestartPolicy.MaximumRetryCount}}{{end}}' "$UNIT")
for k in new swap; do
  case "$(docker inspect --type container --format '{{.State.StartedAt}}' "$NAME.gatget-$k" 2>/dev/null)" in 0001-*) docker rm "$NAME.gatget-$k" ;; esac
done
# Whatever step was reached: the container that ran before runs again under
# its name. $new is the other one.
undo() {
  trap '' TERM INT
  echo 'Going back to the previous container'
  {
    docker stop "$new"; docker update --restart no "$new"
    # A stop that was cut off goes on in the daemon: starting now would do
    # nothing, and then the container would end. This waits for it.
    docker stop "$UNIT"
    docker rename "$UNIT" "$NAME.gatget-swap"
    if [ "$ACT" = restore ]; then docker rename "$new" "$NAME.gatget-previous"
    else
      # Only what never ran is removed.
      case "$(docker inspect --type container --format '{{.State.StartedAt}}' "$new")" in
        0001-*) docker rm "$new" ;;
        *) docker rename "$new" "$NAME.gatget-new" ;;
      esac
    fi
    docker rename "$UNIT" "$NAME"
    docker update --restart "${policy:-no}" "$UNIT"
  } >/dev/null 2>&1
  docker start "$UNIT" && sleep 3 && [ "$(docker inspect --type container --format '{{.Name}} {{.State.Running}}' "$UNIT")" = "/$NAME true" ] && st undone 1
  bad start
}
# Exchanges the two. Only one of them ever starts on its own.
swap() {
  trap undo TERM INT
  docker stop "$UNIT" && docker rename "$UNIT" "$NAME.gatget-swap" && docker rename "$new" "$NAME" &&
    docker rename "$UNIT" "$NAME.gatget-previous" && docker update --restart no "$UNIT" &&
    docker update --restart "${policy:-no}" "$new" && docker start "$new" || undo
  trap 'fin interrupted' TERM INT
  finish
}
if [ "$ACT" = restore ]; then
  st phase recreate
  new=$PREV
  swap
fi

# A container of its own: made anew with the same settings from the new
# image. Everything stays on this system, since settings hold passwords.
st phase recreate
f() { docker inspect --type container --format "$1" "$UNIT"; }
g() { docker image inspect --format "$1" "$img"; }
q() { printf '%s' "$1" | tr '\n' ',' | sed 's/,*$//;s/^,*//'; }
# Lines of $1 that are not in $2: what was set for the container, not by
# the old image. The rest comes from the new image.
# Without another program: its arguments could be read by every user.
own() { printf '%s\n' "$1" | while IFS= read -r x; do case "$nl$nl$2$nl" in *"$nl$x$nl"*) ;; *) printf '%s\n' "$x" ;; esac; done; }
field() { x=$(f "{{json .Config.$1}}"); y=$(g "{{json .Config.$1}}" 2>/dev/null); [ "$x" = "$y" ] || BODY="$BODY,\"$1\":$x"; }
case "${ref##*/}" in *:*) FULL=$ref ;; *) FULL=$ref:latest ;; esac
BODY="{\"Image\":\"$FULL\""
# Docker resolves these two together: without a command of its own, the one
# of the image counts only with the entrypoint of the image.
pair() { a=$("$1" "{{json .Config.$2}}" 2>/dev/null); case "$a" in null|'[]') a= ;; esac; printf '%s' "$a"; }
x=$(pair f Entrypoint); y=$(pair f Cmd); w=$(pair g Cmd)
if [ "$x" != "$(pair g Entrypoint)" ] || { [ -z "$y" ] && [ -n "$w" ]; }; then
  # One empty word stands for "none"; null would mean the one of the image.
  if [ -z "$x" ]; then x='[""]'; fi
  BODY="$BODY,\"Entrypoint\":$x,\"Cmd\":${y:-null}"
elif [ "$y" != "$w" ]; then BODY="$BODY,\"Cmd\":$y"; fi
for x in User WorkingDir StopSignal; do field "$x"; done
for x in Domainname Tty OpenStdin StdinOnce; do BODY="$BODY,\"$x\":$(f "{{json .Config.$x}}")"; done
x=$(f '{{if .Config.StopTimeout}}{{json .Config.StopTimeout}}{{end}}'); [ -n "$x" ] && BODY="$BODY,\"StopTimeout\":$x"
x=$(f '{{if .Config.Healthcheck}}{{json .Config.Healthcheck}}{{end}}')
[ -n "$x" ] && [ "$x" != "$(g '{{if .Config.Healthcheck}}{{json .Config.Healthcheck}}{{end}}' 2>/dev/null)" ] && BODY="$BODY,\"Healthcheck\":$x"
x=$(f '{{.Config.Hostname}}')
case "$UNIT" in "$x"*) ;; *) BODY="$BODY,\"Hostname\":$(f '{{json .Config.Hostname}}')" ;; esac
t='{{range .Config.Env}}{{println (json .)}}{{end}}'
BODY="$BODY,\"Env\":[$(q "$(own "$(f "$t")" "$(g "$t")")")]"
t='{{range $k, $v := .Config.Labels}}{{json $k}}:{{json $v}}{{println}}{{end}}'
BODY="$BODY,\"Labels\":{$(q "$(own "$(f "$t")" "$(g "$t")")")}"
for y in ExposedPorts Volumes; do
  t="{{range \$k, \$v := .Config.$y}}{{json \$k}}:{}{{println}}{{end}}"
  BODY="$BODY,\"$y\":{$(q "$(own "$(f "$t")" "$(g "$t")")")}"
done
# Volumes the image asked for have no name in the settings. Without this the
# new container would start with empty ones.
host=$(f '{{json .HostConfig}}'); binds=$(f '{{json .HostConfig.Binds}}')
case "$host" in "{\"Binds\":$binds,"*) ;; *) echo 'unexpected settings'; bad recreate ;; esac
known=$({ f '{{range .HostConfig.Binds}}{{println .}}{{end}}' | cut -d: -f2; f '{{range .HostConfig.Mounts}}{{println .Target}}{{end}}'; } | sed 's#\(.\)//*$#\1#')
more=$(f '{{range .Mounts}}{{if eq (printf "%s" .Type) "volume"}}{{.Destination}}|{{if .RW}}{{json (printf "%s:%s" .Name .Destination)}}{{else}}{{json (printf "%s:%s:ro" .Name .Destination)}}{{end}}{{println}}{{end}}{{end}}' | while IFS= read -r x; do
  [ -n "$x" ] && { printf '%s\n' "$known" | grep -qxF -e "${x%%|*}" || printf '%s\n' "${x#*|}"; }
done)
binds=$(q "$(f '{{range .HostConfig.Binds}}{{println (json .)}}{{end}}' | grep .; printf '%s\n' "$more")")
old=$(f '{{json .HostConfig.Binds}}')
BODY="$BODY,\"HostConfig\":{\"Binds\":[$binds]${host#"{\"Binds\":$old"}"
t='{{$id := slice .ID 0 12}}{{range $n, $e := .NetworkSettings.Networks}}{{json $n}}:{"IPAMConfig":{{json $e.IPAMConfig}},"DriverOpts":{{json $e.DriverOpts}},"Aliases":[{{range $e.Aliases}}{{if ne . $id}}{{json .}},{{end}}{{end}}],"Links":{{json $e.Links}}@X@}{{println}}{{end}}'
api=$(docker version --format '{{.Server.APIVersion}}' 2>/dev/null); api=${api#1.}; api=${api%%.*}
more=
[ "$api" -ge 48 ] && f '{{range .NetworkSettings.Networks}}{{.GwPriority}}{{end}}' >/dev/null 2>&1 && more=',"GwPriority":{{json $e.GwPriority}}'
# An address set by hand is kept. Newer versions do not tell it from one
# made by Docker; the other container is stopped, so both can be kept.
if m=$(f '{{.Config.MacAddress}}' 2>/dev/null); then
  if [ -n "$m" ] && [ "$api" -lt 44 ]; then BODY="$BODY,\"MacAddress\":\"$m\""; fi
else m=any; fi
if [ -n "$m" ] && [ "$api" -ge 44 ]; then more="$more"',"MacAddress":{{json $e.MacAddress}}'; fi
t="${t%@X@*}$more${t#*@X@}"
BODY="$BODY,\"NetworkingConfig\":{\"EndpointsConfig\":{$(q "$(f "$t" | sed 's/,\],"Links"/],"Links"/')")}}}"
a=$(printf '%s' "$BODY" | curl -q -sS --noproxy '*' --unix-socket "$SOCK" -H 'Content-Type: application/json' --data-binary @- "http://localhost/containers/create?name=$NAME.gatget-new" 2>&1)
BODY= host=
new=$(printf '%s' "$a" | sed -n 's/.*"Id":"\([0-9a-f]\{64\}\)".*/\1/p')
if [ -z "$new" ]; then printf '%s\n' "$a" | head -c 2000; echo; bad recreate; fi
# Up to here nothing changed for the running container.
swap
''';
