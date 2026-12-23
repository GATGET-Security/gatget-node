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
    wrapScript('${_unit(unit)}\n${scriptParam('ACT', action.token)}\n${_ident(ident)}\n$_env', _action);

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
unset COMPOSE_FILE COMPOSE_PROJECT_NAME COMPOSE_PROFILES COMPOSE_ENV_FILES COMPOSE_REMOVE_ORPHANS
DOCKER_HOST=unix://$SOCK; DOCKER_CLI_HINTS=false; COMPOSE_PROGRESS=plain; COMPOSE_MENU=false
# Sign-ins for private registries lie there; a detached job has no HOME.
HOME=${HOME:-/root}
export PATH DOCKER_HOST DOCKER_CLI_HINTS COMPOSE_PROGRESS COMPOSE_MENU HOME
docker_state() {
  if ! has docker; then
    if [ -S "$SOCK" ]; then echo no-cli; else echo none; fi
    return
  fi
  case "$(docker --version 2>/dev/null)" in *[Pp]odman*) echo podman; return ;; esac
  if e=$(timeout 20 docker version --format '{{.Server.Version}}' 2>&1); then echo ok; return; fi
  case "$e" in *'permission denied'*) echo denied ;; *) echo down ;; esac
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
    g=$(printf '%s\n' "$a" | grep -E '^sha256:[0-9a-f]{64}$' | head -n 1)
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
ids=$(docker ps -aq --no-trunc 2>/dev/null | head -n 400)
each() { [ -n "$ids" ] && docker inspect --type container --format "$1" $ids 2>/dev/null; }
sec containers
each '{"id":{{json .ID}},"name":{{json .Name}},"ref":{{json .Config.Image}},"image":{{json .Image}},"state":{{json .State.Status}},"health":{{if .State.Health}}{{json .State.Health.Status}}{{else}}null{{end}},"exit":{{json .State.ExitCode}},"oom":{{json .State.OOMKilled}},"error":{{json (printf "%.300s" .State.Error)}},"created":{{json .Created}},"started":{{json .State.StartedAt}},"finished":{{json .State.FinishedAt}},"restarts":{{json .RestartCount}},"policy":{{json .HostConfig.RestartPolicy.Name}},"net":{{json .HostConfig.NetworkMode}},"privileged":{{json .HostConfig.Privileged}},"autoremove":{{json .HostConfig.AutoRemove}},"mem":{{json .HostConfig.Memory}},"cpus":{{json .HostConfig.NanoCPUs}},"project":{{json (index .Config.Labels "com.docker.compose.project")}},"service":{{json (index .Config.Labels "com.docker.compose.service")}},"oneoff":{{json (index .Config.Labels "com.docker.compose.oneoff")}},"files":{{json (printf "%.900s" (index .Config.Labels "com.docker.compose.project.config_files"))}},"swarm":{{json (index .Config.Labels "com.docker.swarm.service.name")}},"hass":{{json (index .Config.Labels "io.hass.type")}}}' | rows 400
sec ports
each '{{$c := .ID}}{{range $p, $b := .NetworkSettings.Ports}}{{if $b}}{{range $b}}{"c":{{json $c}},"port":{{json $p}},"ip":{{json .HostIP}},"host":{{json .HostPort}}}{{println}}{{end}}{{else}}{"c":{{json $c}},"port":{{json $p}}}{{println}}{{end}}{{end}}' | rows 2000
sec mounts
each '{{$c := .ID}}{{range .Mounts}}{"c":{{json $c}},"type":{{json .Type}},"name":{{json .Name}},"src":{{json .Source}},"dst":{{json .Destination}},"rw":{{json .RW}}}{{println}}{{end}}' | rows 2000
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
o=$(cat "$D/current" 2>/dev/null)
if [ -n "$o" ] && [ -r "$D/$o.state" ] && ! grep -q '^end=' "$D/$o.state"; then
  q=$(sed -n 's/^pid=//p' "$D/$o.state" | tail -n 1)
  if [ -n "$q" ] && grep -qa "$o" "/proc/$q/cmdline" 2>/dev/null; then kv action busy; sec end; return; fi
