import 'dart:convert';

import '../maintenance/maintenance.dart';

final _containerId = RegExp(r'^[0-9a-f]{64}$');
final _projectName = RegExp(r'^[a-z0-9][a-z0-9_-]{0,127}$');

bool isContainerId(String v) => _containerId.hasMatch(v);

/// The names Compose itself allows.
bool isProjectName(String v) => _projectName.hasMatch(v);

enum DockerUnitKind { container, project }

/// What is started, stopped and updated as one: a container of its own, or
/// a Compose project.
final class DockerUnit {
  const DockerUnit._(this.kind, this.id);
  const DockerUnit.container(String id) : this._(DockerUnitKind.container, id);
  const DockerUnit.project(String name) : this._(DockerUnitKind.project, name);

  final DockerUnitKind kind;

  /// Full container id, or project name.
  final String id;

  @override
  bool operator ==(Object other) => other is DockerUnit && other.kind == kind && other.id == id;

  @override
  int get hashCode => Object.hash(kind, id);
}

enum DockerAction {
  start('start'),
  stop('stop'),
  restart('restart'),

  /// Deletes the stopped container an update kept, on explicit request.
  removeKept('remove-kept');

  const DockerAction(this.token);
  final String token;
}

/// Whether the app can work with Docker on a system.
enum DockerState {
  ok,

  /// No Docker here.
  none,

  /// The service runs, but there is no `docker` command.
  noCli,

  /// Installed, but the service does not answer.
  down,

  /// The user may not talk to the service.
  denied,

  /// Docker of an ordinary user, without root: recognised, not managed.
  rootless,

  /// Podman, also behind the `docker` command or the socket of Docker:
  /// recognised, not managed.
  podman;

  static DockerState parse(String? v) => switch (v) {
    'ok' => ok,
    'none' => none,
    'no-cli' => noCli,
    'denied' => denied,
    'rootless' => rootless,
    'podman' => podman,
    _ => down,
  };
}

/// Whether there is a newer image for the name a container uses.
enum ImageState {
  current,

  /// The registry has another image under this name.
  update,

  /// The newer image is on the system already; the container runs the old.
  pulled,

  /// Fixed to one exact image by its digest: never changes on its own.
  pinned,

  /// Built or loaded on the system; no registry to ask.
  local,

  /// The registry gave no answer; see [ImageCheck.problem].
  unknown;

  bool get isUpdate => this == update || this == pulled;

  static ImageState parse(String v) => values.where((s) => s.name == v).firstOrNull ?? unknown;
}

enum ImageProblem {
  /// Private, or it does not exist (registries do not tell which).
  auth,
  limit,
  missing,
  network,

  /// Neither `curl` nor `docker buildx` to ask with.
  tool,

  /// The check took too long.
  skipped;

  static ImageProblem? parse(String v) => v.startsWith('!') ? values.asNameMap()[v.substring(1)] ?? network : null;
}

final class ImageCheck {
  const ImageCheck(this.state, {this.problem, this.digest});
  final ImageState state;
  final ImageProblem? problem;

  /// What the registry offers now.
  final String? digest;
}

enum ContainerState {
  running,
  paused,
  restarting,
  created,
  exited,
  dead,
  removing,
  unknown;

  static ContainerState parse(Object? v) => values.where((s) => s.name == v).firstOrNull ?? unknown;
  bool get isActive => this == running || this == restarting || this == paused;
}

enum ContainerHealth {
  healthy,
  unhealthy,
  starting;

  static ContainerHealth? parse(Object? v) => values.where((s) => s.name == v).firstOrNull;
}

final class DockerPort {
  const DockerPort({required this.container, this.ip, this.host});

  /// E.g. `80/tcp`.
  final String container;
  final String? ip;

  /// Port of the system, if it is published.
  final String? host;

  /// Reachable from other machines, as far as Docker decides it.
  bool get isPublic => host != null && ip != null && !ip!.startsWith('127.') && ip != '::1';
}

final class DockerMount {
  const DockerMount({required this.type, required this.target, this.name, this.source, this.writable = true});
  final String type;
  final String? name;
  final String? source;
  final String target;
  final bool writable;

  bool get isVolume => type == 'volume';

  /// Whoever controls this container controls the system.
  bool get isDockerSocket => (source ?? '').endsWith('/docker.sock');
}

