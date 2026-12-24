#!/usr/bin/env bash
# Starts DISPOSABLE SSH servers in a container, for sftp_e2e_test.dart, and
# writes their throwaway sign-in data into a directory:
#
#   disposable_ssh.sh <name> <output directory> [Ubuntu version, e.g. 22.04]
#
#   2222  OpenSSH as it is installed
#   2223  Dropbear, as on small systems
#   2224  OpenSSH without SFTP
#   2225  only SFTP, locked into /srv/jail, as on many NAS systems
#
# Only reachable from this computer. Remove it with: docker rm -f -v <name>
set -euo pipefail
name=${1:?name}
out=${2:?output directory}
version=${3:-24.04}
case "$name" in gn-ssh-*) ;; *) echo 'the name must start with gn-ssh-' >&2; exit 1 ;; esac
mkdir -p "$out"

image=gn-ssh:$version-zip
if ! docker image inspect "$image" >/dev/null 2>&1; then
  docker build -q -t "$image" - <<D >/dev/null
FROM ubuntu:$version
RUN apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq openssh-server dropbear-bin acl attr libcap2-bin zip unzip >/dev/null
RUN mkdir -p /run/sshd /etc/dropbear && rm -f /etc/ssh/ssh_host_*
RUN useradd -m -u 3000 -s /bin/bash tester && useradd -m -u 3001 -s /bin/bash other && groupadd -g 2000 team && usermod -aG team tester
D
fi
docker run -d --name "$name" --hostname "$name" \
  -p 127.0.0.1::2222 -p 127.0.0.1::2223 -p 127.0.0.1::2224 -p 127.0.0.1::2225 \
  --tmpfs /small:size=2m,mode=1777 --tmpfs /elsewhere:size=64m,mode=1777 --tmpfs /readonly:ro \
  "$image" sleep infinity >/dev/null
docker exec -i "$name" bash -es >"$out/server.env" <<'S'
umask 022
ssh-keygen -q -t ed25519 -N '' -f /etc/ssh/ssh_host_ed25519_key
ssh-keygen -q -t ed25519 -N '' -f /root/client
mkdir -m 700 -p /root/.ssh
cp /root/client.pub /root/.ssh/authorized_keys
password=$(head -c 12 /dev/urandom | od -An -tx1 | tr -d ' \n')
echo "tester:$password" | chpasswd
common='HostKey /etc/ssh/ssh_host_ed25519_key
PasswordAuthentication yes
PermitRootLogin prohibit-password
UsePAM no'
printf 'Port 2222\n%s\nSubsystem sftp /usr/lib/openssh/sftp-server\n' "$common" >/etc/ssh/normal
printf 'Port 2224\n%s\n' "$common" >/etc/ssh/without
install -d /srv/jail && install -d -o tester -g tester /srv/jail/data
printf 'Port 2225\n%s\nSubsystem sftp internal-sftp\nForceCommand internal-sftp\nChrootDirectory /srv/jail\nAllowTcpForwarding no\n' "$common" >/etc/ssh/jail
for c in normal without jail; do /usr/sbin/sshd -f "/etc/ssh/$c"; done
dropbearkey -t ed25519 -f /etc/dropbear/key >/dev/null 2>&1
[ -e /usr/lib/sftp-server ] || ln -s openssh/sftp-server /usr/lib/sftp-server
dropbear -r /etc/dropbear/key -p 2223 >/dev/null 2>&1
echo "PASSWORD=$password"
echo "FINGERPRINT=$(ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub | cut -d' ' -f2)"
S
docker exec "$name" cat /root/client >"$out/client.key"
chmod 600 "$out"/*
for p in 2222 2223 2224 2225; do echo "PORT_$p=$(docker port "$name" $p/tcp | head -n1 | sed 's/.*://')" >>"$out/server.env"; done
echo "$name: $(docker exec "$name" ssh -V 2>&1)"
