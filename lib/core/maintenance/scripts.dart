/// Shell scripts the app runs on managed systems.
///
/// Rules that keep them safe:
///
/// * A script is fed to `/bin/sh -s` on **stdin**. The command line only ever
///   contains constants and a validated VMID, so nothing needs shell quoting.
/// * The whole body is one function, called on the last line. A connection
///   that breaks while the script is sent leaves an unfinished function: the
///   shell reports a syntax error and runs nothing.
/// * Parameters are assigned at the top from values that passed a strict
///   character check ([scriptParam]); there is no free text.
/// * Scripts print a marker protocol ([ScriptOutput]) and end with a marker,
///   so truncated output is recognised instead of misread.
/// * Reading scripts change nothing. Only [buildStartScript], the index
///   refresh and [buildRestartScript] have an effect, and nothing here
///   removes package manager locks, edits package sources, or answers
///   questions beyond the documented defaults.
/// * No script restarts anything as a side effect. [buildRestartScript] does
///   only that, for systems Proxmox cannot restart, after the user asked for
///   exactly this restart.
/// * A check never calls the package manager in a way that could install,
///   whatever the system's configuration says (`APT::Get::Assume-Yes`):
///   only simulations and pure queries.
/// * Files are only ever deleted by exact name inside [jobDirectory]; the
///   one directory (a copy of the package lists) with `-xdev`. Every
///   variable in such a path is guarded with `:?`.
library;

import 'model.dart';

/// Directory for job state on the managed system (root only). Not below
/// `/var/log`: log services may write there on some systems and could put a
/// directory of their own in place.
const jobDirectory = '/var/lib/gatget-node';

final _token = RegExp(r'^[a-z0-9][a-z0-9-]{0,63}$');

/// Only lower-case letters, digits and dashes may ever enter a script.
String scriptParam(String name, String value) {
  if (!_token.hasMatch(value)) throw ArgumentError.value(value, name, 'not allowed in a script');
  return "$name='$value'";
}

String wrapScript(String params, String body) => 'gn_main() {\n$params\n$scriptCommon\n$body\n}\ngn_main </dev/null\n';