final class DockerContainer {
  const DockerContainer({
    required this.id,
    required this.name,
    required this.image,
    this.imageId = '',
    this.state = ContainerState.unknown,
    this.health,
    this.exitCode = 0,
    this.outOfMemory = false,
    this.error,
    this.createdAt,
    this.startedAt,
    this.finishedAt,
    this.restarts = 0,
    this.restartPolicy = 'no',
    this.networkMode = '',
    this.privileged = false,
    this.memoryLimit = 0,
    this.cpuLimit = 0,
    this.project,
    this.service,
    this.oneOff = false,
    this.composeFiles = const [],
    this.manager,
    this.ports = const [],
    this.mounts = const [],
    this.networks = const {},
    this.check,
  });

  final String id;
  final String name;

  /// Name the container was made with, e.g. `nginx:1.27`.
  final String image;
  final String imageId;
  final ContainerState state;
  final ContainerHealth? health;
  final int exitCode;
  final bool outOfMemory;
  final String? error;
  final DateTime? createdAt;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final int restarts;
  final String restartPolicy;
  final String networkMode;
  final bool privileged;

  /// 0 = no limit.
  final int memoryLimit;
  final double cpuLimit;

  /// Compose project and service.
  final String? project;
  final String? service;

  /// Made by `docker compose run` for a single command.
  final bool oneOff;
  final List<String> composeFiles;

  /// Another program that looks after this container (Swarm, Home Assistant).
  final String? manager;
  final List<DockerPort> ports;
  final List<DockerMount> mounts;

  /// Network name → address.
  final Map<String, String> networks;

  /// `null` until the registries were asked.
  final ImageCheck? check;

  static const keptSuffix = '.gatget-previous';

  /// The former version of a container that an update kept.
  bool get isKept => name.endsWith(keptSuffix);
  String get displayName => service ?? name;
  bool get isRunning => state == ContainerState.running;

  /// Something is wrong, as opposed to switched off.
  bool get hasProblem =>
      health == ContainerHealth.unhealthy ||
      state == ContainerState.restarting ||
      state == ContainerState.dead ||
      // Stopped by a signal is a normal stop.
      (state == ContainerState.exited && !isKept && !const {0, 130, 137, 143}.contains(exitCode)) ||
      (state == ContainerState.exited && !isKept && outOfMemory);
  bool get hasUpdate => !isKept && state.isActive && (check?.state.isUpdate ?? false);

  DockerContainer withCheck(ImageCheck? c) => DockerContainer(
    id: id,
    name: name,
    image: image,
    imageId: imageId,
    state: state,
    health: health,
    exitCode: exitCode,
    outOfMemory: outOfMemory,
    error: error,
    createdAt: createdAt,
    startedAt: startedAt,
    finishedAt: finishedAt,
    restarts: restarts,
    restartPolicy: restartPolicy,
    networkMode: networkMode,
    privileged: privileged,
    memoryLimit: memoryLimit,
    cpuLimit: cpuLimit,
    project: project,
    service: service,
    oneOff: oneOff,
    composeFiles: composeFiles,
    manager: manager,
    ports: ports,
    mounts: mounts,
    networks: networks,
    check: c,
  );
}

final class DockerImage {
  const DockerImage({
    required this.id,
    this.tags = const [],
    this.createdAt,
    this.size = 0,
    this.platform = '',
    this.version,
    this.source,
  });
  final String id;
  final List<String> tags;
  final DateTime? createdAt;
  final int size;
  final String platform;

  /// As stated by the publisher in the image's labels.
  final String? version;
  final String? source;

  /// Second names the app gives to images an update replaced.
  static const keptPrefix = 'gatget-node/previous-compose:';

  List<String> get ownTags => [
    for (final t in tags)
      if (!t.startsWith(keptPrefix)) t,
  ];
  bool get isKept => tags.any((t) => t.startsWith(keptPrefix));
  String get shortId => shortDigest(id);
}

final class DockerVolume {
  const DockerVolume({required this.name, this.driver = 'local', this.path, this.createdAt, this.project});
  final String name;
  final String driver;
  final String? path;
  final DateTime? createdAt;
  final String? project;

  /// Docker made up the name.
  bool get isAnonymous => _containerId.hasMatch(name);
}

