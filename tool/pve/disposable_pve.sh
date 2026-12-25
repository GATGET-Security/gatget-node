#!/usr/bin/env bash
# Builds a DISPOSABLE, real Proxmox VE 9 (or 8) in a virtual machine on this
# computer (needs KVM) and prepares guests for live_e2e_test.dart.
#
#   disposable_pve.sh <empty working directory> [9|8]
#
# Used by .github/workflows/proxmox.yml; the runner is thrown away afterwards.
# Listens on 127.0.0.1 only: 18006 (web interface), 10022 (SSH). Every
# password is random, made here, and worthless once the machine is gone.
# Packages: official Debian cloud image, download.proxmox.com
# (pve-no-subscription), as in the Proxmox wiki "Install on Debian".
set -euo pipefail

dir=${1:?working directory}
case "${2:-9}" in
  9) suite=trixie debian=13 ;;
  8) suite=bookworm debian=12 ;;
  *) echo "unsupported: Proxmox VE $2" >&2; exit 1 ;;
esac
mkdir -p "$dir"
cd "$dir"
[ -z "$(ls -A .)" ] || { echo "$dir is not empty" >&2; exit 1; }
umask 077

image=https://cloud.debian.org/images/cloud/$suite/latest/debian-$debian-genericcloud-amd64.qcow2
mac=52:54:00:67:6e:01
log() { echo "[$(date -u +%H:%M:%S)] $*"; }

log 'Image'
curl -fsSL --retry 4 -o disk.qcow2 "$image"
qemu-img resize -q disk.qcow2 40G
ssh-keygen -q -t ed25519 -N '' -f key
password=$(openssl rand -hex 16)
printf '%s' "$password" >password

cat >user-data <<EOF
#cloud-config
hostname: pve
manage_etc_hosts: false
disable_root: false
ssh_pwauth: true
chpasswd: { expire: false, users: [ { name: root, password: "$password", type: text } ] }
users: [ { name: root, lock_passwd: false, ssh_authorized_keys: [ "$(cat key.pub)" ] } ]
runcmd: [ [ touch, /root/first-boot-done ] ]
EOF
echo 'instance-id: gatget-pve' >meta-data
cloud-localds seed.iso user-data meta-data

boot() {
  qemu-system-x86_64 -enable-kvm -cpu host -smp "$(nproc)" -m "${PVE_MEMORY:-5120}" \
    -drive file=disk.qcow2,if=virtio,cache=unsafe,discard=unmap -drive file=seed.iso,if=virtio,format=raw \
    -netdev user,id=n0,hostfwd=tcp:127.0.0.1:18006-10.0.2.15:8006,hostfwd=tcp:127.0.0.1:10022-10.0.2.15:22 \
    -device virtio-net-pci,netdev=n0,mac=$mac -device virtio-rng-pci \
    -display none -serial file:serial.log -daemonize -pidfile qemu.pid
}
pve() {
  ssh -i key -p 10022 -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=known_hosts \
    -o ConnectTimeout=5 -o ServerAliveInterval=10 -o LogLevel=ERROR root@127.0.0.1 "$@"
}
wait_for() { # seconds, command on the machine
  local end=$((SECONDS + $1)); shift
  until pve "$@" >/dev/null 2>&1; do
    [ $SECONDS -lt $end ] || { echo "timeout: $*" >&2; tail -40 serial.log >&2; return 1; }
    sleep 3
  done
}

log 'First start'
boot
wait_for 240 test -e /root/first-boot-done