/// Shared helpers. `kv`/`sec`/`out` implement the marker protocol.
const scriptCommon = r'''
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
LC_ALL=C; LANG=C; TERM=dumb
export PATH LC_ALL LANG TERM
unset LANGUAGE
D=/var/lib/gatget-node
LISTS=
# A marker always starts on its own line, even after output that was cut off.
kv() { printf '\n@%s=%s\n' "$1" "$(printf '%s' "$2" | tr -d '\r\n' | cut -c1-400)"; }
sec() { printf '\n@@%s\n' "$1"; }
out() { sed 's/^/|/'; }
has() { command -v "$1" >/dev/null 2>&1; }
booted() {
  b=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)
  s=$(sed 's/^.*) //' /proc/1/stat 2>/dev/null | cut -d' ' -f20)
  printf '%s-%s' "$b" "$s"
}
ident() {
  m=$(cat /etc/machine-id 2>/dev/null)
  h=$(cat /proc/sys/kernel/hostname 2>/dev/null)
  e=$(cat /sys/class/net/eth0/address 2>/dev/null)
  u=
  in_container || u=$(cat /sys/class/dmi/id/product_uuid 2>/dev/null)
  printf '%s|%s|%s|%s' "$m" "$h" "$e" "$u" | sha256sum | cut -c1-64
}
pm() {
  if has apt-get && has dpkg; then echo apt
  elif has dnf; then echo dnf
  elif has apk; then echo apk
  elif has zypper; then echo zypper
  elif has pacman; then echo pacman
  else echo none; fi
}
# Removes the copy of the package lists of one job.
drop_lists() {
  [ -d "/var/lib/gatget-node/${1:?}.lists" ] || return 0
  find "/var/lib/gatget-node/${1:?}.lists" -xdev -depth -delete 2>/dev/null
}
# Belongs to another process space, i.e. to a container on this system.
# Containers choose their process names, file systems and locks themselves,
# so what they do must not count as something this system does.
foreign() (
  a=$(readlink "/proc/${1:?}/ns/pid" 2>/dev/null) && b=$(readlink /proc/self/ns/pid 2>/dev/null) && [ "$a" != "$b" ]
)
lock_holder() {
  for f in /var/lib/dpkg/lock-frontend /var/lib/dpkg/lock /var/lib/apt/lists/lock; do
    [ -e "$f" ] || continue
    i=$(stat -c %i "$f" 2>/dev/null) || continue
    # Package managers take POSIX locks; other kinds name no process.
    for p in $(awk -v i="$i" '$2 == "POSIX" && $5 > 0 { n = split($6, a, ":"); if (n == 3 && a[3] == i) print $5 }' /proc/locks 2>/dev/null); do
      foreign "$p" && continue
      c=$(cat "/proc/$p/comm" 2>/dev/null)
      printf '%s' "${c:-pid $p}"
      return 0
    done
  done
  return 1
}
# Proxmox products are only ever updated with dist-upgrade.
product() {
  if has pveversion; then echo pve
  elif has proxmox-backup-manager; then echo pbs
  elif has pmgversion; then echo pmg; fi
}
apt_mode() { if [ "${MODE:-regular}" = system ] || [ -n "$(product)" ]; then echo dist-upgrade; else echo 'upgrade --with-new-pkgs'; fi; }
apt_sim() { apt-get -s -q $LISTS -o Debug::NoLocking=1 -o APT::Get::Show-User-Simulation-Note=0 $(apt_mode) 2>&1; }
# `dnf check-update` breaks long lines; continued ones are indented.
dnf_list() {
  awk 'function p(n, f) { n = split(r, f, " "); if (n == 3 && f[1] ~ /[.]/) print f[1], f[2], f[3]; r = "" }
    /^Obsoleting/ { exit } /^[^ \t]/ { p() } { r = r " " $0 } END { p() }'
}
apk_sim() { apk upgrade --simulate 2>&1; }
plan_lines() {
  case "$(pm)" in
    apt) apt_sim | grep -E '^(Inst|Remv) ' ;;
    apk) apk_sim | sed -n 's/^([0-9]*\/[0-9]*) //p' ;;
  esac
}
digest() { sort | sha256sum | cut -c1-64; }
in_container() { [ -e /run/systemd/container ] || grep -qa 'container=' /proc/1/environ 2>/dev/null; }
reboot_info() {
  if [ -e /run/reboot-required ] || [ -e /var/run/reboot-required ]; then
    kv reboot flag
    sec reboot_pkgs
    cat /run/reboot-required.pkgs /var/run/reboot-required.pkgs 2>/dev/null | sort -u | head -n 20 | out
  fi
  v=$(uname -r)
  kv kernel "$v"
  if in_container; then
    # No kernel of its own: what counts are programs with replaced
    # libraries, which only root can see for all processes.
    [ "$(id -u)" = 0 ] && kv reboot_checked 1
    return 0
  fi
  k=$(ls /boot/vmlinuz-* 2>/dev/null | sed 's/^.*vmlinuz-//' | grep -v rescue | sort -V)
  [ -n "$k" ] && kv kernel_newest "$(printf '%s\n' "$k" | tail -n 1)"
  if [ -d "/lib/modules/$v" ]; then
    # Only when the running kernel is one of the listed ones do the
    # versions say something about the next start.
    printf '%s\n' "$k" | grep -qxF "$v" && kv reboot_checked 1
  elif ls -d /lib/modules/[0-9]* >/dev/null 2>&1; then
    # Its modules are gone: another kernel took its place (Alpine, Arch).
    kv kernel_replaced 1
  fi
  # Proxmox can be told to start a certain kernel, once or always.
  for f in /etc/kernel/next-boot-pin /etc/kernel/proxmox-boot-pin /etc/default/grub.d/proxmox-kernel-pin.cfg; do
    [ -s "$f" ] || continue
    if grep -qF "$v" "$f" 2>/dev/null; then kv kernel_pin running; else kv kernel_pin other; fi
    break
  done
  return 0
}
stale_services() {
  sec stale
  for m in /proc/[0-9]*/maps; do
    grep -q ' /[^ ]*\.so[^ ]* (deleted)$' "$m" 2>/dev/null || continue
    p=${m%/maps}
    foreign "${p#/proc/}" && continue
    cat "${m%maps}comm" 2>/dev/null
  done | sort -u | head -n 40 | out
}
''';