final class DockerNetwork {
  const DockerNetwork({
    required this.name,
    this.driver = '',
    this.internal = false,
    this.subnets = const [],
    this.project,
  });
  final String name;
  final String driver;
  final bool internal;
  final List<String> subnets;
  final String? project;

  bool get isBuiltIn => const {'bridge', 'host', 'none'}.contains(name);
}

/// Containers that Compose started together.
final class DockerProject {
  const DockerProject(this.name, this.containers);
  final String name;
  final List<DockerContainer> containers;

  DockerUnit get unit => DockerUnit.project(name);
  int get running => containers.where((c) => c.isRunning).length;
  int get updates => containers.where((c) => c.hasUpdate).length;
  bool get hasProblem => containers.any((c) => c.hasProblem);
  List<String> get files => {for (final c in containers) ...c.composeFiles}.toList();
}

String shortDigest(String digest) {
  final hex = digest.startsWith('sha256:') ? digest.substring(7) : digest;
  return hex.length <= 12 ? hex : hex.substring(0, 12);
}

/// Docker on one system, as last seen.
final class DockerInventory {
  DockerInventory({
    required this.seenAt,
    required this.state,
    this.ident = '',
    this.isRoot = true,
    this.version,
    this.composeVersion,
    this.rootDir,
    this.driver,
    this.space,
    this.containers = const [],
    this.images = const [],
    this.volumes = const [],
    this.networks = const [],
    this.updatesAt,
  });

  factory DockerInventory.fromOutput(ScriptOutput o) {
    if (!o.complete || !isSha256(o['ident'] ?? '')) throw const FormatException('incomplete docker output');
    final now = DateTime.now();
    final state = DockerState.parse(o['docker']);
    if (state != DockerState.ok) {
      return DockerInventory(seenAt: now, state: state, ident: o['ident']!, isRoot: o['uid'] == '0');
    }
    Iterable<Map<String, dynamic>> rows(String section) => [for (final l in o.section(section)) ?_object(l)];
    final checks = {
      for (final l in o.section('remote'))
        if (l.split('|') case [final ref, final image, final s, final r]) '$ref|$image': parseCheck(s, r),
    };
    final ports = <String, List<DockerPort>>{};
    for (final j in rows('ports')) {
      (ports[_text(j['c'])] ??= []).add(
        DockerPort(container: _text(j['port']), ip: _some(j['ip']), host: _some(j['host'])),
      );
    }
    final mounts = <String, List<DockerMount>>{};
    for (final j in rows('mounts')) {
      (mounts[_text(j['c'])] ??= []).add(
        DockerMount(
          type: _text(j['type']),
          name: _some(j['name']),
          source: _some(j['src']),
          target: _text(j['dst']),
          writable: j['rw'] != false,
        ),
      );
    }
    final nets = <String, Map<String, String>>{};
    for (final j in rows('nets')) {
      (nets[_text(j['c'])] ??= {})[_text(j['net'])] = _text(j['ip']);
    }
    return DockerInventory(
      seenAt: now,
      state: state,
      ident: o['ident']!,
      isRoot: o['uid'] == '0',
      version: o['version'],
      composeVersion: o['compose'],
      rootDir: o['root'],
      driver: o['driver'],
      space: parseFreeSpace(o.section('space')).firstOrNull,
      containers: [
        for (final j in rows('containers'))
          if (isContainerId(_text(j['id'])))
            _container(
              j,
              ports: ports[j['id']] ?? const [],
              mounts: mounts[j['id']] ?? const [],
              networks: nets[j['id']] ?? const {},
              check: checks['${j['ref']}|${j['image']}'],
            ),
      ]..sort((a, b) => a.displayName.compareTo(b.displayName)),
      images: [
        for (final j in rows('images'))
          DockerImage(
            id: _text(j['id']),
            tags: [for (final t in j['tags'] as List? ?? const []) '$t'],
            createdAt: _time(j['created']),
            size: _int(j['size']),
            platform: [_text(j['os']), _text(j['arch'])].where((s) => s.isNotEmpty).join('/'),
            version: _label(j['version']),
            source: _label(j['source']),
          ),
      ]..sort((a, b) => (a.tags.firstOrNull ?? '~').compareTo(b.tags.firstOrNull ?? '~')),
      volumes: [
        for (final j in rows('volumes'))
          DockerVolume(
            name: _text(j['name']),
            driver: _text(j['driver']),
            path: _some(j['path']),
            createdAt: _time(j['created']),
            project: _some(j['project']),
          ),
      ],
      networks: [
        for (final j in rows('networks'))
          DockerNetwork(
            name: _text(j['name']),
            driver: _text(j['driver']),
            internal: j['internal'] == true,
            subnets: _text(j['subnets']).split(' ').where((s) => s.isNotEmpty).toList(),
            project: _some(j['project']),
          ),
      ]..sort((a, b) => a.name.compareTo(b.name)),
      updatesAt: o['updates'] == '1' ? now : null,
    );
  }

