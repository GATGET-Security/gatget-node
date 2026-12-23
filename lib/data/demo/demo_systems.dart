import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../core/maintenance/maintenance.dart';
import '../maintenance/target.dart';
import 'demo_docker.dart';

const _gib = 1024 * 1024 * 1024;

/// Software side of one simulated system: what is installed, what is
/// outdated, and how an update of it goes.
final class DemoSystem {
  DemoSystem({
    required this.key,
    required this.os,
    this.packageManager = PackageManager.apt,
    this.updates = const [],
    this.kernel = '6.14.11-4-pve',
    this.newestKernel,
    this.inContainer = true,
    this.keptBack = const [],
    this.held = const [],
    this.stale = const [],
    this.keptConfigs = const [],
    this.sources = const [],
    this.services = const [],
    this.total = 8 * _gib,
    this.free = 4 * _gib,
    this.installFails = false,
    this.needsRestartAfterUpdate = false,
    this.busyChecks = 0,
    this.downloadSize = 0,
    this.lastRefresh,
    this.docker,
  });

  final String key;
  OsRelease os;
  final PackageManager packageManager;
  List<PackageUpdate> updates;
  final String kernel;
  String? newestKernel;
  final bool inContainer;
  final List<String> keptBack;
  final List<String> held;
  List<String> stale;
  final List<String> keptConfigs;
  List<PackageSource> sources;
  final List<String> services;
  final int total;
  final int free;

  /// The first installation ends with a broken package.
  bool installFails;
  final bool needsRestartAfterUpdate;

  /// The package manager is in use for the next so many checks.
  int busyChecks;
  final int downloadSize;
  DateTime? lastRefresh;
  DemoDocker? docker;
  bool rebootFlag = false;
  String? broken;
  DateTime? restartedAt;
  final jobs = <String, DemoJob>{};

  String get ident => _digest('demo|$key');
  String get planDigest => _digest([for (final u in updates) '${u.name}=${u.to}'].join('\n'));

  static String _digest(String s) => sha256.convert(utf8.encode(s)).toString();

  void restarted(DateTime at) {
    restartedAt = at;
    rebootFlag = false;
    stale = const [];
  }

  bool get _usesNewKernel => restartedAt != null && newestKernel != null;

  SystemReport report(DateTime now, {bool refreshed = false}) {
    if (refreshed) lastRefresh = now;
    final busy = busyChecks > 0;
    if (busy) busyChecks--;
    return SystemReport(
      checkedAt: now,
      ident: ident,
      os: os,
      packageManager: packageManager,
      kernel: _usesNewKernel ? newestKernel : kernel,
      inContainer: inContainer,
      updates: [...updates]
        ..sort((a, b) => a.security == b.security ? a.name.compareTo(b.name) : (a.security ? -1 : 1)),
      planDigest: packageManager.managed ? planDigest : null,
      keptBack: keptBack,
      held: held,
      brokenDetails: broken,
      downloadSize: packageManager == PackageManager.apt ? (updates.isEmpty ? 0 : downloadSize) : null,
      diskDelta: updates.length * 80000,
      indexAge: lastRefresh,
      reboot: rebootNeed,
      staleProcesses: stale,
      space: [FreeSpace('/', total, free)],
      problems: {if (busy) CheckProblem.busy, if (broken != null) CheckProblem.brokenPackages},
      busyWith: busy ? 'unattended-upgr' : null,
      jobs: jobs.keys.toList(),
      docker: docker != null,
    );
  }

  RebootNeed get rebootNeed => rebootFlag
      ? RebootNeed.flagged
      : newestKernel != null && !_usesNewKernel
      ? RebootNeed.newerKernel
      : inContainer && stale.isNotEmpty
      ? RebootNeed.services
      : RebootNeed.none;

  /// Which start of the system this is, like the real scripts report it.
  String get bootId => '0-${restartedAt?.millisecondsSinceEpoch ?? 0}';

  ReadinessFacts readiness() => ReadinessFacts(
    ident: ident,
    os: os,
    inContainer: inContainer,
    space: [FreeSpace('/', total, free)],
    pending: updates.length,
    held: held,
    brokenDetails: broken,
    sources: sources,
    services: services,
    releaseUpgrader: os.id == 'ubuntu',
    releasePrompt: os.id == 'ubuntu' ? 'lts' : null,
    reboot: rebootNeed,
  );