/// Read-only inspection of a system: OS, package manager, pending updates,
/// broken or held packages, locks, reboot need, free space, earlier jobs.
///
/// With [refresh] the package index is updated first (`apt-get update` and
/// equivalents); this needs root and writes only the index.
String buildCheckScript({required bool refresh, UpdateMode mode = UpdateMode.regular}) =>
    wrapScript('REFRESH=${refresh ? 1 : 0}\n${scriptParam('MODE', mode.token)}', r'''
kv proto 1
kv uid "$(id -u)"
kv host "$(cat /proc/sys/kernel/hostname 2>/dev/null)"
kv arch "$(uname -m)"
kv now "$(date +%s)"
kv boot "$(booted)"
kv ident "$(ident)"
P=$(pm)
kv pm "$P"
kv product "$(product)"
if [ -d /run/systemd/system ]; then kv init systemd; else kv init other; fi
if in_container; then kv container 1; else kv container 0; fi
if has docker || [ -S /var/run/docker.sock ]; then kv docker 1; fi
sec os
{ cat /etc/os-release 2>/dev/null || cat /usr/lib/os-release 2>/dev/null; } | out
sec space
df -Pk / /var /boot 2>/dev/null | awk 'NR > 1 && !seen[$6]++' | out
sec macs
cat /sys/class/net/*/address 2>/dev/null | sort -u | head -n 32 | out
if [ "$(id -u)" = 0 ] && [ -d "$D" ]; then
  sec jobs
  for f in "$D"/*.state; do [ -e "$f" ] && basename "$f" .state; done | out
fi
if [ "$P" = apt ]; then h=$(lock_holder) && kv busy "$h"; fi
if [ "$REFRESH" = 1 ] && [ "$(id -u)" = 0 ]; then
  case "$P" in
    apt) r=$(apt-get -q -o DPkg::Lock::Timeout=20 -o APT::Update::Error-Mode=any update 2>&1); kv refresh "$?" ;;
    dnf) r=$(dnf -q --refresh --setopt='*.skip_if_unavailable=False' makecache 2>&1); kv refresh "$?" ;;
    apk) r=$(apk update 2>&1); kv refresh "$?" ;;
    *) r= ;;
  esac
  sec refresh_log
  printf '%s\n' "$r" | grep -E '^(E|W|N|Err|Error|ERROR|WARNING|Warning)[: ]' | tail -n 20 | out
fi
case "$P" in
  apt)
    kv lists "$(stat -c %Y /var/lib/apt/lists/partial /var/lib/apt/lists 2>/dev/null | sort -n | tail -n 1)"
    s=$(apt_sim); kv sim "$?"
    l=$(printf '%s\n' "$s" | grep -E '^(Inst|Remv) ')
    sec plan
    [ -n "$l" ] && printf '%s\n' "$l" | out
    kv digest "$({ [ -n "$l" ] && printf '%s\n' "$l"; } | digest)"
    sec kept
    printf '%s\n' "$s" | awk '/^The following (packages have been kept back|upgrades have been deferred)/ { k = 1; next } /^[^ ]/ { k = 0 } k { print }' | out
    sec sim_errors
    printf '%s\n' "$s" | grep -E '^(E:|W:| [^ ]+ : )' | head -n 20 | out
    # Sizes from the package index. apt-get only prints them on the way to
    # an installation.
    w=$(printf '%s\n' "$l" | sed -n 's/^Inst \([^ ]*\) \(\[[^]]*\] \)\{0,1\}(\([^ )]*\).*/\1=\3/p')
    c=$(printf '%s\n' "$w" | grep -c .)
    z=$(printf '%s\n' "$w" | xargs -r apt-cache show 2>/dev/null |
      awk '/^Size: / { n++; s += $2 } /^Installed-Size: / { i += $2 } END { printf "%d %.0f %.0f", n, s, i }')
    if [ "${z%% *}" = "$c" ]; then
      z=${z#* }
      kv download "${z% *}"
      o=$(printf '%s\n' "$l" | awk '/^Inst / { print $2 }' | xargs -r dpkg-query -W -f='${Installed-Size}\n' 2>/dev/null | awk '{ s += $1 } END { printf "%.0f", s }')
      kv delta "$(((${z#* } - ${o:-0}) * 1024))"
    fi
    sec titles
    printf '%s\n' "$l" | awk '/^Inst / { print $2 }' | head -n 400 | xargs -r dpkg-query -W -f='${Package}\t${binary:Summary}\n' 2>/dev/null | out
    sec held
    apt-mode showhold 2>/dev/null | out
    sec audit
    dpkg --audit 2>/dev/null | head -c 4000 | out
    ;;
  dnf)
    e=$(mktemp) || e=/dev/null
    s=$(dnf -q check-update 2>"$e"); r=$?
    l=$(printf '%s\n' "$s" | dnf_list)
    # 0 = up to date, 100 = updates. Anything else is no answer. The app
    # does not install with dnf, so there is no digest to confirm.
    case $r in 0) r=0 ;; 100) if [ -n "$l" ]; then r=0; fi ;; esac
    kv sim "$r"
    sec sim_errors
    if [ "$r" != 0 ]; then tail -n 20 "$e" | out; fi
    if [ "$e" != /dev/null ]; then rm -f "$e"; fi
    sec plan
    [ -n "$l" ] && printf '%s\n' "$l" | out
    sec titles
    printf '%s\n' "$l" | awk 'NF { print $1 }' | head -n 400 | xargs -r rpm -q --qf '%{NAME}.%{ARCH}\t%{EVR}\t%{SUMMARY}\n' 2>/dev/null | out
    sec security
    dnf -q updateinfo list --updates --security 2>/dev/null | out
    if has needs-restarting; then needs-restarting -r >/dev/null 2>&1; [ "$?" = 1 ] && kv reboot flag; fi
    ;;
  apk)
    s=$(apk_sim); kv sim "$?"
    l=$(printf '%s\n' "$s" | sed -n 's/^([0-9]*\/[0-9]*) //p')
    kv lists "$(stat -c %Y /var/cache/apk/APKINDEX.*.tar.gz 2>/dev/null | sort -n | tail -n 1)"
    sec plan
    [ -n "$l" ] && printf '%s\n' "$l" | out
    kv digest "$({ [ -n "$l" ] && printf '%s\n' "$l"; } | digest)"
    sec sim_errors
    printf '%s\n' "$s" | grep -E '^(ERROR|WARNING)' | head -n 20 | out
    ;;
esac
reboot_info
stale_services
sec end
''');