  static ImageCheck parseCheck(String state, String remote) => ImageCheck(
    ImageState.parse(state),
    problem: ImageProblem.parse(remote),
    digest: remote.startsWith('sha256:') ? remote : null,
  );

  static DockerContainer _container(
    Map<String, dynamic> j, {
    required List<DockerPort> ports,
    required List<DockerMount> mounts,
    required Map<String, String> networks,
    required ImageCheck? check,
  }) {
    final hass = _label(j['hass']);
    final swarm = _label(j['swarm']);
    final name = _text(j['name']);
    return DockerContainer(
      id: _text(j['id']),
      name: name.startsWith('/') ? name.substring(1) : name,
      image: _text(j['ref']),
      imageId: _text(j['image']),
      state: ContainerState.parse(j['state']),
      health: ContainerHealth.parse(j['health']),
      exitCode: _int(j['exit']),
      outOfMemory: j['oom'] == true,
      error: _some(j['error']),
      createdAt: _time(j['created']),
      startedAt: _time(j['started']),
      finishedAt: _time(j['finished']),
      restarts: _int(j['restarts']),
      restartPolicy: _some(j['policy']) ?? 'no',
      networkMode: _text(j['net']),
      privileged: j['privileged'] == true,
      memoryLimit: _int(j['mem']),
      cpuLimit: _int(j['cpus']) / 1e9,
      project: _label(j['project']),
      service: _label(j['service']),
      oneOff: '${j['oneoff']}'.toLowerCase() == 'true',
      composeFiles: _text(j['files']).split(',').where((f) => f.isNotEmpty).toList(),
      manager: hass != null
          ? 'Home Assistant'
          : swarm != null
          ? 'Docker Swarm'
          : null,
      ports: ports,
      mounts: mounts,
      networks: networks,
      check: check,
    );
  }

  final DateTime seenAt;
  final DockerState state;

  /// Digest of the system; every change is refused on another one.
  final String ident;
  final bool isRoot;
  final String? version;
  final String? composeVersion;
  final String? rootDir;
  final String? driver;

  /// Where Docker keeps its data.
  final FreeSpace? space;
  final List<DockerContainer> containers;
  final List<DockerImage> images;
  final List<DockerVolume> volumes;
  final List<DockerNetwork> networks;

  /// When the registries were last asked; `null` = never.
  final DateTime? updatesAt;

  late final List<DockerProject> projects = () {
    final byName = <String, List<DockerContainer>>{};
    for (final c in containers) {
      if (c.project case final p? when isProjectName(p)) (byName[p] ??= []).add(c);
    }
    return [for (final e in byName.entries) DockerProject(e.key, e.value)]..sort((a, b) => a.name.compareTo(b.name));
  }();

  /// Containers that belong to no project.
  late final List<DockerContainer> single = [
    for (final c in containers)
      if (c.project == null || !isProjectName(c.project!)) c,
  ];

  DockerContainer? container(String id) => containers.where((c) => c.id == id).firstOrNull;
  DockerProject? project(String name) => projects.where((p) => p.name == name).firstOrNull;
  DockerImage? image(String id) => images.where((i) => i.id == id).firstOrNull;

  /// The former version of [c] that can be brought back.
  DockerContainer? keptOf(DockerContainer c) => c.isKept || c.project != null
      ? null
      : containers.where((k) => k.name == '${c.name}${DockerContainer.keptSuffix}').firstOrNull;

  /// Services of [p] whose former image is still there and not in use.
  List<String> restorable(DockerProject p) => [
    for (final s in {for (final c in p.containers) ?c.service})
      if (images.where((i) => i.tags.contains('${DockerImage.keptPrefix}${p.name}.$s')).firstOrNull case final kept?
          when p.containers.any((c) => c.service == s && !c.oneOff && c.imageId != kept.id))
        s,
  ];

