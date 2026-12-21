/// Trimmed outputs of the maintenance scripts, captured in disposable
/// containers (Ubuntu 22.04/24.04, dnf 4) and anonymised.
library;

final digestA = 'a' * 64;
final digestB = 'b' * 64;

const osUbuntu2404 = '''
|PRETTY_NAME="Ubuntu 24.04.3 LTS"
|NAME="Ubuntu"
|VERSION_ID="24.04"
|VERSION_CODENAME=noble
|ID=ubuntu
|ID_LIKE=debian''';

const osDebian12 = '''
|PRETTY_NAME="Debian GNU/Linux 12 (bookworm)"
|NAME="Debian GNU/Linux"
|VERSION_ID="12"
|VERSION_CODENAME=bookworm
|ID=debian''';

String aptCheck({
  String os = osUbuntu2404,
  String extra = '',
  String plan = aptPlan,
  int sim = 0,
  int refresh = 0,
  String audit = '',
  String kernel = '6.8.12-4-pve',
  bool end = true,
}) =>
    '''
Welcome banner that must not matter
@proto=1
@uid=0
@host=web
@arch=x86_64
@now=1797886525
@boot=2b29d4ab-9b54-4df6-9087-b0d96b9a6a86-49288
@ident=$digestA
@pm=apt
@init=systemd
@container=1
@@os
$os
@@space
|/dev/mapper/root   8154588 1930496 5790092      26% /
|/dev/sda2           482922  131313  322577      29% /boot
@@macs
|00:00:00:00:00:00
|BC:24:11:00:00:01
@refresh=$refresh
@@refresh_log
@lists=1797886530
@sim=$sim
@@plan
$plan
@digest=$digestB
@@kept
|  phased-one phased-two
@@sim_errors
@@size
|Need to get 22.5 MB of archives.
|After this operation, 60.4 kB of additional disk space will be used.
@@titles
|base-files\tDebian base system miscellaneous files
|libc6\tGNU C Library: Shared libraries
@@held
|docker-ce
@@audit
$audit
$extra
@kernel=$kernel
@@stale
|nginx
|sshd
${end ? '@@end' : ''}
''';

const aptPlan = '''
|Inst base-files [13ubuntu10.3] (13ubuntu10.5 Ubuntu:24.04/noble-updates [amd64])
|Inst libc6 [2.39-0ubuntu8.5] (2.39-0ubuntu8.13 Ubuntu:24.04/noble-updates, Ubuntu:24.04/noble-security [amd64]) [libpam-modules:amd64 on libc6:amd64] []
|Inst linux-image-new (6.8.0-90 Ubuntu:24.04/noble-updates [amd64])''';

const dnfPlan = '''
|kernel-core.x86_64 6.11.4-301.fc41 updates
|openssl-libs.x86_64 1:3.2.4-1.fc41 updates''';
