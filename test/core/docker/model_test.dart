import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/docker/docker.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';

final _ident = 'd' * 64;
String _id(int n) => n.toRadixString(16).padLeft(64, '0');
String _sha(int n) => 'sha256:${_id(n)}';

String _row(Map<String, Object?> j) => '|${jsonEncode(j)}';

Map<String, Object?> _c(int n, String name, String ref, int image, [Map<String, Object?> more = const {}]) => {
  'id': _id(n),
  'name': '/$name',
  'ref': ref,
  'image': _sha(image),
  'state': 'running',
  'exit': 0,
  ...more,
};

Map<String, Object?> _service(int n, String service, int image, [Map<String, Object?> more = const {}]) => _c(
  n,
  'immich-$service-1',
  'ghcr.io/example/$service:release',
  image,
  {'project': 'immich', 'service': service, 'files': '/opt/immich/compose.yaml,/opt/immich/gpu.yaml', ...more},
);

String _output({bool updates = true, bool end = true, List<Map<String, Object?>>? containers}) => [
  'motd that must not matter',
  '@proto=1',
  '@uid=0',
  '@ident=$_ident',
  '@docker=ok',
  '@version=29.1.0',
  '@root=/var/lib/docker',
  '@driver=overlayfs',
  '@compose=5.0.1',
  '@@space',
  '|/dev/sda1 100 40 60 40% /',
  '@@containers',
  for (final c
      in containers ??
          [
            _service(1, 'server', 1, {'health': 'healthy', 'mem': 1073741824, 'cpus': 1500000000}),
            _service(2, 'ml', 2, {'health': 'unhealthy'}),
            _service(3, 'migrate', 1, {'state': 'exited', 'exit': 0, 'oneoff': 'False'}),
            _c(4, 'kuma', 'louislam/uptime-kuma:2', 4),
            _c(5, 'kuma.gatget-previous', 'louislam/uptime-kuma:2', 5, {'state': 'exited', 'exit': 137}),
            _c(6, 'hass', 'homeassistant:x', 6, {'hass': 'core'}),
            // The daemon's own words are no reason to trust an id.
            {..._c(7, 'evil', 'x', 7), 'id': r'$(reboot)'},
            _c(8, 'odd', 'x', 7, {'project': 'Not A Project'}),
          ])
    _row(c),
  '|not json',
  '@@ports',
  _row({'c': _id(4), 'port': '3001/tcp', 'ip': '0.0.0.0', 'host': '3001'}),
  _row({'c': _id(4), 'port': '3002/tcp', 'ip': '127.0.0.1', 'host': '3002'}),
  _row({'c': _id(4), 'port': '3003/tcp'}),
  '@@mounts',
  _row({'c': _id(4), 'type': 'volume', 'name': 'kuma', 'src': '/var/lib/docker/x', 'dst': '/app/data', 'rw': true}),
  _row({'c': _id(4), 'type': 'bind', 'src': '/run/docker.sock', 'dst': '/run/docker.sock', 'rw': false}),
  '@@nets',
  _row({'c': _id(4), 'net': 'bridge', 'ip': '172.17.0.2'}),
  '@@images',
  _row({
    'id': _sha(9),
    'tags': ['gatget-node/previous-compose:immich.server'],
    'size': 5,
  }),
  _row({
    'id': _sha(1),
    'tags': ['ghcr.io/example/server:release'],
    'size': 7,
    'version': 'v2.1.0',
  }),
  '@@volumes',
  _row({'name': 'kuma', 'driver': 'local'}),
  _row({'name': _id(77), 'driver': 'local'}),
  '@@networks',
  _row({'name': 'bridge', 'driver': 'bridge', 'internal': false, 'subnets': '172.17.0.0/16 '}),
  if (updates) ...[
    '@updates=1',
    '@@remote',
    '|ghcr.io/example/server:release|${_sha(1)}|update|${_sha(21)}',
    '|ghcr.io/example/ml:release|${_sha(2)}|current|${_sha(2)}',
    '|louislam/uptime-kuma:2|${_sha(4)}|unknown|!limit',
    '|louislam/uptime-kuma:2|${_sha(5)}|update|${_sha(4)}',
  ],
  if (end) '@@end',
].join('\n');