  /// Containers that use a volume or image or network, by display name.
  List<DockerContainer> usersOfVolume(String name) => [
    for (final c in containers)
      if (c.mounts.any((m) => m.isVolume && m.name == name)) c,
  ];
  List<DockerContainer> usersOfImage(String id) => [
    for (final c in containers)
      if (c.imageId == id) c,
  ];
  List<DockerContainer> usersOfNetwork(String name) => [
    for (final c in containers)
      if (c.networks.containsKey(name)) c,
  ];

  /// This inventory with what an earlier one learned from the registries,
  /// for images that did not change since.
  DockerInventory withChecksOf(DockerInventory? earlier) {
    if (updatesAt != null || earlier?.updatesAt == null || earlier!.ident != ident) return this;
    final known = {for (final c in earlier.containers) '${c.image}|${c.imageId}': c.check};
    return DockerInventory(
      seenAt: seenAt,
      state: state,
      ident: ident,
      isRoot: isRoot,
      version: version,
      composeVersion: composeVersion,
      rootDir: rootDir,
      driver: driver,
      space: space,
      containers: [for (final c in containers) c.withCheck(known['${c.image}|${c.imageId}'])],
      images: images,
      volumes: volumes,
      networks: networks,
      updatesAt: earlier.updatesAt,
    );
  }

  DockerSummary get summary {
    final own = containers.where((c) => !c.isKept);
    return DockerSummary(
      at: seenAt,
      state: state,
      containers: own.length,
      running: own.where((c) => c.isRunning).length,
      projects: projects.length,
      problems: own.where((c) => c.hasProblem).length,
      updates: updatesAt == null ? null : own.where((c) => c.hasUpdate).length,
      unchecked: own.where((c) => c.check?.state == ImageState.unknown).length,
    );
  }
}

/// What the app remembers about Docker on a system: numbers only.
final class DockerSummary {
  const DockerSummary({
    required this.at,
    this.state = DockerState.ok,
    this.containers = 0,
    this.running = 0,
    this.projects = 0,
    this.problems = 0,
    this.updates,
    this.unchecked = 0,
  });

  static DockerSummary? tryParse(Object? raw) {
    if (raw is! Map || raw['at'] is! int) return null;
    int number(String k) => raw[k] is int ? raw[k] as int : 0;
    return DockerSummary(
      at: DateTime.fromMillisecondsSinceEpoch(raw['at'] as int),
      state: DockerState.values.asNameMap()[raw['st']] ?? DockerState.ok,
      containers: number('n'),
      running: number('r'),
      projects: number('p'),
      problems: number('bad'),
      updates: raw['u'] is int ? raw['u'] as int : null,
      unchecked: number('uk'),
    );
  }

  final DateTime at;
  final DockerState state;
  final int containers;
  final int running;
  final int projects;
  final int problems;

  /// Containers with a newer image; `null` when nobody asked yet.
  final int? updates;

  /// Containers whose registry gave no answer.
  final int unchecked;

  bool get isPresent => state != DockerState.none;

  /// Keeps what [earlier] learned from the registries, for a look that did
  /// not ask them.
  DockerSummary withUpdatesOf(DockerSummary earlier) => DockerSummary(
    at: at,
    state: state,
    containers: containers,
    running: running,
    projects: projects,
    problems: problems,
    updates: earlier.updates,
    unchecked: earlier.unchecked,
  );

  Map<String, dynamic> toJson() => {
    'at': at.millisecondsSinceEpoch,
    if (state != DockerState.ok) 'st': state.name,
    'n': containers,
    'r': running,
    'p': projects,
    if (problems > 0) 'bad': problems,
    'u': ?updates,
    if (unchecked > 0) 'uk': unchecked,
  };
}

/// Use of one running container.
final class DockerStats {
  const DockerStats({
    required this.cpu,
    required this.memory,
    this.memoryLimit = 0,
    this.netIn = 0,
    this.netOut = 0,
    this.read = 0,
    this.written = 0,
    this.processes = 0,
  });

  /// Fraction of one core; 2.0 = two cores busy.
  final double cpu;
  final int memory;
  final int memoryLimit;
  final int netIn;
  final int netOut;
  final int read;
  final int written;
  final int processes;