/// Starts an update job detached from the connection.
///
/// The job keeps running when the app, the phone's network or the SSH
/// session goes away. It is refused – nothing is changed – when the system
/// is not the one the plan was made on ([ident]), another job is active, or
/// [jobId] was used before. The job itself computes the plan again and stops
/// if it no longer matches [planDigest], i.e. what the user confirmed.
///
/// Configuration files changed by the administrator are kept
/// (`--force-confold`) and reported afterwards; packages are never removed
/// in [UpdateMode.regular].
String buildStartScript({
  required String jobId,
  required String ident,
  required String planDigest,
  required UpdateMode mode,
}) {
  if (!isJobId(jobId)) throw ArgumentError.value(jobId, 'jobId');
  if (!isSha256(ident) || !isSha256(planDigest)) throw ArgumentError('invalid digest');
  return buildJobScript(
    jobId: jobId,
    ident: ident,
    params: [scriptParam('PLAN', planDigest), scriptParam('MODE', mode.token)],
    supported: r'''
P=$(pm)
case "$P" in apt|apk) ;; *) kv start unsupported; sec end; return ;; esac
''',
    worker: _worker,
  );
}

/// The part every detached job shares: it is refused on another system
/// ([ident]), next to another job, or when [jobId] was used before.
///
/// [supported] sets `P` (what the job works with) or refuses. [worker] is the
/// job itself and ends with `fin <result>`. [helpers] are available to both.
String buildJobScript({
  required String jobId,
  required String ident,
  required List<String> params,
  required String supported,
  required String worker,
  String helpers = '',
}) {
  if (!isJobId(jobId)) throw ArgumentError.value(jobId, 'jobId');
  if (!isSha256(ident)) throw ArgumentError('invalid digest');
  final all = [scriptParam('JOB', jobId), scriptParam('IDENT', ident), ...params].join('\n');
  return wrapScript(all, '''
${helpers.trimRight()}
$_startIdentity$supported$openJobHelper$_startLock
cat >"\$J.sh" <<'GN_WORKER_EOF'
#!/bin/sh
# GATGET Node update job. State: *.state, output: *.log
$all
$scriptCommon
${helpers.trimRight()}
${_workerHead.trimRight()}
${worker.trimRight()}
# gn-worker-end
GN_WORKER_EOF
$_startTail
''');
}

