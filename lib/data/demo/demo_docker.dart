import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../core/docker/docker.dart';
import '../../core/maintenance/maintenance.dart';
import '../docker/backend.dart';
import '../maintenance/backend.dart';
import '../maintenance/target.dart';
import '../ssh/ssh_session.dart';
import 'demo_maintenance.dart';
import 'demo_repository.dart';
import 'demo_systems.dart';

const _mib = 1024 * 1024;
const _gib = 1024 * _mib;

String _hash(String s) => sha256.convert(utf8.encode(s)).toString();

/// One simulated container; what an update changes is mutable.
final class DemoContainer {
  DemoContainer(
    this.name,
    this.image,
    this.version, {
    this.project,
    this.service,
    this.next,
    this.unasked,
    this.running = true,
    this.exitCode = 0,
    this.unhealthy = false,
    this.hasHealth = false,
    this.fails,
    this.manager,
    this.ports = const [],
    this.mounts = const [],
    this.network,
    this.memory = 90 * _mib,
    this.cpu = 0.004,
    this.size = 180 * _mib,
    this.age = const Duration(days: 24),
    this.policy = 'unless-stopped',
    this.privileged = false,
    this.log = const [],
  });

  String name;
  final String image;
  String version;
  final String? project;
  final String? service;

  /// Version the registry offers; `null` = the installed one.
  String? next;

  /// Why there is no answer about updates.
  final ImageCheck? unasked;
  bool running;
  int exitCode;
  bool unhealthy;
  final bool hasHealth;

  /// What goes wrong with the next update.
  JobFailure? fails;
  final String? manager;
  final List<DockerPort> ports;
  final List<DockerMount> mounts;
  final String? network;
  final int memory;
  final double cpu;
  final int size;
  final Duration age;
  final String policy;
  final bool privileged;
  final List<String> log;

  /// Version from before the last update.
  String? previous;
  String salt = '';
  DateTime? startedAt;

  bool get isKept => name.endsWith(DockerContainer.keptSuffix);
  String get id => _hash('container|$name|$version|$salt');
  String imageOf(String version) => 'sha256:${_hash('image|$image|$version')}';

  DockerContainer view(DateTime now) => DockerContainer(
    id: id,
    name: name,
    image: image,
    imageId: imageOf(version),
    state: running ? ContainerState.running : ContainerState.exited,
    health: !running || !hasHealth
        ? null
        : unhealthy
        ? ContainerHealth.unhealthy
        : ContainerHealth.healthy,
    exitCode: running ? 0 : exitCode,
    createdAt: startedAt ?? now.subtract(age),
    startedAt: startedAt ?? now.subtract(age),
    finishedAt: running ? null : (startedAt ?? now.subtract(age)).add(const Duration(minutes: 2)),
    restartPolicy: isKept ? 'no' : policy,
    networkMode: network ?? 'bridge',
    privileged: privileged,
    project: project,
    service: service,
    composeFiles: project == null ? const [] : ['/opt/$project/compose.yaml'],
    manager: manager,
    ports: running ? ports : const [],
    mounts: mounts,
    networks: {network ?? 'bridge': running ? '172.18.0.${2 + _hash(name).codeUnitAt(0) % 40}' : ''},
  );

  ImageCheck get check =>
      unasked ??
      (next == null
          ? ImageCheck(ImageState.current, digest: imageOf(version))
          : ImageCheck(ImageState.update, digest: imageOf(next!)));

  /// The same container with another version, as after an update.
  void become(String version, DateTime now) {
    this.version = version;
    startedAt = now;
    running = true;
  }
}

/// Docker of one simulated system.
final class DemoDocker {
  DemoDocker(this.containers, {this.version = '28.5.2', this.compose = '2.40.3', this.managedFiles = const {}});
  final List<DemoContainer> containers;
  final String version;
  final String? compose;

  /// Projects whose files are kept inside a management tool.
  final Set<String> managedFiles;

  /// Numbers of an earlier look.
  DockerSummary summary(String ident, DateTime at) => inventory(ident, at, updates: true).summary;

