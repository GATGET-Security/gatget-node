/// Starts the SFTP server of a container inside of it, from its Proxmox node
/// (ADR 0036). Pure text and numbers: no path, no name and nothing a user
/// typed reaches the shell of the node.
library;

/// What stands between the node and the files of a container.
enum ContainerProblem {
  /// The node does not have it: moved to another node, or deleted.
  notHere,

  /// Another container has its number now.
  changed,

  /// Switched off, or paused.
  stopped,

  /// It has no program that serves files (`sftp-server`), or no shell.
  noServer,

  /// It was started, but nothing came back.
  failed,
}

final class ContainerException implements Exception {
  const ContainerException(this.problem);
  final ContainerProblem problem;

  /// Whether trying again later is worth it.
  bool get mayPass => problem == ContainerProblem.stopped || problem == ContainerProblem.failed;

  @override
  String toString() => 'ContainerException(${problem.name})';
}

abstract final class ContainerCommand {
  /// Without a word from the app for so long, the node ends the session. The
  /// app sends something every [heartbeat] as long as it runs.
  static const silence = Duration(seconds: 120);
  static const heartbeat = Duration(seconds: 25);

  static const _marks = r'^[0-9A-Za-z:=/_.+-]{1,200}$';
  static const _node = r'^[A-Za-z0-9]([A-Za-z0-9-]{0,62}[A-Za-z0-9])?$';

  static bool isMark(String s) => RegExp(_marks).hasMatch(s);

  /// The command for the SSH user on [node]. [marks] tell the container from
  /// a later one with the same number; one of them has to match.
  static String build({
    required String node,
    required int vmid,
    required Set<String> marks,
    required bool sudo,
    Duration silence = silence,
  }) {
    if (vmid < 100 || vmid > 999999999) throw ArgumentError.value(vmid, 'vmid');
    if (!RegExp(_node).hasMatch(node)) throw ArgumentError.value(node, 'node');
    if (marks.isEmpty || !marks.every(isMark)) throw ArgumentError.value(marks, 'marks');
    return '${sudo ? '/usr/bin/sudo -n ' : ''}$_environment/usr/bin/perl -e \'$_program\' -- '
        '$node $vmid ${silence.inSeconds} ${marks.join(' ')}';
  }

  /// The variables of the SSH session (with the address of the phone, or a
  /// secret from a profile) are none of the business of the container.
  static const _environment =
      '/usr/bin/env -i PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin '
      'HOME=/root USER=root LOGNAME=root SHELL=/bin/sh LANG=C.UTF-8 ';

  /// Where systems keep it. Looked for by the shell of the container, never
  /// from the node.
  static const serverPaths = [
    '/usr/lib/openssh/sftp-server',
    '/usr/libexec/openssh/sftp-server',
    '/usr/lib/ssh/sftp-server',
    '/usr/libexec/ssh/sftp-server',
    '/usr/lib/sftp-server',
    '/usr/libexec/sftp-server',
    '/run/current-system/sw/libexec/sftp-server',
  ];

  static ContainerProblem? problemOf(int? exitCode) => switch (exitCode) {
    81 => ContainerProblem.notHere,
    82 => ContainerProblem.changed,
    83 => ContainerProblem.stopped,
    84 => ContainerProblem.noServer,
    85 => ContainerProblem.failed,
    _ => null,
  };

  /// Runs on the node, in Perl, which Proxmox itself is written in. No single
  /// quotes and no backslashes: it stands in single quotes, for any shell. For
  /// a C shell also no `!` before anything but a space or `=`.
  ///
  /// 1. The container has to be on this node, be the expected one, and run.
  /// 2. `pct exec` starts its own `sftp-server`, with pipes of its own.
  /// 3. What the app sends goes in, what the server says goes out. Before the
  ///    first answer goes out, 1. is looked at once more: from then on the
  ///    process belongs to this container and ends with it.
  ///    What goes to the error output is read and thrown away: a file of the
  ///    node in its place would be one a privileged container can change.
  /// 4. When the app closes, falls silent or is cut off, everything that was
  ///    started here ends: after five seconds by force.
  static final _program = _source
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .join(' ')
      .replaceFirst('PATHS', serverPaths.join(' '));