  /// Reacts to the guided upgrade commands typed into the demo console.
  /// `null` for commands the system does not simulate.
  String? execute(String command, DateTime now) {
    final path = nextUpgrade(os);
    if (command.startsWith('cp -a /etc/apt ')) return '';
    if (path == null || path.id != os.id) {
      return command.startsWith('apt-get') || command == 'do-release-upgrade'
          ? '0 upgraded, 0 newly installed, 0 to remove and 0 not upgraded. (demo)\n'
          : null;
    }
    if (command.startsWith('find /etc/apt/') && command.contains('s/${path.fromCodename}/${path.toCodename}/g')) {
      sources = [
        for (final s in sources)
          PackageSource(
            origin: s.origin,
            label: s.label,
            codename: s.codename?.replaceFirst(path.fromCodename, path.toCodename),
            suite: s.suite,
            component: s.component,
            site: s.site,
          ),
      ];
      updates = [
        for (final p in ['base-files', 'libc6', 'openssh-server', 'systemd'])
          PackageUpdate(name: p, from: path.from, to: path.to),
      ];
      return '';
    }
    final switched = sources.any((s) => s.codename?.startsWith(path.toCodename) ?? false);
    void finish() {
      os = releaseOf(path.id, path.to, path.toCodename);
      updates = const [];
      rebootFlag = true;
    }

    switch (command) {
      case 'apt-get update':
        lastRefresh = now;
        return 'Get:1 http://deb.debian.org/debian ${sources.firstOrNull?.codename ?? ''} InRelease (demo)\n'
            'Reading package lists... Done\n';
      case 'apt-get upgrade --without-new-pkgs':
        return switched ? '143 upgraded, 0 newly installed, 0 to remove. (demo)\n' : '0 upgraded. (demo)\n';
      case 'apt-get full-upgrade' when switched:
      case 'do-release-upgrade' when path.id == 'ubuntu':
        finish();
        return 'Setting up base-files ... (demo)\nThe system is now ${os.displayName}. Restart to finish. (demo)\n';
      case 'apt-get full-upgrade':
        return '0 upgraded. (demo)\n';
    }
    return null;
  }
}

final class DemoJob {
  DemoJob({
    required this.id,
    required this.startedAt,
    required this.packages,
    required this.fails,
    this.planChanged = false,
    this.docker,
  });
  final String id;
  final DateTime startedAt;
  final List<PackageUpdate> packages;
  final bool fails;

  /// The confirmed plan was no longer the current one: nothing is installed.
  final bool planChanged;

  /// Set when the job changes containers instead of packages.
  final DemoDockerJob? docker;
  DateTime? finishedAt;
}

OsRelease releaseOf(String id, String version, String codename) => switch (id) {
  'debian' => OsRelease(id: id, version: version, codename: codename, name: 'Debian GNU/Linux $version ($codename)'),
  'ubuntu' => OsRelease(
    id: id,
    version: version,
    codename: codename,
    name: 'Ubuntu $version LTS',
    idLike: const ['debian'],
  ),
  _ => OsRelease(id: id, version: version, codename: codename),
};

PackageSource _debian(String codename, {bool security = false}) => PackageSource(
  origin: 'Debian',
  label: security ? 'Debian-Security' : 'Debian',
  codename: security ? '$codename-security' : codename,
  suite: security ? 'stable-security' : 'stable',
  component: 'main',
  site: security ? 'http://security.debian.org/debian-security' : 'http://deb.debian.org/debian',
);

const _security = 'Debian-Security:12/oldstable-security';