  DockerInventory inventory(String ident, DateTime now, {required bool updates}) {
    final views = [for (final c in containers) c.isKept || !updates ? c.view(now) : c.view(now).withCheck(c.check)]
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
    final images = <String, DockerImage>{};
    void image(DemoContainer c, String v, {required bool tagged}) {
      final id = c.imageOf(v);
      final own = c.service != null && !tagged ? '${DockerImage.keptPrefix}${c.project}.${c.service}' : null;
      images[id] = DockerImage(
        id: id,
        tags: {...?images[id]?.tags, if (tagged) c.image, ?own}.toList(),
        createdAt: now.subtract(c.age),
        size: c.size,
        platform: 'linux/amd64',
        version: v,
      );
    }

    for (final c in containers) {
      if (c.previous case final p?) image(c, p, tagged: false);
      image(c, c.version, tagged: !c.isKept);
    }
    final old = 'sha256:${_hash('unused')}';
    images[old] = DockerImage(
      id: old,
      tags: const ['postgres:15-alpine'],
      createdAt: now.subtract(const Duration(days: 212)),
      size: 243 * _mib,
      platform: 'linux/amd64',
      version: '15.8',
    );
    final volumes = {
      for (final c in containers)
        for (final m in c.mounts)
          if (m.isVolume) m.name!: c.project,
    };
    final networks = {for (final c in containers) ?c.network: c.project};
    return DockerInventory(
      seenAt: now,
      state: DockerState.ok,
      ident: ident,
      version: version,
      composeVersion: compose,
      rootDir: '/var/lib/docker',
      driver: 'overlay2',
      space: const FreeSpace('/var/lib/docker', 64 * _gib, 27 * _gib),
      containers: views,
      images: images.values.toList()..sort((a, b) => (a.tags.firstOrNull ?? '~').compareTo(b.tags.firstOrNull ?? '~')),
      volumes: [
        for (final e in volumes.entries)
          DockerVolume(
            name: e.key,
            path: '/var/lib/docker/volumes/${e.key}/_data',
            createdAt: now.subtract(const Duration(days: 180)),
            project: e.value,
          ),
      ],
      networks: [
        const DockerNetwork(name: 'bridge', driver: 'bridge', subnets: ['172.17.0.0/16']),
        for (final (i, e) in networks.entries.indexed)
          DockerNetwork(name: e.key, driver: 'bridge', subnets: ['172.${18 + i}.0.0/16'], project: e.value),
        const DockerNetwork(name: 'host', driver: 'host'),
      ],
      updatesAt: updates ? now : null,
    );
  }

  List<DemoContainer> of(DockerUnit unit) => [
    for (final c in containers)
      if (unit.kind == DockerUnitKind.project ? c.project == unit.id : c.id == unit.id) c,
  ];

  DemoContainer? kept(DemoContainer c) =>
      containers.where((k) => k.name == '${c.name}${DockerContainer.keptSuffix}').firstOrNull;

  DockerPlan plan(String ident, DockerUnit unit, DateTime now, {required bool restore}) {
    final all = of(unit);
    final project = unit.kind == DockerUnitKind.project;
    final items = [
      for (final c in all)
        if (c.running || (restore && c.previous != null))
          DockerPlanItem(
            name: c.service ?? c.name,
            containerId: c.id,
            image: c.image,
            imageId: c.imageOf(c.version),
            check: restore ? const ImageCheck(ImageState.current) : c.check,
            restoreTo: !restore
                ? null
                : project
                ? (c.previous == null ? null : c.imageOf(c.previous!))
                : kept(c)?.imageOf(kept(c)!.version),
          ),
    ];
    final blocks = [
      if (all.isEmpty)
        DockerBlock.gone
      else if (!project && all.single.project != null)
        DockerBlock.compose
      else if (!project && all.single.manager != null)
        DockerBlock.managed
      else if (managedFiles.contains(unit.id))
        DockerBlock.filesMissing
      else if (!project && !restore && kept(all.single) != null)
        DockerBlock.kept
      else if (items.isEmpty)
        DockerBlock.stopped
      else if (!items.any((i) => i.changes))
        DockerBlock.nothing,
    ];
    return DockerPlan(
      ident: ident,
      at: now,
      digest: _hash([restore, for (final i in items) '${i.containerId}${i.check.digest}${i.restoreTo}'].join('|')),
      items: items,
      blocks: blocks,
      files: project && !managedFiles.contains(unit.id) ? ['/opt/${unit.id}/compose.yaml'] : const [],
      space: const FreeSpace('/var/lib/docker', 64 * _gib, 27 * _gib),
    );
  }