const _startIdentity = r'''
kv proto 1
umask 077
if [ "$(id -u)" != 0 ]; then kv start not-root; sec end; return; fi
if [ "$(ident)" != "$IDENT" ]; then kv start wrong-system; sec end; return; fi
''';

/// Prints the job that runs, or was started a moment ago and does not say
/// so yet.
const openJobHelper = r'''
open_job() {
  o=$(cat "$D/current" 2>/dev/null)
  [ -n "$o" ] && [ -r "$D/$o.state" ] && ! grep -q '^end=' "$D/$o.state" || return 1
  q=$(sed -n 's/^pid=//p' "$D/$o.state" | tail -n 1)
  t=$(sed -n 's/^boot=//p' "$D/$o.state" | tail -n 1)
  s=$(sed -n 's/^start=//p' "$D/$o.state" | tail -n 1)
  [ "$t" = "$(booted)" ] || return 1
  if [ -n "$q" ]; then
    grep -qa "$o" "/proc/$q/cmdline" 2>/dev/null || return 1
  else
    [ "$(($(date +%s) - ${s:-0}))" -lt 60 ] || return 1
  fi
  printf '%s' "$o"
}
''';

const _startLock = r'''
has flock && mkdir -p "$D" && [ ! -L "$D" ] && [ "$(stat -c %u "$D")" = 0 ] && chmod 700 "$D" && printf '' >"$D/lock" ||
  { kv start no-state-dir; sec end; return; }
# One request at a time, so two of them cannot both find the system idle.
# The lock belongs to this script only; the package manager has its own.
exec 9>"$D/lock"
# BusyBox (Alpine) has no `flock -w`.
n=0
until flock -n 9 2>/dev/null; do
  n=$((n + 1))
  if [ "$n" -gt 10 ]; then kv start active; sec end; return; fi
  sleep 1
done
J="$D/$JOB"
if [ -e "$J.state" ]; then kv start duplicate; sec end; return; fi
if o=$(open_job); then kv start active; kv active "$o"; sec end; return; fi
''';

const _startTail = r'''
{ printf 'start=%s\n' "$(date +%s)"; printf 'boot=%s\n' "$(booted)"; printf 'pm=%s\n' "$P"; printf 'phase=starting\n'; } >"$J.state"
printf '%s' "$JOB" >"$D/current"
# On a full disk the files above are cut off: then nothing is started.
if [ "$(tail -n 1 "$J.sh")" != '# gn-worker-end' ] || ! grep -q '^phase=starting' "$J.state" || [ "$(cat "$D/current")" != "$JOB" ]; then
  for x in state sh; do rm -f "/var/lib/gatget-node/${JOB:?}.${x:?}"; done
  kv start no-state-dir; sec end; return
fi
: >"$J.log"
ls -t "$D"/*.state 2>/dev/null | tail -n +11 | while read -r f; do
  b=$(basename "$f" .state)
  case "$b" in *[!0-9a-f]*|'') continue ;; esac
  for x in state log sh run progress result; do rm -f "/var/lib/gatget-node/${b:?}.${x:?}"; done
  drop_lists "$b"
done
if [ -d /run/systemd/system ] && has systemd-run &&
  systemd-run --quiet --collect --unit="gatget-node-$JOB" --description="GATGET Node update" /bin/sh "$J.sh" "$JOB" >/dev/null 2>&1 9>&-; then
  kv via systemd
elif has setsid; then
  setsid /bin/sh "$J.sh" "$JOB" </dev/null >/dev/null 2>&1 9>&- &
  kv via setsid
else
  nohup /bin/sh "$J.sh" "$JOB" </dev/null >/dev/null 2>&1 9>&- &
  kv via nohup
fi
kv start ok
sec end
''';