fi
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
    ids=$(docker ps -aq --no-trunc --filter "label=com.docker.compose.project=$UNIT" --filter label=com.docker.compose.oneoff=False)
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
  exec docker compose -p "$UNIT" --project-directory "$WD" "$@"
)
plan_project() {
  ids=$(docker ps -aq --no-trunc --filter "label=com.docker.compose.project=$UNIT" --filter label=com.docker.compose.oneoff=False 2>/dev/null)
  if [ -z "$ids" ]; then block gone; return; fi
  FILES=$(label com.docker.compose.project.config_files "$ids")
  WD=$(label com.docker.compose.project.working_dir "$ids")
  ENVF=$(label com.docker.compose.project.environment_file "$ids")
  docker compose version >/dev/null 2>&1 || { block no-compose; return; }
  case "$FILES$WD$ENVF" in *"$nl"*) block files-differ; return ;; esac
  # Labels of an image end up on its containers. An image that brings these
  # could make the app run a file of its choice.
  for i in $(docker inspect --type container --format '{{.Image}}' $ids | sort -u); do
    [ -z "$(docker image inspect --format '{{index .Config.Labels "com.docker.compose.project.config_files"}}{{index .Config.Labels "com.docker.compose.project.working_dir"}}{{index .Config.Labels "com.docker.compose.project.environment_file"}}' "$i" 2>/dev/null)" ] ||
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
  UP=
  for i in $ids; do
    v=$(docker inspect --type container --format '{{.State.Status}}|{{index .Config.Labels "com.docker.compose.service"}}|{{index .Config.Labels "com.docker.compose.config-hash"}}|{{.Image}}|{{.Config.Image}}' "$i" 2>/dev/null)
    s=${v%%|*}; v=${v#*|}; svc=${v%%|*}; v=${v#*|}; h=${v%%|*}; v=${v#*|}; img=${v%%|*}; ref=${v#*|}
    case "$svc" in ''|[!a-zA-Z0-9]*|*[!a-zA-Z0-9._-]*) block name; return ;; esac
    if [ "$ACT" = restore ]; then
      p=$(image_id "$(prev_image "$svc")")
      if [ -n "$p" ] && [ "$p" != "$img" ]; then S=restore; R=$p; else S=current; R=; fi
      case "$s $S" in running*|restarting*|*' restore') ;; *) continue ;; esac
    else
      case "$s" in running|restarting) ;; *) continue ;; esac
      image_state "$ref" "$img"
    fi
    n=$(printf '%s\n' "$hashes" | awk -v s="$svc" '$1 == s { print $2; exit }')
    if [ -z "$n" ]; then block service-gone
    elif [ "$n" != "$h" ]; then case " $DRIFT " in *" $svc "*) ;; *) DRIFT="$DRIFT $svc" ;; esac; fi
    case " $UP " in *" $svc "*) ;; *) UP="$UP $svc" ;; esac
    ITEMS="$ITEMS$svc|$i|$s|$ref|$img|$S|$R$nl"
    TEXT="$TEXT${nl}hash $svc $h $n"
  done
  [ -n "$ITEMS" ] || block stopped
}
plan_container() {
  v=$(docker inspect --type container --format '{{.State.Status}}|{{.Name}}|{{.Image}}|{{.HostConfig.AutoRemove}}|{{.HostConfig.NetworkMode}}|{{len .HostConfig.Links}}|{{len .NetworkSettings.Networks}}|{{.Config.Image}}' "$UNIT" 2>/dev/null)
  if [ -z "$v" ]; then block gone; return; fi
  s=${v%%|*}; v=${v#*|}; NAME=${v%%|*}; NAME=${NAME#/}; v=${v#*|}; img=${v%%|*}; v=${v#*|}
  rm=${v%%|*}; v=${v#*|}; net=${v%%|*}; v=${v#*|}; links=${v%%|*}; v=${v#*|}; nets=${v%%|*}; ref=${v#*|}
  case "$NAME" in ''|[!a-zA-Z0-9]*|*[!a-zA-Z0-9_.-]*|*.gatget-*) block name; return ;; esac
  [ -z "$(label com.docker.compose.project "$UNIT")" ] || { block compose; return; }
  for k in com.docker.swarm.service.id io.hass.type io.kubernetes.pod.uid; do
    [ -z "$(label "$k" "$UNIT")" ] || { block managed; return; }
  done
  PREV=$(docker inspect --type container --format '{{.ID}}' "$NAME.gatget-previous" 2>/dev/null)
  if [ "$ACT" = restore ]; then
    [ -n "$PREV" ] || { block nothing; return; }
    S=restore; R=$(docker inspect --type container --format '{{.Image}}' "$PREV")
    TEXT="$TEXT${nl}previous $PREV"
  else
    [ -z "$PREV" ] || block kept
    has curl || block no-curl
    [ "$rm" = false ] || block autoremove
    [ "$links" = 0 ] || block links
    case "$net" in container:*) block shared-network ;; esac
    # Containers that use the network of this one would lose it.
    all=$(docker ps -aq --no-trunc)
    docker inspect --type container --format '{{.HostConfig.NetworkMode}}' $all 2>/dev/null |
      grep -qxE "container:($UNIT|$(printf '%s' "$NAME" | sed 's/[.]/[.]/g'))" && block shared-network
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
  ITEMS= BLOCKS= DRIFT= TEXT="$ACT $KIND $UNIT"
  plan_"$KIND"
  if [ -n "$ITEMS" ] && ! printf '%s' "$ITEMS" | grep -qE '\|(update|pulled|restore)\|[^|]*$'; then block nothing; fi
  DIGEST=$(printf '%s\n%s\n' "$TEXT" "$ITEMS" | sort | sha256sum | cut -c1-64)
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
    project) now=$(docker ps -aq --no-trunc --filter "label=com.docker.compose.project=$UNIT" --filter label=com.docker.compose.oneoff=False) ;;
    container) now=$(docker inspect --type container --format '{{.ID}}' "$NAME" 2>/dev/null) ;;
  esac
  { sec units; [ -n "$now" ] && docker inspect --type container --format '{{.Name}}|{{.State.Status}}|{{if .State.Health}}{{.State.Health.Status}}{{end}}|{{.State.ExitCode}}' $now | sed 's/^\///' | out; } >"$J.result" 2>/dev/null
}
bad() { st cause "$1"; report; fin failed; }
# Waits until the given containers run – and say so, if they have a health
# check. Sets BAD and WAIT.
settle() {
  st phase check
  b=$(date +%s)
  while :; do
    sleep 3
    BAD=0 WAIT=0 e=$(($(date +%s) - b))
    for i in $(settled_ids); do
      case "$(docker inspect --type container --format '{{.State.Status}} {{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}} {{.RestartCount}}' "$i" 2>/dev/null)" in
        'running healthy '*|'running - 0') ;;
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