  /// What a job on [unit] leaves behind.
  DemoDockerJob job(DockerUnit unit, {required bool restore}) {
    final affected = [
      for (final c in of(unit))
        if (restore ? c.previous != null || kept(c) != null : c.next != null && c.running) c,
    ];
    final failure = restore ? null : affected.map((c) => c.fails).nonNulls.firstOrNull;
    return DemoDockerJob(
      restore: restore,
      names: [for (final c in affected) c.service ?? c.name],
      images: [for (final c in affected) c.image],
      failure: failure,
      apply: (now) {
        if (failure == JobFailure.undone || failure == JobFailure.imagePull) {
          for (final c in affected) {
            c.fails = null;
          }
          return;
        }
        for (final c in affected) {
          final before = c.version;
          if (c.project != null) {
            if (restore) {
              c
                ..next = before
                ..unhealthy = false
                ..become(c.previous!, now);
            } else {
              c
                ..unhealthy = c.fails == JobFailure.unhealthy
                ..become(c.next!, now)
                ..next = null;
            }
            c.previous = before;
          } else if (restore) {
            final k = kept(c)!;
            c
              ..next = before
              ..become(k.version, now);
            k.version = before;
          } else {
            containers.add(
              DemoContainer(
                '${c.name}${DockerContainer.keptSuffix}',
                c.image,
                before,
                running: false,
                mounts: c.mounts,
                size: c.size,
                age: c.age,
              ),
            );
            c
              ..become(c.next!, now)
              ..next = null;
          }
          c.fails = null;
        }
      },
    );
  }
}

/// A simulated Docker job; see [DemoJob.docker].
final class DemoDockerJob {
  const DemoDockerJob({
    required this.restore,
    required this.names,
    required this.images,
    required this.failure,
    required this.apply,
  });
  final bool restore;
  final List<String> names;
  final List<String> images;
  final JobFailure? failure;
  final void Function(DateTime now) apply;

  JobStatus status(DemoJob job, double progress) {
    final log = [
      for (final i in images) ...[
        if (!restore) 'latest: Pulling from $i',
        if (!restore) 'Status: Downloaded newer image for $i',
      ],
      for (final n in names) ' Container $n  Recreate',
      if (failure == JobFailure.undone) ...[
        'Error response from daemon: failed to create task for container: exec: "/init": no such file or directory',
        'Going back to the previous container',
      ] else
        for (final n in names) ' Container $n  Started',
    ];
    final shown = log.sublist(0, (log.length * progress).ceil().clamp(1, log.length));
    if (job.finishedAt case final end?) {
      return JobStatus(
        result: failure == null ? JobResult.succeeded : JobResult.failed,
        phase: JobPhase.checking,
        startedAt: job.startedAt,
        endedAt: end,
        log: log,
        failure: failure,
        docker: true,
        units: [for (final n in names) '$n|running|${failure == JobFailure.unhealthy ? 'unhealthy' : 'healthy'}|0'],
      );
    }
    final phase = switch (progress) {
      < 0.08 => JobPhase.verifying,
      < 0.55 when !restore => JobPhase.downloading,
      < 0.8 => JobPhase.installing,
      _ => JobPhase.checking,
    };
    final i = ((progress - 0.08) / 0.47 * names.length).floor().clamp(0, names.length - 1);
    return JobStatus(
      result: JobResult.running,
      phase: phase,
      currentPackage: phase == JobPhase.downloading ? '${names[i]} (${i + 1}/${names.length})' : null,
      startedAt: job.startedAt,
      log: shown,
      docker: true,
    );
  }
}