  static Map<String, DockerStats> fromOutput(ScriptOutput o) {
    if (!o.complete) throw const FormatException('incomplete docker stats');
    return {
      for (final l in o.section('stats'))
        if (l.split('|') case [final id, final cpu, final mem, _, final net, final block, final pids]
            when isContainerId(id))
          id: DockerStats(
            cpu: (double.tryParse(cpu.replaceAll('%', '').trim()) ?? 0) / 100,
            memory: _pair(mem).$1,
            memoryLimit: _pair(mem).$2,
            netIn: _pair(net).$1,
            netOut: _pair(net).$2,
            read: _pair(block).$1,
            written: _pair(block).$2,
            processes: int.tryParse(pids.trim()) ?? 0,
          ),
    };
  }

  static (int, int) _pair(String s) {
    final parts = s.split('/');
    return parts.length == 2 ? (parseSize(parts[0]), parseSize(parts[1])) : (0, 0);
  }

  /// `4.598MiB`, `84B`, `42.3MB` – the way Docker prints sizes.
  static int parseSize(String s) {
    final m = RegExp(r'^\s*([0-9.]+(?:e[+-]?\d+)?)\s*([kKMGTP]?)(i?)B\s*$').firstMatch(s);
    final value = double.tryParse(m?[1] ?? '');
    if (value == null) return 0;
    final power = m![2]!.isEmpty ? 0 : ' KMGTP'.indexOf(m[2]!.toUpperCase());
    final base = m[3]!.isEmpty ? 1000 : 1024;
    var factor = 1;
    for (var i = 0; i < power; i++) {
      factor *= base;
    }
    return (value * factor).round();
  }
}

/// Why an update cannot be done from here. Nothing is worked around.
enum DockerBlock {
  gone('gone'),
  stopped('stopped'),

  /// Everything is up to date.
  nothing('nothing'),
  noCompose('no-compose'),

  /// The Compose files are not where the project was started from, e.g.
  /// inside a management tool.
  filesMissing('files-missing'),

  /// Services were started with different files.
  filesDiffer('files-differ'),

  /// Something a container could change would decide what runs.
  untrusted('untrusted'),

  /// Compose cannot read the files.
  config('config'),

  /// A running service is no longer in the files.
  serviceGone('service-gone'),
  name('name'),

  /// The container belongs to a project.
  compose('compose'),

  /// Another program looks after the container.
  managed('managed'),

  /// A former version is still kept.
  kept('kept'),
  noCurl('no-curl'),
  autoRemove('autoremove'),
  links('links'),
  sharedNetwork('shared-network'),
  networks('networks'),
  volumes('volumes'),

  /// Compose would delete and recreate networks or volumes.
  resources('resources'),

  /// Compose would also touch containers that are not part of the plan.
  sideEffects('side-effects'),

  /// Compose cannot say beforehand what it would do.
  preview('preview'),

  /// Going back would give another service with the same image name an older
  /// version than it has.
  sameImage('same-image'),

  /// An interrupted change left a container behind.
  leftover('leftover');

  const DockerBlock(this.token);
  final String token;
  static DockerBlock? parse(String v) => values.where((b) => b.token == v).firstOrNull;
}

final class DockerPlanItem {
  const DockerPlanItem({
    required this.name,
    required this.containerId,
    required this.image,
    required this.imageId,
    required this.check,
    this.restoreTo,
  });

  /// Service, or container name.
  final String name;
  final String containerId;
  final String image;
  final String imageId;
  final ImageCheck check;

  /// Image that would come back; only when going back.
  final String? restoreTo;

  bool get changes => check.state.isUpdate || restoreTo != null;
}

/// What an update of one unit would do. What the user confirms.
final class DockerPlan {
  const DockerPlan({
    required this.ident,
    required this.at,
    required this.digest,
    this.isRoot = true,
    this.items = const [],
    this.blocks = const [],
    this.drift = const [],
    this.also = const [],
    this.files = const [],
    this.space,
  });