  static const _source = r'''
use strict;
use POSIX ();
use Time::HiRes ();
my ($node, $id, $silence, @want) = @ARGV;
exit 85 unless @want && $id =~ /^[1-9][0-9]{2,8}$/ && $silence =~ /^[1-9][0-9]{0,4}$/;
$0 = "gatget-node: files of container $id";
$SIG{PIPE} = "IGNORE";
sub now { Time::HiRes::clock_gettime(Time::HiRes::CLOCK_MONOTONIC()) }
sub problem {
  my $here = readlink("/etc/pve/local");
  return 81 unless defined $here && $here eq "nodes/$node";
  open(my $f, "<", "/etc/pve/nodes/$node/lxc/$id.conf") or return 81;
  my (%mark, $disk);
  while (my $l = <$f>) {
    last if $l =~ /^[[]/;
    if ($l =~ /^net[0-9]+:/) {
      $mark{lc $1} = 1 while $l =~ /=((?:[0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2})(?=[,[:space:]]|$)/g;
    }
    $disk = "rootfs=$1" if $l =~ /^rootfs:[ ]*([^,[:space:]]+)/;
  }
  close($f);
  $mark{$disk} = 1 if defined $disk && keys(%mark) == 0;
  return 82 unless grep { $mark{$_} } @want;
  open(my $s, "-|", "/usr/bin/lxc-info", "-n", $id, "-s") or return 85;
  my $state = join("", <$s>);
  close($s);
  return $state =~ /RUNNING/ ? 0 : 83;
}
if (my $p = problem()) { exit $p }
pipe(my $from_app, my $to_server) or exit 85;
pipe(my $from_server, my $to_app) or exit 85;
pipe(my $from_errors, my $to_nobody) or exit 85;
my $pid = fork();
exit 85 unless defined $pid;
if (! $pid) {
  $SIG{PIPE} = "DEFAULT";
  POSIX::setsid();
  chdir("/");
  umask(022);
  open(STDIN, "<&", $from_app) or POSIX::_exit(85);
  open(STDOUT, ">&", $to_app) or POSIX::_exit(85);
  open(STDERR, ">&", $to_nobody) or POSIX::_exit(85);
  exec("/usr/sbin/pct", "exec", $id, "--", "/bin/sh", "-c",
    q{for p in PATHS; do if [ -x "$p" ]; then exec "$p"; fi; done; exit 84});
  POSIX::_exit(85);
}
close($from_app);
close($to_app);
close($to_nobody);
my $stop = 0;
$SIG{$_} = sub { $stop = 1 } for qw(TERM INT HUP);
eval {
  require Sys::Syslog;
  Sys::Syslog::openlog("gatget-node", "ndelay,pid", "authpriv");
  Sys::Syslog::syslog("info", "%s", "files of container $id opened");
};
for my $h ($to_server, *STDOUT) {
  my $flags = fcntl($h, 3, 0);
  fcntl($h, 4, $flags | POSIX::O_NONBLOCK()) if defined $flags;
}
my ($in, $out, $app, $server, $errors, $seen, $code) = ("", "", 1, 1, 1, 0, 0);
my $limit = 1048576;
my $heard = now();
while (! $stop) {
  last if now() - $heard > $silence;
  last if ! $app && ! length($in);
  last if ! $server && ! length($out);
  my ($r, $w) = ("", "");
  vec($r, 0, 1) = 1 if $app && length($in) < $limit;
  vec($r, fileno($from_server), 1) = 1 if $server && length($out) < $limit;
  vec($r, fileno($from_errors), 1) = 1 if $errors;
  vec($w, fileno($to_server), 1) = 1 if length($in);
  vec($w, 1, 1) = 1 if length($out);
  my $n = select($r, $w, undef, 2);
  next if $n <= 0;
  if (vec($r, 0, 1)) {
    my $got = sysread(STDIN, $in, 65536, length($in));
    if ($got) { $heard = now() } elsif (defined $got || $! != POSIX::EINTR()) { $app = 0 }
  }
  if (vec($r, fileno($from_errors), 1)) {
    my $got = sysread($from_errors, my $unread, 65536);
    if (not $got and (defined $got or $! != POSIX::EINTR())) { $errors = 0 }
  }
  if (vec($r, fileno($from_server), 1)) {
    my $got = sysread($from_server, $out, 65536, length($out));
    if (! $got && (defined $got || $! != POSIX::EINTR())) { $server = 0 }
    elsif ($got && ! $seen) { $seen = 1; if ($code = problem()) { $out = ""; last } }
  }
  if (length($in) && vec($w, fileno($to_server), 1)) {
    my $put = syswrite($to_server, $in);
    if (defined $put) { substr($in, 0, $put) = "" } elsif ($! != POSIX::EINTR() && $! != POSIX::EAGAIN()) { $in = ""; $server = 0 if ! length($out) }
  }
  if (length($out) && vec($w, 1, 1)) {
    my $put = syswrite(STDOUT, $out);
    if (defined $put) { substr($out, 0, $put) = "" } elsif ($! != POSIX::EINTR() && $! != POSIX::EAGAIN()) { last }
  }
}
close($to_server);
close($from_server);
close($from_errors);
my ($gone, $status) = (0, 0);
sub gone {
  my $until = now() + $_[0];
  while (! $gone) {
    my $p = waitpid($pid, POSIX::WNOHANG());
    if ($p) { $gone = 1; $status = $?; last }
    last if now() > $until;
    select(undef, undef, undef, 0.05);
  }
  return $gone;
}
sub family {
  my (%of, @all);
  for my $d (glob("/proc/[1-9]*")) {
    open(my $f, "<", "$d/stat") or next;
    my $l = join("", <$f>);
    push @{$of{$2}}, $1 if $l =~ /^([0-9]+) .*[)] [A-Za-z] ([0-9]+) /s;
  }
  my @next = ($pid);
  while (@next) { my $p = shift @next; push @all, $p; push @next, @{$of{$p} || []} }
  return reverse @all;
}
if (! gone(5)) {
  kill("KILL", family());
  gone(5);
}
eval { Sys::Syslog::syslog("info", "%s", "files of container $id closed") };
exit $code if $code;
exit 0 if $seen;
my $said = $status >> 8;
exit($said == 84 || $said == 127 || $said == 126 ? 84 : 85);
''';
}