/// Simulated Docker. Uses the systems and job states of the simulated
/// maintenance; never connects to anything.
final class DemoDockerBackend implements DockerBackend {
  DemoDockerBackend(this._repository, MaintenanceBackend maintenance)
    : _maintenance = maintenance is DemoMaintenanceBackend ? maintenance : DemoMaintenanceBackend(_repository);

  final DemoProxmoxRepository _repository;
  final DemoMaintenanceBackend _maintenance;

  Future<(DemoSystem, DemoDocker)> _docker(MaintenanceTarget target, {double delay = 1}) async {
    final system = await _maintenance.system(target, delay: delay);
    final docker = system.docker;
    if (docker == null) throw const FormatException('docker does not answer');
    return (system, docker);
  }

  @override
  Future<DockerInventory> inventory(MaintenanceTarget target, {bool updates = false, SshPrompter? prompter}) async {
    final system = await _maintenance.system(target, delay: updates ? 4 : 1.5);
    return system.docker?.inventory(system.ident, _repository.now, updates: updates) ??
        DockerInventory(seenAt: _repository.now, state: DockerState.none, ident: system.ident);
  }

  @override
  Future<Map<String, DockerStats>> stats(MaintenanceTarget target) async {
    final (_, docker) = await _docker(target, delay: 2);
    final beat = _repository.now.second % 10 / 10;
    return {
      for (final c in docker.containers)
        if (c.running)
          c.id: DockerStats(
            cpu: c.cpu * (0.8 + beat * 0.5),
            memory: (c.memory * (0.97 + beat * 0.05)).round(),
            memoryLimit: 8 * _gib,
            netIn: c.memory * 3,
            netOut: c.memory * 2,
            read: c.size,
            written: c.size ~/ 3,
            processes: 4 + c.memory ~/ (60 * _mib),
          ),
    };
  }

  @override
  Future<List<String>> logs(MaintenanceTarget target, String containerId, {int lines = 300}) async {
    final (_, docker) = await _docker(target, delay: 2);
    final c = docker.containers.where((c) => c.id == containerId).firstOrNull;
    if (c == null) return const [];
    final start = c.startedAt ?? _repository.now.subtract(const Duration(hours: 3));
    final text = [
      '${c.name} ${c.version} starting',
      'configuration loaded',
      'listening on ${c.ports.firstOrNull?.container ?? 'unix socket'}',
      ...c.log,
      for (var i = 0; i < 20; i++) 'level=info msg="request finished" status=200 duration=${7 + i * 3 % 17}ms',
      if (c.unhealthy) 'level=error msg="health check failed: database schema is newer than this version"',
    ];
    return [for (final (i, t) in text.indexed) '${start.add(Duration(minutes: i * 4)).toUtc().toIso8601String()} $t'];
  }

  @override
  Future<DockerActionResult> act(
    MaintenanceTarget target,
    DockerUnit unit,
    DockerAction action, {
    required String ident,
    SshPrompter? prompter,
  }) async {
    final (system, docker) = await _docker(target, delay: 4);
    if (ident != system.ident) return const DockerActionResult(DockerActionOutcome.wrongSystem);
    if (system.jobs.values.any((j) => j.finishedAt == null)) return const DockerActionResult(DockerActionOutcome.busy);
    final all = docker.of(unit);
    if (all.isEmpty) return const DockerActionResult(DockerActionOutcome.failed, output: ['no such container']);
    if (action == DockerAction.removeKept) {
      if (!all.single.isKept) return const DockerActionResult(DockerActionOutcome.failed);
      docker.containers.remove(all.single);
    } else {
      for (final c in all) {
        c
          ..running = action != DockerAction.stop
          ..exitCode = 0
          ..startedAt = action == DockerAction.stop ? c.startedAt : _repository.now;
      }
    }
    return DockerActionResult(DockerActionOutcome.ok, output: [for (final c in all) c.name]);
  }

  @override
  Future<DockerPlan> plan(
    MaintenanceTarget target,
    DockerUnit unit, {
    bool restore = false,
    SshPrompter? prompter,
  }) async {
    final (system, docker) = await _docker(target, delay: 3);
    return docker.plan(system.ident, unit, _repository.now, restore: restore);
  }

