#!/usr/bin/env bash
# Starts DISPOSABLE Samba servers in a container, for smb_e2e_test.dart, and
# writes their throwaway sign-in data into a directory:
#
#   disposable_samba.sh <name> <output directory> [Ubuntu version, e.g. 22.04]
#
#   4450  as it is installed: SMB 2.1 to 3.1.1, encryption if the client wants
#   4451  only SMB 2.1       4452  only SMB 3.0       4453  only SMB 3.0.2
#   4454  only SMB 3.1.1, only encrypted
#   4455  only SMB 3.1.1, no encryption at all
#   4456  only SMB1 (NT1)
#   4457  takes everybody it does not know for a guest
#   4458  tells nobody but "other" which shares there are
#   4459  AES-128-CCM as the only cipher, AES-128-CMAC as the only signature
#   4460  AES-256-GCM
#   4461  AES-256-CCM
#   4462  SMB 3.0, no encryption
#   4470  impacket's smbserver, which is not Samba (if its package exists)
#
# Only reachable from this computer. Remove it with: docker rm -f -v <name>
set -euo pipefail
name=${1:?name}
out=${2:?output directory}
version=${3:-24.04}
case "$name" in gn-smb-*) ;; *) echo 'the name must start with gn-smb-' >&2; exit 1 ;; esac
mkdir -p "$out"
chmod 700 "$out"

image=gn-smb:$version
if ! docker image inspect "$image" >/dev/null 2>&1; then
  docker build -q --network host -t "$image" - <<D >/dev/null
FROM ubuntu:$version
RUN apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq samba smbclient attr python3-impacket >/dev/null
RUN useradd -m -u 3000 tester && useradd -m -u 3001 other && useradd -m -u 3002 disabled
D
fi
ports=(4450 4451 4452 4453 4454 4455 4456 4457 4458 4459 4460 4461 4462 4470)
# A Docker without a network of its own shares that of the computer; the
# servers then only listen to the computer itself.
if docker network inspect bridge >/dev/null 2>&1; then
  shared=
  net=(--hostname "$name" $(printf -- '-p 127.0.0.1::%s ' "${ports[@]}"))
else
  shared=1
  net=(--network host)
fi
docker run -d --init --name "$name" -e SHARED="$shared" "${net[@]}" \
  --tmpfs /srv/small:size=2m,mode=1777 "$image" sleep infinity >/dev/null
docker exec -i "$name" bash -es >"$out/server.env" <<'S'
umask 022
export LANG=C.UTF-8 LC_ALL=C.UTF-8
password=$(head -c 12 /dev/urandom | od -An -tx1 | tr -d ' \n')
mkdir -p /srv/data /srv/second /srv/readonly /srv/closed /srv/open /srv/archive
chown tester /srv/data /srv/second; chmod 1777 /srv/open
echo 'read me' >/srv/readonly/file.txt; echo secret >/srv/closed/file.txt; echo hello >/srv/open/file.txt

server() { # port, settings
  local port=$1 dir=/srv/samba/$1; shift
  mkdir -p "$dir"/{private,lock,state,cache,pid,ncalrpc}
  { cat <<C
[global]
  server role = standalone server
  workgroup = WORKGROUP
  smb ports = $port
  private dir = $dir/private
  lock directory = $dir/lock
  state directory = $dir/state
  cache directory = $dir/cache
  pid directory = $dir/pid
  ncalrpc dir = $dir/ncalrpc
  log file = $dir/log
  log level = 1
  disable netbios = yes
  load printers = no
  printing = bsd
  printcap name = /dev/null
C
    [ -z "$SHARED" ] || printf '  %s\n' 'interfaces = lo' 'bind interfaces only = yes'
    printf '  %s\n' "$@"
    cat <<C
[data]
  comment = Everything the tests do
  path = /srv/data
  read only = no
[second]
  path = /srv/second
  read only = no
[small]
  path = /srv/small
  read only = no
[readonly]
  path = /srv/readonly
[closed]
  path = /srv/closed
  valid users = other
[Größe ß 日本]
  path = /srv/open
  read only = no
[hidden\$]
  path = /srv/open
[secret]
  path = /srv/open
  smb encrypt = required
[open]
  path = /srv/open
  guest ok = yes
  read only = no
C
  } >"$dir/smb.conf"
  for u in tester disabled; do printf '%s\n%s\n' "$password" "$password" | smbpasswd -c "$dir/smb.conf" -s -a $u >/dev/null 2>&1; done
  printf '%s\n%s\n' "Zwölf€$password" "Zwölf€$password" | smbpasswd -c "$dir/smb.conf" -s -a other >/dev/null 2>&1
  smbpasswd -c "$dir/smb.conf" -d disabled >/dev/null
  smbd -D -s "$dir/smb.conf"
}
server 4450
server 4451 'server min protocol = SMB2_10' 'server max protocol = SMB2_10'
server 4452 'server min protocol = SMB3_00' 'server max protocol = SMB3_00'
server 4453 'server min protocol = SMB3_02' 'server max protocol = SMB3_02'
server 4454 'server min protocol = SMB3_11' 'smb encrypt = required'
server 4455 'server min protocol = SMB3_11' 'smb encrypt = off'
server 4456 'server min protocol = NT1' 'server max protocol = NT1'
server 4457 'map to guest = bad user'
server 4458 '[IPC$]' '  path = /tmp' '  valid users = other'
server 4459 'server smb3 encryption algorithms = AES-128-CCM' 'server smb3 signing algorithms = AES-128-CMAC'
server 4460 'server smb3 encryption algorithms = AES-256-GCM'
server 4461 'server smb3 encryption algorithms = AES-256-CCM'
server 4462 'server min protocol = SMB3_00' 'server max protocol = SMB3_00' 'smb encrypt = off'
if python3 -c 'import impacket.smbserver' 2>/dev/null; then
  mkdir -p /srv/impacket
  cat >/srv/not_samba.py <<'P'
import sys
from impacket import smbserver
from impacket.ntlm import compute_lmhash, compute_nthash
s = smbserver.SimpleSMBServer(sys.argv[2], 4470)
s.addShare('DATA', '/srv/impacket', 'not Samba')
s.setSMB2Support(True)
s.addCredential('tester', 0, compute_lmhash(sys.argv[1]), compute_nthash(sys.argv[1]))
s.start()
P
  nohup python3 /srv/not_samba.py "$password" "$([ -z "$SHARED" ] && echo 0.0.0.0 || echo 127.0.0.1)" >/srv/impacket.log 2>&1 &
  echo IMPACKET=1
fi
echo "PASSWORD=$password"
S
chmod 600 "$out"/*
for p in "${ports[@]}"; do
  if [ -n "$shared" ]; then at=$p; else at=$(docker port "$name" "$p/tcp" | head -n1 | sed 's/.*://'); fi
  echo "PORT_$p=$at" >>"$out/server.env"
done
echo "$name: Samba $(docker exec "$name" smbd --version)"
