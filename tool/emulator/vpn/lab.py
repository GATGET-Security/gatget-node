#!/usr/bin/env python3
"""Homes, routers and foreign networks for the VPN tests, on the machine that
runs the emulator. Everything is made here, for this run (docs/testing.md).

    sudo python3 tool/emulator/vpn/lab.py <dir> <home server command…>

Network namespaces `home` and `office` both use 192.168.178.0/24, as two
FRITZ!Boxes do. Each has a WireGuard server that the emulator reaches at
10.0.2.2, and a pretend Proxmox VE at 192.168.178.10. `cafe` is somebody
else's network, with the same addresses and another server at .10.

The test tells it over HTTP on 127.0.0.1 where the phone is and what happens
there. It changes routes and settings of the emulator: only for throw-away
machines.
"""
import json
import os
import re
import signal
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

NET, PVE, ROUTER = '192.168.178.0/24', '192.168.178.10', '192.168.178.1'
PLACES = ['home', 'office', 'cafe', 'away']
HOMES = {'home': 51820, 'office': 51821}
PORT = 8099
OTHER = 'dev.gatget.othervpn'
APP = 'dev.gatget.node'


def run(*cmd, check=True, text=None, timeout=60):
    r = subprocess.run(cmd, input=text, capture_output=True, text=True, timeout=timeout)
    if check and r.returncode:
        raise RuntimeError(f'{cmd[:6]}: {r.stderr.strip()[-400:]}')
    return r.stdout.strip()


def ip(*args, ns=None, check=True):
    return run('ip', *(['-n', ns] if ns else []), *args, check=check)


def adb(*args, check=False):
    return run('adb', '-s', 'emulator-5554', *args, check=check)


