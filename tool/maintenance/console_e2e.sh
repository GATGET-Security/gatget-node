#!/bin/sh
# Like ssh_e2e.sh, but reaches the simulated node the way the app does
# without SSH: through a Proxmox console of root@pam.
#
# TERMPROXY must point to a `proxmox-termproxy` binary built from the
# official source (github.com/proxmox/pve-xtermjs, folder termproxy); the
# test plays pveproxy in front of it. See README.md.
set -eu
cd "$(dirname "$0")/../.."
: "${TERMPROXY:?path to a proxmox-termproxy binary}"
name=gn-console-$$
work=$(mktemp -d)
trap 'docker rm -f "$name" >/dev/null 2>&1; rm -r "${work:?}"' EXIT

docker run -d --name "$name" --hostname pve --network host "${IMAGE:-ubuntu:24.04}" sleep infinity >/dev/null
docker exec -i "$name" sh -eu >"$work/setup.log" 2>&1 <<'SETUP'
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq login openssl
mkdir -p /etc/pve/local
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj /CN=pve \
  -keyout /etc/pve/local/pve-ssl.key -out /etc/pve/local/pve-ssl.pem
cat >/usr/sbin/pct <<'PCT'
#!/bin/sh
[ "$1" = exec ] && [ "$3" = -- ] || exit 255
case $2 in
100) env >/tmp/pct.env; shift 3; exec "$@" ;;
101) exec sleep 1000 ;; # never answers
*) echo "container '$2' not running!" >&2; exit 255 ;;
esac
PCT
chmod 755 /usr/sbin/pct
# Secrets an administrator might export for the shell.
echo 'export GN_BACKUP_PASSWORD=example-only' >>/root/.profile
SETUP
docker cp -q "$TERMPROXY" "$name:/usr/bin/termproxy"
for f in key pem; do docker exec "$name" cat "/etc/pve/local/pve-ssl.$f" >"$work/$f"; done
GN_E2E_CONTAINER=$name
GN_E2E_DIR=$work
export GN_E2E_CONTAINER GN_E2E_DIR
flutter test tool/maintenance/console_e2e_test.dart "$@"