log 'Proxmox kernel and network'
pve bash -s <<EOF
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
echo '127.0.0.1 localhost
10.0.2.15 pve.example.invalid pve' >/etc/hosts
case $suite in trixie) k=proxmox-archive-keyring-trixie ;; *) k=proxmox-release-$suite ;; esac
curl -fsSL --retry 4 -o /usr/share/keyrings/proxmox-archive-keyring.gpg "https://enterprise.proxmox.com/debian/\$k.gpg"
cat >/etc/apt/sources.list.d/proxmox.sources <<S
Types: deb
URIs: http://download.proxmox.com/debian/pve
Suites: $suite
Components: pve-no-subscription
Signed-By: /usr/share/keyrings/proxmox-archive-keyring.gpg
S
echo 'postfix postfix/main_mailer_type select Local only
postfix postfix/mailname string pve.example.invalid
grub-pc grub-pc/install_devices multiselect /dev/vda' | debconf-set-selections
apt-get -q update
apt-get -qy full-upgrade
apt-get -qy install proxmox-default-kernel ifupdown2
apt-get -qy purge cloud-init netplan.io 'linux-image-cloud-amd64' 'linux-image-*-cloud-amd64' || true
printf '[Match]\nMACAddress=$mac\nDriver=virtio_net\n[Link]\nName=nic0\n' >/etc/systemd/network/10-nic0.link
rm -f /etc/systemd/network/*.network /etc/netplan/*
systemctl disable systemd-networkd systemd-networkd.socket || true
cat >/etc/network/interfaces <<N
auto lo
iface lo inet loopback
iface nic0 inet manual
auto vmbr0
iface vmbr0 inet static
  address 10.0.2.15/24
  gateway 10.0.2.2
  bridge-ports nic0
  bridge-stp off
  bridge-fd 0
N
systemctl enable networking
rm -f /etc/resolv.conf; echo 'nameserver 10.0.2.3' >/etc/resolv.conf
update-initramfs -u -k all
update-grub
sync
EOF
pve 'nohup sh -c "sleep 1; reboot" >/dev/null 2>&1 &' || true
sleep 15
wait_for 240 'uname -r | grep -q pve'

log 'Proxmox VE'
pve bash -s <<'EOF'
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get -qy install proxmox-ve postfix open-iscsi chrony >/root/install.log 2>&1 || { tail -50 /root/install.log; exit 1; }
rm -f /etc/apt/sources.list.d/pve-enterprise.* /etc/apt/sources.list.d/ceph.*
pveversion
pvesm set local --content images,rootdir,vztmpl,backup,iso,snippets,import
# Storage with snapshots (LVM-thin on a file; disposable).
truncate -s 24G /var/lib/thin.img
loop=$(losetup -f --show /var/lib/thin.img)
pvcreate -q "$loop"; vgcreate -q thin "$loop"; lvcreate -q -l 95%FREE -T thin/data
pvesm add lvmthin thin --vgname thin --thinpool data --content images,rootdir
cat >/etc/systemd/system/thin-loop.service <<U
[Unit]
DefaultDependencies=no
Before=pve-guests.service pvestatd.service
After=local-fs.target
[Service]
Type=oneshot
ExecStart=/bin/sh -c 'losetup -f /var/lib/thin.img; sleep 1; vgchange -ay thin'
[Install]
WantedBy=multi-user.target
U
systemctl enable thin-loop.service
pveam update >/dev/null
t=$(pveam available --section system | grep -o "debian-$(. /etc/os-release; echo "$VERSION_ID")-standard[^ ]*_amd64[^ ]*" | tail -1)
pveam download local "$t" >/dev/null
echo "$t" >/root/template
EOF

log 'Test guests'
pve bash -s <<'EOF'
set -euo pipefail
t=local:vztmpl/$(cat /root/template)
net=name=eth0,bridge=vmbr0
# 100: updates; 101: ignores shutdown requests (its reboot times out).
pct create 100 "$t" --hostname ct-updates --storage thin --rootfs thin:4 --memory 512 --unprivileged 1 \
  --features nesting=1 --net0 "$net,ip=10.0.2.100/24,gw=10.0.2.2" --nameserver 10.0.2.3 --start 1
pct create 101 "$t" --hostname ct-hangs --storage thin --rootfs thin:4 --memory 256 --unprivileged 1 \
  --features nesting=1 --net0 "$net,ip=10.0.2.101/24,gw=10.0.2.2" --nameserver 10.0.2.3 --start 1
sleep 8
pct exec 101 -- sh -c 'cat >/etc/systemd/system/hangs.service; systemctl daemon-reload; systemctl enable --now hangs' <<'U'
[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/true
ExecStop=/bin/sleep 900
TimeoutStopSec=900
[Install]
WantedBy=multi-user.target
U
# A VM with the guest agent.
kvm=0; [ -e /dev/kvm ] && kvm=1
curl -fsSL --retry 4 -o /var/lib/vz/import/vm.qcow2 \
  https://cloud.debian.org/images/cloud/trixie/latest/debian-13-genericcloud-amd64.qcow2
cat >/var/lib/vz/snippets/agent.yaml <<'U'
#cloud-config
hostname: vm-agent
package_update: true
packages: [ qemu-guest-agent ]
runcmd: [ [ systemctl, enable, --now, qemu-guest-agent ] ]
U
qm create 200 --name vm-agent --memory 768 --cores 2 --kvm $kvm --cpu "$([ $kvm = 1 ] && echo host || echo max)" --agent 1 \
  --net0 virtio,bridge=vmbr0 --scsihw virtio-scsi-single --scsi0 thin:0,import-from=/var/lib/vz/import/vm.qcow2 \
  --ide2 thin:cloudinit --boot order=scsi0 --serial0 socket \
  --ipconfig0 ip=10.0.2.120/24,gw=10.0.2.2 --nameserver 10.0.2.3 --cicustom vendor=local:snippets/agent.yaml
qm start 200
# What the VM says while it starts, for the log of a failed run.
cat >/usr/local/bin/vm-serial <<'U'
#!/usr/bin/env python3
import socket, time
with open('/root/vm-serial.log', 'ab', buffering=0) as log:
    while True:
        try:
            with socket.socket(socket.AF_UNIX) as s:
                s.connect('/run/qemu-server/200.serial0')
                while data := s.recv(4096):
                    log.write(data)
        except OSError:
            pass
        time.sleep(1)
U
chmod +x /usr/local/bin/vm-serial
systemd-run --quiet --unit vm-serial /usr/local/bin/vm-serial
echo "nested KVM: $kvm"
# Something to install on the node: an older build of a small package.
old=$(apt-cache madison pve-docs | awk '{print $3}' | sed -n 2p)
[ -z "$old" ] || apt-get -qy --allow-downgrades install "pve-docs=$old" >/dev/null
# API token with the rights README.md suggests, and one that may only read.
pveum user add app@pve
pveum user token add app@pve full --privsep 0 --output-format json | tr -d '\n' >/root/token-full; echo >>/root/token-full
pveum user token add app@pve read --privsep 1 --output-format json | tr -d '\n' >/root/token-read; echo >>/root/token-read
pveum acl modify / --users app@pve --roles PVEAuditor,PVEVMAdmin,PVEDatastoreAdmin,PVESDNUser
pveum acl modify / --tokens 'app@pve!read' --roles PVEAuditor
EOF
secret() { pve cat "/root/token-$1" | sed 's/.*"value" *: *"\([^"]*\)".*/\1/'; }
cat >env <<EOF
GN_PVE_DIR=$PWD
GN_PVE_PORT=18006
GN_PVE_SSH_PORT=10022
GN_PVE_TOKEN_FULL=$(secret full)
GN_PVE_TOKEN_READ=$(secret read)
EOF
# The list of updates is made when it is asked for the first time; the
# guests that boot meanwhile slow it down.
pve 'time pvesh get /nodes/$(hostname)/apt/update --output-format json >/dev/null'
log 'Probe: SFTP inside a container through its node'
(
  set +e
  o=(-i key -p 10022 -o BatchMode=yes -o UserKnownHostsFile=known_hosts -o LogLevel=ERROR root@127.0.0.1)
  c100() { ssh "${o[@]}" /usr/sbin/pct exec "${1:-100}" -- /usr/lib/openssh/sftp-server; }
  export -f c100
  printf '#!/bin/bash\nexec ssh -i %q/key -p 10022 -o BatchMode=yes -o UserKnownHostsFile=%q/known_hosts -o LogLevel=ERROR root@127.0.0.1 "/usr/sbin/pct exec 100 -- /usr/lib/openssh/sftp-server"\n' "$PWD" "$PWD" >via-pct
  chmod +x via-pct
  pve 'pct exec 100 -- sh -c "ls -l /usr/lib/openssh/sftp-server; dpkg-query -W openssh-sftp-server; grep -i ^permitroot /etc/ssh/sshd_config; systemctl is-active ssh ssh.socket"'
  # Every byte value, and much of it.
  python3 -c 'import os,sys; sys.stdout.buffer.write(bytes(range(256))*4096 + os.urandom(31<<20))' >probe.bin
  echo "--- up and down"; date +%s.%N
  time printf 'put probe.bin /root/probe.bin\nls -ln /root/probe.bin\nget /root/probe.bin probe.back\nls -l /etc/hostname\nget /etc/hostname ct.hostname\n' | sftp -D ./via-pct -b - 2>&1
  sha256sum probe.bin probe.back; cat ct.hostname
  echo "--- sizes over the own way, for comparison"
  time printf 'put probe.bin /root/probe.bin\n' | sftp -i key -P 10022 -o UserKnownHostsFile=known_hosts -b - root@127.0.0.1 2>&1
  echo "--- owner seen on the node"
  pve 'p=$(lxc-info -n 100 -p -H); ls -ln /proc/$p/root/root/probe.bin; cat /proc/$p/uid_map; tr "\0" "\n" </proc/$p/environ | head -5'
  echo "--- absolute symlink of the container: inside / through proc on the node"
  pve 'pct exec 100 -- ln -sfn /etc /root/way-out; p=$(lxc-info -n 100 -p -H); echo "node reads: $(cat /proc/$p/root/root/way-out/hostname)"'
  printf 'get /root/way-out/hostname ct.link\n' | sftp -D ./via-pct -b - 2>&1; echo "sftp in the container reads: $(cat ct.link)"
  echo "--- what the server inside runs as"
  (sleep 4; printf 'x') | timeout 6 ./via-pct >/dev/null 2>&1 &
  sleep 2; pve 'ps -eo pid,user,args | grep [s]ftp-server; for q in $(pgrep -f openssh/sftp-server); do echo "== $q"; grep -E "Uid|CapEff|CapBnd|NoNewPrivs|Seccomp:" /proc/$q/status; cat /proc/$q/attr/current; tr "\0" "\n" </proc/$q/environ; done'
  wait
  echo "--- not there, stopped, unknown"
  pve 'pct exec 100 -- /no/sftp-server </dev/null'; echo "exit $?"
  pve 'pct exec 999 -- /usr/lib/openssh/sftp-server </dev/null'; echo "exit $?"
  pve 'pct create 109 "local:vztmpl/$(cat /root/template)" --storage thin --rootfs thin:2 --unprivileged 1 >/dev/null; pct exec 109 -- /usr/lib/openssh/sftp-server </dev/null; echo "exit $?"; pct destroy 109 >/dev/null'
  echo "--- left behind after a cut connection"
  timeout -s KILL 3 bash -c 'sleep 60 | ./via-pct' >/dev/null 2>&1; pkill -KILL -f 'pct exec 100 -- /usr/lib/openssh' ; sleep 5
  pve 'pgrep -af openssh/sftp-server || echo none'
  echo "--- start-up time"
  time (printf 'pwd\n' | sftp -D ./via-pct -b - 2>&1)
  echo "--- without root"
  pve 'useradd -m plain; su plain -c "/usr/sbin/pct exec 100 -- true"; echo "exit $?"'
  echo "--- file access of the API"
  pve 'pvesh ls /nodes/$(hostname)/lxc/100; pvesh usage /nodes/$(hostname)/storage/local/file-restore/download -v | head -40'
  pve 'pct exec 100 -- rm -f /root/probe.bin /root/way-out; rm -f /root/probe.bin; userdel -r plain' >/dev/null 2>&1
) || true
log 'Ready'
pve 'pveversion; pct list; qm list; pvesm status; free -m | sed -n 2p'