class Lab:
    def __init__(self, folder, server):
        self.dir, self.server = folder, server
        self.keys, self.processes = {}, []

    def key(self, name):
        if name not in self.keys:
            private = run('wg', 'genkey')
            self.keys[name] = (private, run('wg', 'pubkey', text=private))
        return self.keys[name]

    def start(self):
        for i, name in enumerate(PLACES):
            ip('netns', 'add', name)
            ip('link', 'set', 'lo', 'up', ns=name)
            # The Wi-Fi there.
            ip('link', 'add', f'wifi{i}', 'type', 'veth', 'peer', 'name', 'lan', 'netns', name)
            ip('addr', 'add', f'10.77.{i}.1/30', 'dev', f'wifi{i}')
            ip('link', 'set', f'wifi{i}', 'up')
            ip('addr', 'add', f'10.77.{i}.2/30', 'dev', 'lan', ns=name)
            ip('link', 'set', 'lan', 'up', ns=name)
            if name == 'away':
                # Forwards nothing: packets are lost, as on mobile data.
                continue
            ip('addr', 'add', f'{PVE}/32', 'dev', 'lo', ns=name)
            ip('addr', 'add', f'{ROUTER}/32', 'dev', 'lo', ns=name)
            if name in HOMES:
                self.wireguard(name)
            log = open(f'{self.dir}/{name}.log', 'w')
            self.processes.append(subprocess.Popen(
                ['ip', 'netns', 'exec', name, *self.server, name, PVE, self.dir], stdout=log, stderr=log))
        self.place('away')
        self.ssh()
        # For the check that none of them gets into a log.
        with open(f'{self.dir}/secrets', 'w') as f:
            f.writelines([self.key('phone')[0] + '\n'] + [open(f'{self.dir}/{n}.psk').read().strip() + '\n' for n in HOMES])

    def wireguard(self, name):
        dev = f'wg-{name}'
        if go := os.environ.get('LAB_WG_GO'):
            run(go, dev)
        else:
            ip('link', 'add', dev, 'type', 'wireguard')
        with open(f'{self.dir}/{name}.psk', 'w') as f:
            f.write(run('wg', 'genpsk'))
        # Over the pipe: AppArmor keeps `wg` away from other files.
        run('wg', 'setconf', dev, '/dev/stdin', text=(
            f'[Interface]\nListenPort = {HOMES[name]}\nPrivateKey = {self.key(name)[0]}\n'
            f'[Peer]\nPublicKey = {self.key("phone")[1]}\nPresharedKey = {open(f"{self.dir}/{name}.psk").read().strip()}\n'
            'AllowedIPs = 192.168.178.201/32\n'))
        # Its socket stays here, its network is the home.
        ip('link', 'set', dev, 'netns', name)
        ip('link', 'set', dev, 'up', ns=name)
        ip('route', 'add', '192.168.178.201/32', 'dev', dev, ns=name)

    def ssh(self):
        """The SSH server of the machine at home, with a key for the test."""
        for name in ('ssh_host', 'ssh_user'):
            run('ssh-keygen', '-q', '-t', 'ed25519', '-N', '', '-f', f'{self.dir}/{name}')
        os.makedirs('/run/sshd', exist_ok=True)
        with open(f'{self.dir}/sshd_config', 'w') as f:
            f.write(f'ListenAddress {PVE}:22\nHostKey {self.dir}/ssh_host\nPidFile none\nUsePAM no\n'
                    f'Subsystem sftp internal-sftp\nPasswordAuthentication no\nPermitRootLogin prohibit-password\nStrictModes no\n'
                    f'AuthorizedKeysFile {self.dir}/ssh_user.pub\n')
        self.processes.append(subprocess.Popen(
            ['ip', 'netns', 'exec', 'home', '/usr/sbin/sshd', '-D', '-f', f'{self.dir}/sshd_config']))

    # --- What the test asks for ----------------------------------------------

    def config(self, name):
        psk = open(f'{self.dir}/{name}.psk').read().strip()
        return (f'[Interface]\nPrivateKey = {self.key("phone")[0]}\nAddress = 192.168.178.201/24\n\n'
                f'[Peer]\nPublicKey = {self.key(name)[1]}\nPresharedKey = {psk}\nAllowedIPs = {NET}\n'
                f'Endpoint = 10.0.2.2:{HOMES[name]}\nPersistentKeepalive = 25\n')

    def place(self, name):
        """Where 192.168.178.0/24 leads without a VPN."""
        ip('route', 'replace', NET, 'via', f'10.77.{PLACES.index(name)}.2')

    def wifi(self, on):
        adb('shell', 'svc', 'wifi', 'enable' if on else 'disable')

    def other(self, mode):
        """The VPN of another app: `all` swallows everything, `some` leads
        elsewhere and leaves the rest alone, `off` ends it."""
        adb('shell', 'appops', 'set', OTHER, 'ACTIVATE_VPN', 'allow')
        # Not -W: the window is gone at once, and Android may wait for it forever.
        out = adb('shell', 'am', 'start', '-n', f'{OTHER}/.Main', '--es', 'mode', mode)
        for _ in range(30):
            if self.vpns() == (['other'] if mode != 'off' else []):
                break
            time.sleep(0.5)
        else:
            raise RuntimeError(f'other VPN: {mode}, {self.vpns()}, {out}')

    def uid(self, package):
        """Of an installed app; 0 without one."""
        m = re.search(rf'package:{re.escape(package)} uid:(\d+)', adb('shell', 'pm', 'list', 'packages', '-U', package))
        return int(m[1]) if m else 0

    def vpns(self):
        """Whose VPN is up, by the address of its interface."""
        names = {'192.168.178.201': 'app', '10.99.0.2': 'other'}
        out = adb('shell', 'ip', '-o', '-4', 'addr', 'show')
        return [names.get(a, a) for a in re.findall(r'\btun\d+\s+inet ([\d.]+)', out)]

    def vpn_uids(self):
        """The apps whose ordinary traffic goes through a VPN, in the rules of
        the kernel. Left out: rules for programs that ask for exactly this
        network (a mark with its number, or its interface). Android has those
        for root with every network."""
        found = set()
        for line in adb('shell', 'ip', 'rule').splitlines():
            if m := re.search(r'uidrange (\d+)-(\d+) lookup tun\d', line):
                print('rule:', line, flush=True)
                mark = re.search(r'fwmark (0x[0-9a-f]+)', line)
                if ' oif ' not in line and not (mark and int(mark[1], 16)):
                    found.add((int(m[1]), int(m[2])))
        return sorted(found)

    def outside(self, host, port):
        """Whether another program on the phone gets through to `host`."""
        out = adb('shell', f'echo | toybox nc -w 3 {host} {port} >/dev/null 2>&1; echo $?')
        return out.strip().endswith('0')

    def screen(self):
        adb('shell', 'uiautomator', 'dump', '/sdcard/w.xml')
        text = adb('exec-out', 'cat', '/sdcard/w.xml')
        try:
            return list(ET.fromstring(text[text.index('<?xml'):] if '<?xml' in text else text).iter('node'))
        except (ET.ParseError, ValueError):
            return []

    def press(self, pattern, seconds=40):
        """Taps what Android itself shows: a button, a file."""
        end = time.time() + seconds
        seen = []
        while time.time() < end:
            seen = self.screen()
            texts = [n.get('text') or '' for n in seen]
            if any("isn't responding" in t and 'GATGET' not in t for t in texts) and pattern != 'Wait':
                # Some program of Android, on a busy machine.
                self.press('Wait', seconds=5)
                continue
            for n in seen:
                label = [n.get('text') or '', n.get('content-desc') or '', n.get('resource-id') or '']
                if any(re.fullmatch(pattern, x) for x in label if x):
                    a, b, c, d = map(int, re.findall(r'\d+', n.get('bounds')))
                    adb('shell', 'input', 'tap', str((a + c) // 2), str((b + d) // 2))
                    return True
            time.sleep(0.5)
        labels = [n.get('text') or n.get('content-desc') or n.get('resource-id') for n in seen]
        raise RuntimeError(f'not on the screen: {pattern}; {[x for x in labels if x][:40]}')

    def pick(self, name):
        """Chooses a file in Android's own dialog."""
        try:
            return self.press(re.escape(name), seconds=8)
        except RuntimeError:
            self.press('Show roots|Navigate up|Open navigation drawer', seconds=8)
            self.press('Downloads?', seconds=8)
            return self.press(re.escape(name), seconds=15)

    def documents(self, name):
        """A folder of the phone as another app would have made it."""
        folder = f'/sdcard/Documents/{name}'
        adb('shell', f'rm -rf {folder}; mkdir -p "{folder}/sub dir"; printf one >{folder}/one.txt; '
                     f'printf two >"{folder}/sub dir/two.txt"', check=True)

    def pick_folder(self, name):
        """Hands a folder below Documents, where the dialog begins, to the app."""
        self.press(re.escape(name))
        time.sleep(2)
        self.press('(?i)use this folder|allow access to ".*"')
        self.press('(?i)allow')

    def synchronise(self):
        """Android's clock says that it is time for every planned job."""
        jobs = re.findall(rf'JOB #\w+/(\d+):.*{re.escape(APP)}/\S*SyncJobService', adb('shell', 'dumpsys', 'jobscheduler'))
        for job in sorted(set(jobs)):
            print(job, adb('shell', 'cmd', 'jobscheduler', 'run', '-f', APP, job).strip(), flush=True)
        return len(set(jobs))

    def job(self):
        """Why a job did not run: what Android and the app say about it."""
        jobs = adb('shell', 'dumpsys', 'jobscheduler', APP).splitlines()
        log = [x for x in adb('logcat', '-d', '-t', '3000').splitlines()
               if re.search(r'flutter|SyncJob|JobServiceContext|JobScheduler|AndroidRuntime', x)]
        return '\n'.join([*jobs[:60], *log[-40:]])

    def handle(self, path, q):
        one = lambda k, d='': q.get(k, [d])[0]
        match path:
            case '/config':
                return self.config(one('of'))
            case '/file':
                with open(f'{self.dir}/{one("name")}', 'w') as f:
                    f.write(self.config(one('of')))
                adb('push', f'{self.dir}/{one("name")}', '/sdcard/Download/', check=True)
                adb('shell', 'am', 'broadcast', '-a', 'android.intent.action.MEDIA_SCANNER_SCAN_FILE', '-d',
                    f'file:///sdcard/Download/{one("name")}')
            case '/place':
                self.place(one('at'))
                if one('wifi'):
                    self.wifi(one('wifi') == '1')
            case '/wireguard':
                # The router at home loses or gets back its VPN.
                ip('link', 'set', f'wg-{one("of")}', 'up' if one('on') == '1' else 'down', ns=one('of'))
                if one('on') == '1':
                    ip('route', 'replace', '192.168.178.201/32', 'dev', f'wg-{one("of")}', ns=one('of'))
            case '/other':
                self.other(one('mode'))
            case '/revoke':
                adb('shell', 'appops', 'set', APP, 'ACTIVATE_VPN', 'ignore', check=True)
            case '/press':
                self.press(one('what'))
            case '/pick':
                self.pick(one('name'))
            case '/documents':
                self.documents(one('name'))
            case '/pick_folder':
                self.pick_folder(one('name'))
            case '/tree':
                return sorted(adb('shell', f'cd /sdcard/Documents/{one("name")} && find . -type f').split('\n'))
            case '/synchronise':
                return self.synchronise()
            case '/job':
                return self.job()
            case '/back':
                adb('shell', 'input', 'keyevent', '4')
            case '/state':
                app = self.uid(APP)
                return {'vpns': self.vpns(), 'uids': self.vpn_uids(), 'app': app}
            case '/why':
                # How the phone would send a packet of the app to `host`.
                uid = self.uid(APP)
                return '\n'.join(adb('shell', c) for c in (
                    'ip rule', f'ip route get {one("host")} uid {uid}', 'ip -4 route show table all | grep -v "^local\\|^broadcast"',
                    'dumpsys connectivity | grep -m 12 "NetworkAgentInfo{"'))
            case '/outside':
                return self.outside(one('host'), one('port'))
            case '/requests':
                log = f'{self.dir}/{one("of")}.requests'
                lines = open(log).read().splitlines() if os.path.exists(log) else []
                if one('clear') == '1':
                    open(log, 'w').close()
                return lines
            case '/ssh':
                return open(f'{self.dir}/ssh_user').read()
            case '/pin':
                return open(f'{self.dir}/{one("of")}.pin').read()
            case _:
                raise RuntimeError('unknown')
        return True

    def stop(self):
        for p in self.processes:
            p.terminate()
        for name in PLACES:
            ip('netns', 'del', name, check=False)


def main():
    signal.signal(signal.SIGTERM, signal.default_int_handler)
    lab = Lab(sys.argv[1], sys.argv[2:])

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            url = urlparse(self.path)
            try:
                code, answer = 200, lab.handle(url.path, parse_qs(url.query))
            except Exception as e:  # The test shows it.
                code, answer = 500, f'{type(e).__name__}: {e}'
            print(url.path, url.query, code, str(answer)[:300] if 'config' not in url.path and 'ssh' not in url.path else '',
                  flush=True)
            body = json.dumps(answer).encode()
            self.send_response(code)
            self.send_header('Content-Length', str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *_):
            pass

    try:
        lab.start()
        print('ready', flush=True)
        ThreadingHTTPServer(('127.0.0.1', PORT), Handler).serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        lab.stop()


if __name__ == '__main__':
    main()