  @override
  Future<StartResult> start(
    MaintenanceTarget target,
    DockerUnit unit, {
    required String jobId,
    required DockerPlan plan,
    bool restore = false,
    SshPrompter? prompter,
  }) async {
    final (system, docker) = await _docker(target);
    if (plan.ident != system.ident) return const StartResult(StartOutcome.wrongSystem);
    if (system.jobs.containsKey(jobId)) return const StartResult(StartOutcome.duplicate);
    final active = system.jobs.values.where((j) => j.finishedAt == null).firstOrNull;
    if (active != null) return StartResult(StartOutcome.active, activeJobId: active.id);
    final current = docker.plan(system.ident, unit, _repository.now, restore: restore);
    system.jobs[jobId] = DemoJob(
      id: jobId,
      startedAt: _repository.now,
      packages: const [],
      fails: false,
      planChanged: current.digest != plan.digest || current.blocks.isNotEmpty,
      docker: docker.job(unit, restore: restore),
    );
    return const StartResult(StartOutcome.started);
  }
}

DockerMount _volume(String name, String target) =>
    DockerMount(type: 'volume', name: name, source: '/var/lib/docker/volumes/$name/_data', target: target);
DockerMount _bind(String source, String target, {bool writable = true}) =>
    DockerMount(type: 'bind', source: source, target: target, writable: writable);
List<DockerPort> _port(int host, int container, {String ip = '0.0.0.0'}) => [
  DockerPort(container: '$container/tcp', ip: ip, host: '$host'),
];