if [ "$KIND" = project ]; then
  st phase recreate
  settled_ids() { for v in $UP; do docker ps -aq --no-trunc --filter "label=com.docker.compose.project=$UNIT" --filter "label=com.docker.compose.service=$v" --filter label=com.docker.compose.oneoff=False; done; }
  due >"$J.progress"
  while IFS='|' read -r svc id s ref img S R; do
    case "${ref##*/}" in *:*) FULL=$ref ;; *) FULL=$ref:latest ;; esac
    if [ "$S" = restore ]; then docker tag "$R" "$FULL" || bad recreate; fi
    # The image that is replaced stays available under a second name.
    docker tag "$img" "$(prev_image "$svc")" || bad recreate
  done <"$J.progress"
  rm -f "/var/lib/gatget-node/${JOB:?}.progress"
  set --
  for v in $UP; do
    c=$(printf '%s' "$ITEMS" | awk -F'|' -v s="$v" '$1 == s' | grep -c .)
    [ "$c" -gt 1 ] && set -- "$@" --scale "$v=$c"
  done
  st item "$total/$total $UNIT"
  dc up -d --no-build --pull never "$@" $UP || bad recreate
  finish
fi

settled_ids() { docker inspect --type container --format '{{.ID}}' "$NAME"; }
st item "1/1 $NAME"
if [ "$ACT" = restore ]; then
  st phase recreate
  policy=$(docker inspect --type container --format '{{.HostConfig.RestartPolicy.Name}}{{if .HostConfig.RestartPolicy.MaximumRetryCount}}:{{.HostConfig.RestartPolicy.MaximumRetryCount}}{{end}}' "$UNIT")
  docker stop "$UNIT" || bad recreate
  docker rename "$UNIT" "$NAME.gatget-swap" && docker rename "$PREV" "$NAME" && docker rename "$UNIT" "$NAME.gatget-previous" || bad recreate
  docker update --restart no "$UNIT"
  docker update --restart "${policy:-no}" "$PREV"
  docker start "$PREV" || bad start
  finish