/// Software states of the demo homelab, one scenario per system.
Map<String, DemoSystem> demoSystems(DateTime now) {
  final systems = [
    // Node: updates including a kernel, so a restart is needed afterwards.
    DemoSystem(
      key: MaintenanceTarget.nodeKey('pve'),
      os: const OsRelease(id: 'proxmox', version: '9.1.2', codename: 'trixie', name: 'Proxmox VE 9.1.2'),
      inContainer: false,
      total: 94 * _gib,
      free: 81 * _gib,
      downloadSize: 142000000,
      lastRefresh: now.subtract(const Duration(hours: 7)),
      updates: const [
        PackageUpdate(
          name: 'openssl',
          from: '3.5.1-1',
          to: '3.5.1-1+deb13u1',
          title: 'Secure Sockets Layer toolkit - cryptographic utility',
          origin: 'Debian-Security:13/stable-security',
          security: true,
        ),
        PackageUpdate(
          name: 'proxmox-kernel-6.14',
          from: '6.14.11-4',
          to: '6.14.11-5',
          title: 'Latest Proxmox Kernel Image',
          origin: 'Proxmox Debian Repository:stable',
        ),
        PackageUpdate(
          name: 'pve-manager',
          from: '9.1.2',
          to: '9.1.3',
          title: 'Proxmox Virtual Environment Management Tools',
          origin: 'Proxmox Debian Repository:stable',
        ),
        PackageUpdate(
          name: 'zfsutils-linux',
          from: '2.3.4-pve1',
          to: '2.3.5-pve1',
          title: 'command-line tools to manage OpenZFS filesystems',
          origin: 'Proxmox Debian Repository:stable',
        ),
      ],
    ),
    // File server: Debian 12 with security updates, a changed
    // configuration file and an upgrade path to Debian 13.
    DemoSystem(
      key: 'guest/100',
      os: releaseOf('debian', '12', 'bookworm'),
      downloadSize: 38400000,
      lastRefresh: now.subtract(const Duration(hours: 5)),
      stale: const ['smbd', 'nmbd'],
      keptConfigs: const ['/etc/samba/smb.conf.dpkg-dist'],
      needsRestartAfterUpdate: true,
      sources: [_debian('bookworm'), _debian('bookworm', security: true)],
      updates: const [
        PackageUpdate(
          name: 'libc6',
          from: '2.36-9+deb12u10',
          to: '2.36-9+deb12u13',
          title: 'GNU C Library: Shared libraries',
          origin: _security,
          security: true,
        ),
        PackageUpdate(
          name: 'libssl3',
          from: '3.0.16-1~deb12u1',
          to: '3.0.17-1~deb12u2',
          title: 'Secure Sockets Layer toolkit - shared libraries',
          origin: _security,
          security: true,
        ),
        PackageUpdate(
          name: 'openssh-server',
          from: '1:9.2p1-2+deb12u6',
          to: '1:9.2p1-2+deb12u7',
          title: 'secure shell (SSH) server',
          origin: _security,
          security: true,
        ),
        PackageUpdate(
          name: 'samba',
          from: '2:4.17.12+dfsg-0+deb12u1',
          to: '2:4.17.12+dfsg-0+deb12u2',
          title: 'SMB/CIFS file, print, and login server for Unix',
          origin: 'Debian:12.13/oldstable',
        ),
        PackageUpdate(
          name: 'samba-common',
          from: '2:4.17.12+dfsg-0+deb12u1',
          to: '2:4.17.12+dfsg-0+deb12u2',
          title: 'common files used by both the Samba server and client',
          origin: 'Debian:12.13/oldstable',
        ),
        PackageUpdate(
          name: 'nfs-kernel-server',
          from: '1:2.6.2-4+deb12u1',
          to: '1:2.6.2-4+deb12u2',
          title: 'support for NFS kernel server',
          origin: 'Debian:12.13/oldstable',
        ),
        PackageUpdate(
          name: 'base-files',
          from: '12.4+deb12u11',
          to: '12.4+deb12u13',
          title: 'Debian base system miscellaneous files',
          origin: 'Debian:12.13/oldstable',
        ),
        PackageUpdate(
          name: 'tzdata',
          from: '2025b-0+deb12u1',
          to: '2025b-0+deb12u2',
          title: 'time zone and daylight-saving time data',
          origin: 'Debian:12.13/oldstable',
        ),
      ],
    ),
    // Up to date.
    DemoSystem(
      key: 'guest/101',
      os: releaseOf('debian', '13', 'trixie'),
      total: 4 * _gib,
      free: 2900000000,
      lastRefresh: now.subtract(const Duration(hours: 5)),
      sources: [_debian('trixie'), _debian('trixie', security: true)],
    ),
    // Ubuntu with a third-party package source.
    DemoSystem(
      key: 'guest/103',
      os: releaseOf('ubuntu', '22.04', 'jammy'),
      total: 32 * _gib,
      free: 18 * _gib,
      downloadSize: 91000000,
      lastRefresh: now.subtract(const Duration(days: 9)),
      held: const ['jellyfin-ffmpeg7'],
      sources: const [
        PackageSource(
          origin: 'Ubuntu',
          label: 'Ubuntu',
          codename: 'jammy',
          suite: 'jammy-updates',
          component: 'main',
          site: 'http://archive.ubuntu.com/ubuntu',
        ),
        PackageSource(
          origin: 'Jellyfin',
          label: 'Jellyfin',
          codename: 'jammy',
          component: 'main',
          site: 'https://repo.jellyfin.example/ubuntu',
        ),
      ],
      updates: const [
        PackageUpdate(
          name: 'jellyfin-server',
          from: '10.11.4+ubu2204',
          to: '10.11.5+ubu2204',
          title: 'Jellyfin is the Free Software Media System.',
          origin: 'Jellyfin:jammy',
        ),
        PackageUpdate(
          name: 'jellyfin-web',
          from: '10.11.4+ubu2204',
          to: '10.11.5+ubu2204',
          title: 'Jellyfin web client',
          origin: 'Jellyfin:jammy',
        ),
        PackageUpdate(
          name: 'curl',
          from: '7.81.0-1ubuntu1.20',
          to: '7.81.0-1ubuntu1.21',
          title: 'command line tool for transferring data with URL syntax',
          origin: 'Ubuntu:22.04/jammy-security',
          security: true,
        ),
        PackageUpdate(
          name: 'tzdata',
          from: '2025b-0ubuntu0.22.04.1',
          to: '2025c-0ubuntu0.22.04.1',
          title: 'time zone and daylight-saving time data',
          origin: 'Ubuntu:22.04/jammy-updates',
        ),
      ],
    ),
    // The installation fails: a package cannot be configured.
    DemoSystem(
      key: 'guest/105',
      os: releaseOf('debian', '12', 'bookworm'),
      free: 1300000000,
      downloadSize: 2100000,
      lastRefresh: now.subtract(const Duration(days: 40)),
      installFails: true,
      sources: [_debian('bookworm'), _debian('bookworm', security: true)],
      updates: const [
        PackageUpdate(
          name: 'nginx',
          from: '1.22.1-9+deb12u2',
          to: '1.22.1-9+deb12u3',
          title: 'small, powerful, scalable web/proxy server',
          origin: _security,
          security: true,
        ),
      ],
    ),
    // Automatic updates are running when it is checked for the first time.
    DemoSystem(
      key: 'guest/106',
      os: releaseOf('debian', '12', 'bookworm'),
      total: 64 * _gib,
      free: 24 * _gib,
      busyChecks: 1,
      downloadSize: 12600000,
      services: const ['mariadb-server 1:10.11.14-0+deb12u2', 'php8.2-fpm 8.2.29-1~deb12u1'],
      lastRefresh: now.subtract(const Duration(hours: 20)),
      sources: [_debian('bookworm'), _debian('bookworm', security: true)],
      updates: const [
        PackageUpdate(
          name: 'mariadb-server',
          from: '1:10.11.11-0+deb12u1',
          to: '1:10.11.14-0+deb12u2',
          title: 'MariaDB database server binaries',
          origin: 'Debian:12.13/oldstable',
        ),
        PackageUpdate(
          name: 'php8.2-fpm',
          from: '8.2.28-1~deb12u1',
          to: '8.2.29-1~deb12u1',
          title: 'server-side, HTML-embedded scripting language (FPM-CGI binary)',
          origin: _security,
          security: true,
        ),
      ],
    ),
    // An appliance that updates itself: recognised, not supported.
    DemoSystem(
      key: 'guest/200',
      os: const OsRelease(id: 'hassos', version: '16.3', name: 'Home Assistant OS 16.3'),
      packageManager: PackageManager.none,
      inContainer: false,
    ),
  ];
  final docker = demoDocker();
  return {for (final s in systems) s.key: s..docker = docker[s.key]};
}