DockerInventory _parse(String s) => DockerInventory.fromOutput(ScriptOutput.parse(s, maxLine: 16384));

String _plan({List<String> items = const [], List<String> blocks = const [], String uid = '0', String? digest}) => [
  '@proto=1',
  '@uid=$uid',
  '@ident=$_ident',
  '@docker=ok',
  '@digest=${digest ?? 'e' * 64}',
  '@@items',
  for (final i in items) '|$i',
  '@@blocks',
  for (final b in blocks) '|$b',
  '@@drift',
  '|server',
  '@@files',
  '|/opt/immich/compose.yaml',
  '@@end',
].join('\n');

void main() {
  test('containers are sorted into projects and single ones', () {
    final i = _parse(_output());
    expect((i.version, i.composeVersion, i.isRoot), ('29.1.0', '5.0.1', true));
    expect(i.projects.single.name, 'immich');
    expect(i.projects.single.containers.map((c) => c.displayName), ['migrate', 'ml', 'server']);
    expect(i.projects.single.files, ['/opt/immich/compose.yaml', '/opt/immich/gpu.yaml']);
    expect(i.single.map((c) => c.name), ['hass', 'kuma', 'kuma.gatget-previous', 'odd']);
    expect(i.containers.any((c) => c.name == 'evil'), isFalse);

    final server = i.container(_id(1))!;
    expect((server.memoryLimit, server.cpuLimit, server.health), (1073741824, 1.5, ContainerHealth.healthy));
    expect(i.container(_id(6))!.manager, 'Home Assistant');
    expect(i.image(_sha(1))!.version, 'v2.1.0');
    expect(i.volumes.where((v) => v.isAnonymous), hasLength(1));
    expect(i.networks.single.subnets, ['172.17.0.0/16']);
    expect(i.usersOfVolume('kuma').single.name, 'kuma');
  });

  test('ports tell who can reach them, mounts what they give away', () {
    final kuma = _parse(_output()).container(_id(4))!;
    expect(kuma.ports.map((p) => (p.host, p.isPublic)), [('3001', true), ('3002', false), (null, false)]);
    expect(kuma.mounts.map((m) => (m.isVolume, m.isDockerSocket, m.writable)), [
      (true, false, true),
      (false, true, false),
    ]);
  });

  test('numbers: a finished helper is no problem, a kept former version does not count', () {
    final s = _parse(_output()).summary;
    expect((s.containers, s.running, s.projects, s.problems), (6, 5, 1, 1));
    // The kept one would be "outdated" as well.
    expect((s.updates, s.unchecked), (1, 1));
    expect(DockerSummary.tryParse(jsonDecode(jsonEncode(s.toJson())))!.toJson(), s.toJson());
    expect(DockerSummary.tryParse({'at': 'x'}), isNull);
    expect(DockerSummary.tryParse('x'), isNull);
  });

  test('what can be brought back', () {
    final i = _parse(_output());
    expect(i.keptOf(i.container(_id(4))!)!.id, _id(5));
    expect(i.keptOf(i.container(_id(5))!), isNull);
    expect(i.restorable(i.projects.single), ['server']);
  });

  test('a look without the registries keeps their answers for unchanged images', () {
    final asked = _parse(_output());
    final later = _parse(_output(updates: false, containers: [_service(1, 'server', 21), _service(2, 'ml', 2)]))
        .withChecksOf(asked);
    expect(later.updatesAt, asked.updatesAt);
    expect(later.container(_id(1))!.check, isNull, reason: 'replaced since');
    expect(later.container(_id(2))!.check!.state, ImageState.current);
    expect(_parse(_output(updates: false)).summary.updates, isNull);
  });

  test('cut off or foreign output is never read as "nothing there"', () {
    expect(() => _parse(_output(end: false)), throwsFormatException);
    expect(() => _parse('Password:'), throwsFormatException);
    for (final (word, state) in [
      ('none', DockerState.none),
      ('no-cli', DockerState.noCli),
      ('denied', DockerState.denied),
      ('rootless', DockerState.rootless),
      ('podman', DockerState.podman),
      ('down', DockerState.down),
    ]) {
      final i = _parse('@proto=1\n@ident=$_ident\n@docker=$word\n@@end');
      expect((i.state, i.summary.isPresent), (state, state != DockerState.none));
    }
  });

  test('a plan the app does not fully understand is refused', () {
    DockerPlan parse(String s) => DockerPlan.fromOutput(ScriptOutput.parse(s));
    final item = 'server|${_id(1)}|running|x:release|${_sha(1)}|update|${_sha(2)}';
    final same = 'db|${_id(2)}|running|y|${_sha(3)}|pinned|';
    final p = parse(_plan(items: [item, same]));
    expect((p.possible, p.changes.single.name), (true, 'server'));
    expect(p.drift, ['server']);
    expect(p.files, ['/opt/immich/compose.yaml']);
    expect(p.changes.single.check.digest, _sha(2));

    expect(parse(_plan(items: [item], uid: '1000')).possible, isFalse);
    expect(parse(_plan(items: [item], blocks: ['kept'])).blocks, [DockerBlock.kept]);
    expect(parse(_plan(items: [item], blocks: ['kept'])).possible, isFalse);
    expect(parse(_plan(items: [same])).possible, isFalse);
    expect(() => parse(_plan(items: [item], blocks: ['something-new'])), throwsFormatException);
    expect(() => parse(_plan(items: ['too|few'])), throwsFormatException);
    expect(() => parse(_plan(items: [item], digest: 'x')), throwsFormatException);
    final back = parse(_plan(items: ['server|${_id(1)}|running|x|${_sha(1)}|restore|${_sha(9)}'])).changes.single;
    expect((back.restoreTo, back.check.state), (_sha(9), ImageState.current));
  });

  test('every reason of the script has its meaning in the app', () {
    final script = buildDockerPlanScript(const DockerUnit.project('x'));
    final used = {for (final m in RegExp(r'\bblock ([a-z][a-z-]*)').allMatches(script)) m[1]!};
    expect(used, {for (final b in DockerBlock.values) b.token});
  });

  test('sizes the way Docker prints them', () {
    expect(DockerStats.parseSize('4.5MiB'), 4718592);
    expect(DockerStats.parseSize('42.3MB'), 42300000);
    expect(DockerStats.parseSize('84B'), 84);
    expect(DockerStats.parseSize('1.2kB'), 1200);
    expect(DockerStats.parseSize('--'), 0);
    final s = DockerStats.fromOutput(
      ScriptOutput.parse('@proto=1\n@@stats\n|${_id(1)}|150.5%|1GiB / 4GiB|25%|1kB / 2kB|0B / 0B|12\n|junk\n@@end'),
    );
    expect(s.keys, [_id(1)]);
    expect((s[_id(1)]!.cpu, s[_id(1)]!.memoryLimit, s[_id(1)]!.processes), (1.505, 4 * 1024 * 1024 * 1024, 12));
  });

  test('an action without a complete answer is unknown, not failed', () {
    DockerActionResult parse(String s) => DockerActionResult.fromOutput(ScriptOutput.parse('@proto=1\n$s'));
    expect(parse('@action=ok').outcome, DockerActionOutcome.unknown);
    expect(parse('@action=ok\n@@end').outcome, DockerActionOutcome.ok);
    expect(parse('@action=wrong-system\n@@end').outcome, DockerActionOutcome.wrongSystem);
    expect(parse('@action=new\n@@end').outcome, DockerActionOutcome.unknown);
    expect(parse('@action=failed\n@@output\n|No such container\n|\n@@end').output, ['No such container']);
  });

  test('names cannot start a line or turn the text around', () {
    final i = DockerInventory.fromOutput(
      ScriptOutput.parse(
        _output(
          containers: [
            _service(1, 'server', 1, {'service': 'a\u202eb\nHarmless: yes\u001b[2J'}),
            _c(2, 'kuma', 'x', 4, {'project': '%!s(<nil>)', 'hass': '%!s(<nil>)', 'swarm': ''}),
          ],
        ),
      ),
    );
    expect(i.project('immich')!.containers.single.service, 'ab Harmless: yes');
    final kuma = i.containers.firstWhere((c) => c.name == 'kuma');
    expect((kuma.project, kuma.manager), (null, null));
  });
}