fi

# A container of its own: made anew with the same settings from the new
# image. Everything stays on this system, since settings hold passwords.
st phase recreate
f() { docker inspect --type container --format "$1" "$UNIT"; }
g() { docker image inspect --format "$1" "$img"; }
q() { printf '%s' "$1" | tr '\n' ',' | sed 's/,*$//;s/^,*//'; }
# Lines of $1 that are not in $2: what was set for the container, not by
# the old image. The rest comes from the new image.
own() { printf '%s\n' "$1" | grep . | while IFS= read -r x; do printf '%s\n' "$2" | grep -qxF -e "$x" || printf '%s\n' "$x"; done; }
field() { x=$(f "{{json .Config.$1}}"); y=$(g "{{json .Config.$1}}" 2>/dev/null); [ "$x" = "$y" ] || BODY="$BODY,\"$1\":$x"; }
case "${ref##*/}" in *:*) FULL=$ref ;; *) FULL=$ref:latest ;; esac
BODY="{\"Image\":\"$FULL\""
for x in Cmd Entrypoint User WorkingDir StopSignal; do field "$x"; done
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
known=$(f '{{range .HostConfig.Binds}}{{println .}}{{end}}' | cut -d: -f2; f '{{range .HostConfig.Mounts}}{{println .Target}}{{end}}')
more=$(f '{{range .Mounts}}{{if eq (printf "%s" .Type) "volume"}}{{.Destination}}|{{json (printf "%s:%s" .Name .Destination)}}{{println}}{{end}}{{end}}' | while IFS= read -r x; do
  [ -n "$x" ] && { printf '%s\n' "$known" | grep -qxF -e "${x%%|*}" || printf '%s\n' "${x#*|}"; }
done)
binds=$(q "$(f '{{range .HostConfig.Binds}}{{println (json .)}}{{end}}' | grep .; printf '%s\n' "$more")")
old=$(f '{{json .HostConfig.Binds}}')
BODY="$BODY,\"HostConfig\":{\"Binds\":[$binds]${host#"{\"Binds\":$old"}"
t='{{$id := slice .ID 0 12}}{{range $n, $e := .NetworkSettings.Networks}}{{json $n}}:{"IPAMConfig":{{json $e.IPAMConfig}},"DriverOpts":{{json $e.DriverOpts}},"Aliases":[{{range $e.Aliases}}{{if ne . $id}}{{json .}},{{end}}{{end}}]}{{println}}{{end}}'
BODY="$BODY,\"NetworkingConfig\":{\"EndpointsConfig\":{$(q "$(f "$t" | sed 's/,\]}$/]}/')")}}}"
a=$(printf '%s' "$BODY" | curl -q -sS --noproxy '*' --unix-socket "$SOCK" -H 'Content-Type: application/json' --data-binary @- "http://localhost/containers/create?name=$NAME.gatget-new" 2>&1)
BODY= host=
new=$(printf '%s' "$a" | sed -n 's/.*"Id":"\([0-9a-f]\{64\}\)".*/\1/p')
if [ -z "$new" ]; then printf '%s\n' "$a" | head -c 2000; echo; bad recreate; fi
# Up to here nothing changed for the running container.
undo() {
  echo 'Going back to the previous container'
  docker rename "$new" "$NAME.gatget-new"
  docker rename "$UNIT" "$NAME"
  docker start "$UNIT" && docker rm "$new"
  st undone 1
  bad start
}
if ! docker stop "$UNIT"; then docker rm "$new"; bad recreate; fi
docker rename "$UNIT" "$NAME.gatget-previous" && docker rename "$new" "$NAME" && docker start "$new" || undo
# The kept container must not come back on its own after a restart.
docker update --restart no "$UNIT"
finish
''';