/// Runs detached on the managed system.
const _workerHead = r'''
umask 077
J="$D/$JOB"
st() { printf '%s=%s\n' "$1" "$2" >>"$J.state"; }
fin() {
  drop_lists "$JOB"
  st result "$1"
  st end "$(date +%s)"
  exit 0
}
trap '' HUP
trap 'fin interrupted' TERM INT
exec </dev/null >>"$J.log" 2>&1
# Runs once, even if it was launched twice (systemd reported an error late).
(set -C; : >"$J.run") 2>/dev/null || exit 0
st pid "$$"
st phase verify
[ "$(ident)" = "$IDENT" ] || fin wrong-system
''';

/// Installs package updates.
const _worker = r'''
if [ "$(pm)" = apt ]; then
  # First wait for a running package manager, then look: what is compared
  # here must be what gets installed. From now on a copy of the package
  # lists is used, so a refresh in between cannot change the plan.
  n=0
  while h=$(lock_holder) && [ "$n" -lt 30 ]; do n=$((n + 1)); sleep 2; done
  if [ -n "$h" ]; then echo "E: Could not get lock: in use by $h"; fin failed; fi
  mkdir "$J.lists" || fin failed
  cp -al /var/lib/apt/lists/. "$J.lists/" 2>/dev/null || cp -a /var/lib/apt/lists/. "$J.lists/" || fin failed
  LISTS="-o Dir::State::Lists=$J.lists/ -o Dir::Cache::pkgcache= -o Dir::Cache::srcpkgcache="
fi
[ "$(plan_lines | digest)" = "$PLAN" ] || fin plan-changed
# New versions of configuration files the administrator changed. Their mtime
# is that of the package, so the change time tells which ones are new.
kept_configs() {
  find /etc \( -name '*.dpkg-dist' -o -name '*.dpkg-new' -o -name '*.ucf-dist' -o -name '*.rpmnew' -o -name '*.apk-new' \) \
    -exec stat -c '%Z %n' {} \; 2>/dev/null
}
nl='
'
before=$(kept_configs)
st phase install
umask 022
P=$(pm)
case "$P" in
  apt)
    DEBIAN_FRONTEND=noninteractive; APT_LISTCHANGES_FRONTEND=none; NEEDRESTART_MODE=l; UCF_FORCE_CONFFOLD=1
    export DEBIAN_FRONTEND APT_LISTCHANGES_FRONTEND NEEDRESTART_MODE UCF_FORCE_CONFFOLD
    apt-get -y -q -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold \
      -o DPkg::Lock::Timeout=0 -o APT::Status-Fd=3 $LISTS $(apt_mode) 3>"$J.progress"
    rc=$?
    ;;
  apk) apk upgrade; rc=$? ;;
  *) fin unsupported ;;
esac
umask 077
st rc "$rc"
st phase check
{
  case "$P" in
    apt)
      sec audit; dpkg --audit 2>/dev/null | head -c 4000 | out
      ;;
  esac
  sec conffiles
  kept_configs | while read -r c f; do
    case "$nl$before$nl" in *"$nl$c $f$nl"*) ;; *) printf '%s\n' "$f" ;; esac
  done | head -n 40 | out
  kv remaining "$(plan_lines | grep -c .)"
  if in_container; then kv container 1; else kv container 0; fi
  reboot_info
  stale_services
} >"$J.result" 2>/dev/null
if [ "$rc" = 0 ]; then fin ok; else fin failed; fi
''';

/// Reads the state of job [jobId]. Changes nothing.
String buildStatusScript(String jobId, {int logLines = 200}) {
  if (!isJobId(jobId)) throw ArgumentError.value(jobId, 'jobId');
  return wrapScript('${scriptParam('JOB', jobId)}\nLINES_MAX=${logLines.clamp(10, 5000)}', r'''
kv proto 1
kv uid "$(id -u)"
kv ident "$(ident)"
J="$D/$JOB"
if [ ! -r "$J.state" ]; then kv job missing; sec end; return; fi
kv job present
kv now "$(date +%s)"
kv boot "$(booted)"
q=$(sed -n 's/^pid=//p' "$J.state" | tail -n 1)
if [ -n "$q" ] && grep -qa "$JOB" "/proc/$q/cmdline" 2>/dev/null; then kv alive 1; else kv alive 0; fi
sec state
cat "$J.state" | out
if [ -r "$J.progress" ]; then
  sec progress
  grep -E '^(dlstatus|pmstatus|pmerror|pmconffile):' "$J.progress" | tail -n 1 | out
fi
sec log
tail -n "$LINES_MAX" "$J.log" 2>/dev/null | tail -c 262144 | out
if [ -r "$J.result" ]; then cat "$J.result"; fi
sec end
''');
}