/// Docker systems of the demo homelab, one scenario per unit.
Map<String, DemoDocker> demoDocker() => {
  // File server: two Compose projects and containers of their own.
  'guest/100': DemoDocker([
    DemoContainer(
      'immich-server-1',
      'ghcr.io/example/immich-server:release',
      '2.3.1',
      next: '2.4.0',
      project: 'immich',
      service: 'server',
      hasHealth: true,
      ports: _port(2283, 2283),
      mounts: [_bind('/srv/photos', '/data')],
      network: 'immich_default',
      memory: 610 * _mib,
      cpu: 0.06,
      size: 1720 * _mib,
    ),
    DemoContainer(
      'immich-machine-learning-1',
      'ghcr.io/example/immich-machine-learning:release',
      '2.3.1',
      next: '2.4.0',
      project: 'immich',
      service: 'machine-learning',
      hasHealth: true,
      mounts: [_volume('immich_model-cache', '/cache')],
      network: 'immich_default',
      memory: 480 * _mib,
      cpu: 0.01,
      size: 1130 * _mib,
    ),
    DemoContainer(
      'immich-database-1',
      'ghcr.io/example/postgres:14-vector',
      '14.19',
      project: 'immich',
      service: 'database',
      hasHealth: true,
      mounts: [_bind('/srv/immich/postgres', '/var/lib/postgresql/data')],
      network: 'immich_default',
      memory: 220 * _mib,
      size: 640 * _mib,
      unasked: const ImageCheck(ImageState.pinned),
    ),
    DemoContainer(
      'immich-redis-1',
      'valkey/valkey:8-alpine',
      '8.1.4',
      project: 'immich',
      service: 'redis',
      hasHealth: true,
      network: 'immich_default',
      memory: 14 * _mib,
      size: 42 * _mib,
    ),
    // The new version does not get healthy: the way back is offered.
    DemoContainer(
      'paperless-webserver-1',
      'ghcr.io/example/paperless-ngx:latest',
      '2.19.5',
      next: '2.20.0',
      fails: JobFailure.unhealthy,
      project: 'paperless',
      service: 'webserver',
      hasHealth: true,
      ports: _port(8010, 8000),
      mounts: [
        _volume('paperless_data', '/usr/src/paperless/data'),
        _bind('/srv/documents', '/usr/src/paperless/media'),
      ],
      network: 'paperless_default',
      memory: 540 * _mib,
      cpu: 0.02,
      size: 1410 * _mib,
    ),
    DemoContainer(
      'paperless-broker-1',
      'redis:8',
      '8.4.0',
      project: 'paperless',
      service: 'broker',
      mounts: [_volume('paperless_redisdata', '/data')],
      network: 'paperless_default',
      memory: 12 * _mib,
      size: 137 * _mib,
    ),
    // Updates without a hitch.
    DemoContainer(
      'uptime-kuma',
      'louislam/uptime-kuma:2',
      '2.0.1',
      next: '2.0.2',
      hasHealth: true,
      ports: _port(3001, 3001),
      mounts: [_volume('uptime-kuma', '/app/data')],
      memory: 130 * _mib,
      cpu: 0.012,
      size: 460 * _mib,
    ),
    DemoContainer(
      'syncthing',
      'syncthing/syncthing:latest',
      '2.0.12',
      hasHealth: true,
      ports: [
        ..._port(8384, 8384, ip: '127.0.0.1'),
        ..._port(22000, 22000),
      ],
      mounts: [_bind('/srv/sync', '/var/syncthing')],
      memory: 88 * _mib,
      size: 58 * _mib,
    ),
    DemoContainer(
      'backup-check',
      'backup-check:local',
      '1',
      running: false,
      exitCode: 1,
      policy: 'no',
      unasked: const ImageCheck(ImageState.local),
      mounts: [_bind('/srv', '/srv', writable: false)],
      size: 24 * _mib,
      age: const Duration(days: 1),
      log: const ['ERROR archive photos is older than 7 days'],
    ),
  ]),
  // Media server: a tool keeps the files, and an update that is undone.
  'guest/103': DemoDocker(
    [
      DemoContainer(
        'homepage',
        'ghcr.io/example/homepage:latest',
        '1.7.0',
        next: '1.8.0',
        fails: JobFailure.undone,
        ports: _port(3000, 3000),
        mounts: [
          _bind('/opt/homepage', '/app/config'),
          _bind('/var/run/docker.sock', '/var/run/docker.sock', writable: false),
        ],
        memory: 120 * _mib,
        size: 210 * _mib,
      ),
      DemoContainer(
        'portainer',
        'portainer/portainer-ce:lts',
        '2.33.5',
        ports: _port(9443, 9443),
        mounts: [_volume('portainer_data', '/data'), _bind('/var/run/docker.sock', '/var/run/docker.sock')],
        memory: 44 * _mib,
        size: 186 * _mib,
        unasked: const ImageCheck(ImageState.unknown, problem: ImageProblem.limit),
      ),
      DemoContainer(
        'monitoring-grafana-1',
        'grafana/grafana:latest',
        '12.3.0',
        next: '12.3.1',
        project: 'monitoring',
        service: 'grafana',
        ports: _port(3100, 3000),
        mounts: [_volume('monitoring_grafana', '/var/lib/grafana')],
        network: 'monitoring_default',
        memory: 160 * _mib,
        size: 720 * _mib,
      ),
      DemoContainer(
        'monitoring-prometheus-1',
        'prom/prometheus:latest',
        '3.8.0',
        project: 'monitoring',
        service: 'prometheus',
        mounts: [_volume('monitoring_prometheus', '/prometheus')],
        network: 'monitoring_default',
        memory: 230 * _mib,
        cpu: 0.015,
        size: 370 * _mib,
      ),
    ],
    version: '27.5.1',
    compose: '2.32.4',
    managedFiles: const {'monitoring'},
  ),
  // Home Assistant looks after its containers itself.
  'guest/200': DemoDocker([
    DemoContainer(
      'homeassistant',
      'ghcr.io/home-assistant/qemux86-64-homeassistant:2025.12.3',
      '2025.12.3',
      manager: 'Home Assistant',
      privileged: true,
      network: 'host',
      mounts: [_bind('/mnt/data/supervisor/homeassistant', '/config')],
      memory: 640 * _mib,
      cpu: 0.05,
      size: 2100 * _mib,
      policy: 'no',
    ),
    DemoContainer(
      'hassio_supervisor',
      'ghcr.io/home-assistant/amd64-hassio-supervisor:latest',
      '2025.12.0',
      manager: 'Home Assistant',
      privileged: true,
      mounts: [_bind('/run/docker.sock', '/run/docker.sock')],
      memory: 120 * _mib,
      size: 350 * _mib,
      policy: 'no',
    ),
  ], compose: null),
};