  factory DockerPlan.fromOutput(ScriptOutput o) {
    if (!o.complete || !isSha256(o['ident'] ?? '')) throw const FormatException('incomplete docker plan');
    if (DockerState.parse(o['docker']) != DockerState.ok || !isSha256(o['digest'] ?? '')) {
      throw const FormatException('docker does not answer');
    }
    final rows = o.section('items').where((l) => l.isNotEmpty).toList();
    final items = [
      for (final l in rows)
        if (l.split('|') case [final name, final id, _, final ref, final image, final s, final r])
          DockerPlanItem(
            name: name,
            containerId: id,
            image: ref,
            imageId: image,
            check: s == 'restore' ? const ImageCheck(ImageState.current) : DockerInventory.parseCheck(s, r),
            restoreTo: s == 'restore' ? r : null,
          ),
    ];
    final reasons = o.section('blocks').where((l) => l.isNotEmpty).toList();
    final blocks = [for (final b in reasons) ?DockerBlock.parse(b)];
    // What the app does not understand must not be confirmed.
    if (items.length != rows.length || blocks.length != reasons.length) {
      throw const FormatException('unknown docker plan');
    }
    return DockerPlan(
      ident: o['ident']!,
      at: DateTime.now(),
      digest: o['digest']!,
      isRoot: o['uid'] == '0',
      items: items,
      blocks: blocks,
      drift: [
        for (final d in o.section('drift'))
          if (d.isNotEmpty) d,
      ],
      also: [
        for (final d in o.section('also'))
          if (d.isNotEmpty) d,
      ],
      files: [
        for (final f in o.section('files'))
          if (f.isNotEmpty) f,
      ],
      space: parseFreeSpace(o.section('space')).firstOrNull,
    );
  }

  final String ident;
  final DateTime at;
  final String digest;

  /// Without root rights the job cannot keep its state.
  final bool isRoot;
  final List<DockerPlanItem> items;
  final List<DockerBlock> blocks;

  /// Services whose definition in the files changed since they started.
  final List<String> drift;

  /// Further running services Compose replaces or restarts.
  final List<String> also;
  final List<String> files;
  final FreeSpace? space;

  List<DockerPlanItem> get changes => items.where((i) => i.changes).toList();
  bool get possible => blocks.isEmpty && isRoot && changes.isNotEmpty;
}

enum DockerActionOutcome {
  ok,
  failed,

  /// An update of the app is running there.
  busy,
  wrongSystem,

  /// No (complete) answer: only a look at the state tells what happened.
  unknown,
}

final class DockerActionResult {
  const DockerActionResult(this.outcome, {this.output = const []});

  factory DockerActionResult.fromOutput(ScriptOutput o) => DockerActionResult(
    !o.complete
        ? DockerActionOutcome.unknown
        : switch (o['action']) {
            'ok' => DockerActionOutcome.ok,
            'failed' => DockerActionOutcome.failed,
            'busy' => DockerActionOutcome.busy,
            'wrong-system' => DockerActionOutcome.wrongSystem,
            _ => DockerActionOutcome.unknown,
          },
    output: [
      for (final l in o.section('output'))
        if (l.trim().isNotEmpty) l,
    ],
  );

  final DockerActionOutcome outcome;

  /// What Docker said.
  final List<String> output;
}

/// A container after an update, as the job saw it.
final class DockerUnitResult {
  const DockerUnitResult({required this.name, required this.state, this.health, this.exitCode = 0});

  static DockerUnitResult? tryParse(String line) => switch (line.split('|')) {
    [final name, final state, final health, final exit] => DockerUnitResult(
      name: name,
      state: ContainerState.parse(state),
      health: ContainerHealth.parse(health),
      exitCode: int.tryParse(exit) ?? 0,
    ),
    _ => null,
  };

  final String name;
  final ContainerState state;
  final ContainerHealth? health;
  final int exitCode;
}

Map<String, dynamic>? _object(String line) {
  try {
    return jsonDecode(line) as Map<String, dynamic>;
  } on Object {
    return null;
  }
}

/// Escapes in JSON turn into real characters only here. Names must neither
/// start a line nor turn the text around.
String _text(Object? v) => v == null ? '' : plainText('$v').replaceAll(RegExp(r'[\r\n\t\u2028\u2029]+'), ' ');
String? _some(Object? v) {
  final t = _text(v);
  return t.isEmpty ? null : t;
}

/// Go prints `%!s(<nil>)` for a label that is not there.
String? _label(Object? v) => '$v'.startsWith('%!') ? null : _some(v);
int _int(Object? v) => v is num ? v.toInt() : 0;

/// Docker's zero time means "never".
DateTime? _time(Object? v) {
  final t = v is String ? DateTime.tryParse(v) : null;
  return t == null || t.year < 1970 ? null : t.toLocal();
}