/// Changelog of one package, as the distribution publishes it.
String buildChangelogScript(String package) {
  if (!isPackageName(package)) throw ArgumentError.value(package, 'package');
  return wrapScript("PKG='$package'", r'''
kv proto 1
sec changelog
case "$(pm)" in
  apt) apt-get changelog -qq -- "$PKG" 2>&1 | head -n 400 | head -c 65536 | out ;;
  dnf) dnf -q repoquery --changelog -- "$PKG" 2>&1 | head -n 200 | head -c 65536 | out ;;
esac
printf '\n'
sec end
''');
}

/// Proves which machine answers: machine identity, addresses and – on a
/// Proxmox node – the fingerprint of its own certificate, which the app
/// compares with what the API reports. Read-only.
///
/// Nothing in it may take long: it comes before everything else, and the
/// programs of Proxmox (`pveversion`, `pvesh`) load for a long time on a busy
/// node.
String buildIdentityScript() => wrapScript('', r'''
kv proto 1
kv uid "$(id -u)"
kv host "$(cat /proc/sys/kernel/hostname 2>/dev/null)"
kv ident "$(ident)"
sec certs
# Only the certificate Proxmox makes for each node. A custom one
# (pveproxy-ssl.pem) may be shared by several servers and proves nothing.
c=/etc/pve/local/pve-ssl.pem
[ -r "$c" ] && openssl x509 -noout -fingerprint -sha256 -in "$c" 2>/dev/null | sed 's/^.*=//' | out
sec macs
# A Docker host or a node can have hundreds of virtual ones.
cat /sys/class/net/*/address 2>/dev/null | sort -u | head -n 2000 | out
sec end
''');

/// Facts for a release upgrade of a Debian or Ubuntu system: package
/// sources, foreign packages, space, services with their own upgrade steps.
/// Read-only; prints no source URLs with credentials.
String buildReadinessScript() => wrapScript('MODE=system', r'''
kv proto 1
kv uid "$(id -u)"
kv ident "$(ident)"
kv product "$(product)"
if in_container; then kv container 1; else kv container 0; fi
sec os
{ cat /etc/os-release 2>/dev/null || cat /usr/lib/os-release 2>/dev/null; } | out
sec space
df -Pk / /var /boot 2>/dev/null | awk 'NR > 1 && !seen[$6]++' | out
h=$(lock_holder) && kv busy "$h"
s=$(apt_sim); kv sim "$?"
kv pending "$(printf '%s\n' "$s" | grep -cE '^(Inst|Remv) ')"
sec held
apt-mode showhold 2>/dev/null | out
sec audit
dpkg --audit 2>/dev/null | head -c 4000 | out
sec sources
apt-get indextargets --format '$(ORIGIN)|$(LABEL)|$(CODENAME)|$(SUITE)|$(RELEASE)|$(COMPONENT)|$(SITE)' 'Created-By: Packages' 2>/dev/null |
  sed 's#//[^/@|]*@#//#' | sort -u | head -n 100 | out
sec foreign
LC_ALL=C apt list --installed 2>/dev/null | sed -n 's#^\([^/]*\)/.*,local\]$#\1#p' | head -n 200 | out
sec services
dpkg-query -W -f='${db:Status-Status} ${Package} ${Version}\n' 'postgresql-[0-9]*' 'mariadb-server*' 'mysql-server*' 'php[0-9]*-fpm' 'php[0-9]*-common' 2>/dev/null |
  sed -n 's/^installed //p' | sort -u | head -n 40 | out
if [ -d /run/systemd/system ]; then
  sec failed_units
  systemctl --failed --no-legend --plain --no-pager 2>/dev/null | awk '{ print $1 }' | head -n 40 | out
fi
if has do-release-upgrade; then kv release_upgrader 1; else kv release_upgrader 0; fi
kv release_prompt "$(sed -n 's/^[Pp]rompt=//p' /etc/update-manager/release-upgrades 2>/dev/null | tail -n 1)"
for t in tmux screen; do has "$t" && kv multiplexer "$t" && break; done
reboot_info
stale_services
sec end
''');

