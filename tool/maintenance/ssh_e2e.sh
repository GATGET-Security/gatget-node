#!/bin/sh
# Starts a disposable local container that plays a Proxmox node with one
# container, runs ssh_e2e_test.dart against it and removes it again.
# Needs Docker and Flutter. The key pair exists only for this run.
set -eu
cd "$(dirname "$0")/../.."
name=gn-e2e-$$
work=$(mktemp -d)
trap 'docker rm -f "$name" >/dev/null 2>&1; rm -r "${work:?}"' EXIT

docker run -d --name "$name" --hostname pve --network host "${IMAGE:-ubuntu:24.04}" sleep infinity >/dev/null
docker exec -i "$name" sh -eu >"$work/setup.log" 2>&1 <<'SETUP'
umask 022
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq openssh-server sudo openssl
for u in maint plain; do useradd -m -s /bin/sh "$u"; done
echo 'maint ALL=(ALL) NOPASSWD: ALL' >/etc/sudoers.d/maint
chmod 440 /etc/sudoers.d/maint
ssh-keygen -q -t ed25519 -N '' -f /root/e2e
for d in /root /home/maint /home/plain; do
  mkdir -p "$d/.ssh"
  cp /root/e2e.pub "$d/.ssh/authorized_keys"
  chown -R "$(stat -c %u "$d")" "$d/.ssh"
  chmod 700 "$d/.ssh"
done
mkdir -p /etc/pve/local /run/sshd
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj /CN=pve \
  -keyout /etc/pve/local/pve-ssl.key -out /etc/pve/local/pve-ssl.pem
# Stand-in for the Proxmox tool: container 100 is this very system.
cat >/usr/sbin/pct <<'PCT'
#!/bin/sh
[ "$1" = exec ] && [ "$3" = -- ] || exit 255
case $2 in
100) shift 3; exec "$@" ;;
101) echo "container '101' not running!" >&2; exit 255 ;;
*) echo "Configuration file 'nodes/pve/lxc/$2.conf' does not exist" >&2; exit 2 ;;
esac
PCT
chmod 755 /usr/sbin/pct
/usr/sbin/sshd -p 2222 -o ListenAddress=127.0.0.1 -o PermitRootLogin=prohibit-password
SETUP
docker exec "$name" cat /root/e2e >"$work/key"
GN_E2E_KEY=$work/key
GN_E2E_CERT=$(docker exec "$name" openssl x509 -noout -fingerprint -sha256 -in /etc/pve/local/pve-ssl.pem | sed 's/.*=//')
export GN_E2E_KEY GN_E2E_CERT
flutter test tool/maintenance/ssh_e2e_test.dart