/// Runs the official Proxmox VE upgrade checklist (`pve8to9 --full`). It
/// only reads; its name depends on the installed major release.
String buildProxmoxChecklistScript() => wrapScript('', r'''
kv proto 1
kv uid "$(id -u)"
kv ident "$(ident)"
kv pve "$(pveversion 2>/dev/null)"
t=
for c in pve9to10 pve8to9 pve7to8; do has "$c" && t=$c && break; done
if [ -z "$t" ]; then kv tool none; sec end; return; fi
kv tool "$t"
sec checklist
"$t" --full 2>&1 | head -n 600 | out
printf '\n'
sec end
''');

/// Reads which start of the system this is and what speaks against a
/// restart right now. Read-only.
String buildBootScript() => wrapScript('', '$_restartChecks\nsec end\n');

/// Restarts a system Proxmox cannot restart itself. Orderly, never forced:
/// services are stopped the normal way.
///
/// Refused – nothing happens – when it is not the system the user saw
/// ([ident]), when it has restarted since ([boot]), while packages are being
/// installed, or when a program asked not to shut down. The request itself
/// runs detached a moment later, so the answer still gets through.
String buildRestartScript({required String ident, required String boot}) {
  if (!isSha256(ident)) throw ArgumentError.value(ident, 'ident');
  if (!isBootId(boot)) throw ArgumentError.value(boot, 'boot');
  return wrapScript("${scriptParam('IDENT', ident)}\nBOOT='$boot'", '$_restartChecks\n$_restart');
}

const _restartChecks = r'''
kv proto 1
kv uid "$(id -u)"
kv ident "$(ident)"
kv boot "$(booted)"
h=$(lock_holder)
g=
for f in $(grep -lxE 'dpkg|apt-get|aptitude|dnf|dnf5|yum|rpm|apk|zypper|pacman|do-release-upgr|update-initramf|proxmox-boot-to' /proc/[0-9]*/comm 2>/dev/null); do
  p=${f#/proc/}
  if foreign "${p%/comm}"; then g=1; elif [ -z "$h" ]; then h=$(cat "$f" 2>/dev/null); fi
done
# Work in a container is worth a warning, but no container may prevent the
# restart of its host.
[ -n "$g" ] && kv guests_busy 1
if [ -z "$h" ] && [ "$(id -u)" = 0 ]; then
  o=$(cat "$D/current" 2>/dev/null)
  if [ -n "$o" ] && [ -r "$D/$o.state" ] && ! grep -q '^end=' "$D/$o.state"; then
    q=$(sed -n 's/^pid=//p' "$D/$o.state" | tail -n 1)
    [ -n "$q" ] && grep -qa "$o" "/proc/$q/cmdline" 2>/dev/null && h=gatget-node
  fi
fi
[ -n "$h" ] && kv busy "$h"
i=
if has systemd-inhibit; then
  i=$(systemd-inhibit --list --no-legend --no-pager 2>/dev/null | awk '$NF == "block" && / ([a-z-]+:)*shutdown(:[a-z-]+)* / { print $1; exit }')
  [ -n "$i" ] && kv blocked "$i"
fi
''';

const _restart = r'''
if [ "$(id -u)" != 0 ]; then kv restart not-root; sec end; return; fi
if [ "$(ident)" != "$IDENT" ]; then kv restart wrong-system; sec end; return; fi
if [ "$(booted)" != "$BOOT" ]; then kv restart other-boot; sec end; return; fi
if [ -n "$h$i" ]; then kv restart busy; sec end; return; fi
if [ -d /run/systemd/system ]; then
  c='sleep 2; systemctl reboot'
else
  c='sleep 2; reboot'
fi
if [ -d /run/systemd/system ] && has systemd-run &&
  systemd-run --quiet --collect --description="GATGET Node restart" /bin/sh -c "$c" >/dev/null 2>&1; then
  kv via systemd
elif has setsid; then
  setsid /bin/sh -c "$c" </dev/null >/dev/null 2>&1 &
else
  nohup /bin/sh -c "$c" </dev/null >/dev/null 2>&1 &
fi
kv restart ok
sec end
''';
