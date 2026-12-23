// Runs the app's Docker code – scripts, parsers, updates and going back –
// against a real, DISPOSABLE Docker made by disposable_docker.sh. It creates,
// stops and replaces containers there.
//
//   tool/docker/disposable_docker.sh gn-docker-28 28
//   GN_DOCKER=gn-docker-28 flutter test tool/docker/docker_e2e_test.dart
//
// It only ever talks to that container, never to the Docker around it.
@Timeout(Duration(minutes: 5))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/docker/docker.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/data/docker/backend.dart';
import 'package:gatget_node/data/maintenance/target.dart';

final _name = Platform.environment['GN_DOCKER'] ?? '';
final _target = MaintenanceTarget.node('disposable');

Future<String> _run(String script, {Duration timeout = const Duration(minutes: 3)}) async {
  final p = await Process.start('docker', ['exec', '-i', _name, '/bin/sh', '-s']);
  p.stdin.add(utf8.encode(script));
  await p.stdin.close();
  unawaited(p.stderr.drain<void>());
  return p.stdout.transform(utf8.decoder).join().timeout(timeout);
}

/// What a person would do on the system itself.
Future<String> _sh(String command) async {
  final p = await Process.start('docker', [
    'exec', '-i', '-e', 'DOCKER_HOST=unix:///var/run/docker.sock', _name, '/bin/sh', '-e', '-s', //
  ]);
  p.stdin.add(utf8.encode(command));
  await p.stdin.close();
  final out = p.stdout.transform(utf8.decoder).join();
  final err = p.stderr.transform(utf8.decoder).join();
  if (await p.exitCode != 0) fail('$command\n${await out}\n${await err}');
  return (await out).trim();
}

final _backend = LiveDockerBackend((_, _) async => _run);

Future<JobStatus> _follow(String jobId) async {
  final end = DateTime.now().add(const Duration(minutes: 4));
  while (true) {
    final s = JobStatus.fromOutput(ScriptOutput.parse(await _run(buildStatusScript(jobId))));
    if (s.result.isFinal) {
      printOnFailure(s.log.join('\n'));
      return s;
    }
    if (DateTime.now().isAfter(end)) fail('job did not end');
    await Future<void>.delayed(const Duration(seconds: 1));
  }
}

Future<JobStatus> _change(DockerUnit unit, {bool restore = false}) async {
  final plan = await _backend.plan(_target, unit, restore: restore);
  expect(plan.blocks, isEmpty);
  final id = newJobId();
  final started = await _backend.start(_target, unit, jobId: id, plan: plan, restore: restore);
  expect(started.outcome, StartOutcome.started);
  return _follow(id);
}

Future<DockerContainer> _container(String name, {bool updates = false}) async =>
    (await _backend.inventory(_target, updates: updates)).containers.firstWhere((c) => c.name == name);

const _r = 'localhost:5000';

void main() {
  if (_name.isEmpty) {
    test('skipped', () {}, skip: 'needs disposable_docker.sh');
    return;
  }
  setUpAll(() {
    if (!_name.startsWith('gn-docker-')) throw StateError('not a disposable Docker: $_name');
  });

  Future<void> project(String name, String yaml) => _sh('''
mkdir -p /srv/$name
cat >/srv/$name/compose.yml <<'Y'
$yaml
Y
cd /srv/$name && docker compose up -d --quiet-pull 2>&1
''');

  test('inventory, usage and logs of a real Docker; no secrets in the answer', () async {
    await _sh('publish seen 1.0');
    await project('seen', '''
services:
  app:
    image: $_r/seen
    environment: {DB_PASSWORD: topsecret-env}
    volumes: ["data:/data", "/srv/seen:/etc/seen:ro"]
    ports: ["127.0.0.1:8081:8080", "8082:8080"]
    healthcheck: {test: "true", interval: 1s}
volumes: {data: }
''');
    await _sh(
      'docker run -d --name seen-single --memory 64m --restart unless-stopped $_r/seen sh -c "sleep 999 # --password=topsecret-arg"',
    );
    final raw = await _run(buildDockerInventoryScript(updates: true));
    expect(raw, isNot(contains('topsecret')));
    final i = DockerInventory.fromOutput(ScriptOutput.parse(raw, maxLine: 16384));
    expect(i.state, DockerState.ok);
    expect(i.version, startsWith(_name.split('-').last));
    expect(i.composeVersion, isNotNull);
    expect(i.space!.free, greaterThan(0));
    final p = i.project('seen')!;
    expect(p.files, ['/srv/seen/compose.yml']);
    final c = p.containers.single;
    expect(c.service, 'app');
    expect(c.isRunning, isTrue);
    expect(c.check!.state, ImageState.current);
    expect(c.mounts.map((m) => (m.target, m.writable)), containsAll([('/data', true), ('/etc/seen', false)]));
    expect(
      c.ports.where((x) => x.host != null).map((x) => (x.host, x.isPublic)),
      containsAll([('8081', false), ('8082', true)]),
    );
    expect(c.networks.keys, ['seen_default']);
    expect(i.usersOfVolume('seen_data').single.id, c.id);
    expect(i.image(c.imageId)!.version, '1.0');
    expect(i.networks.firstWhere((n) => n.name == 'seen_default').subnets, isNotEmpty);
    final single = i.single.firstWhere((x) => x.name == 'seen-single');
    expect(single.memoryLimit, 64 * 1024 * 1024);
    expect(single.restartPolicy, 'unless-stopped');

    final stats = await _backend.stats(_target);
    expect(stats[c.id]!.memory, greaterThan(0));
    expect(stats[single.id]!.memoryLimit, 64 * 1024 * 1024);
    expect((await _backend.logs(_target, c.id)).last, contains('version 1.0'));
    await _sh('cd /srv/seen && docker compose down -v 2>&1; docker rm -f seen-single');
  });

  test('start, stop and restart; wrong system refused', () async {
    await _sh('publish act 1.0');
    await project('act', 'services:\n  a: {image: $_r/act}\n  b: {image: $_r/act, depends_on: [a]}');
    final i = await _backend.inventory(_target);
    const unit = DockerUnit.project('act');
    final wrong = await _backend.act(_target, unit, DockerAction.stop, ident: 'a' * 64);
    expect(wrong.outcome, DockerActionOutcome.wrongSystem);
    expect((await _backend.inventory(_target)).project('act')!.running, 2);
    for (final (action, running) in [(DockerAction.stop, 0), (DockerAction.start, 2), (DockerAction.restart, 2)]) {
      final r = await _backend.act(_target, unit, action, ident: i.ident);
      expect(r.outcome, DockerActionOutcome.ok, reason: r.output.join('\n'));
      expect((await _backend.inventory(_target)).project('act')!.running, running);
    }
    final a = await _container('act-a-1');
    // Only a kept container is ever removed.
    final refused = await _backend.act(_target, DockerUnit.container(a.id), DockerAction.removeKept, ident: i.ident);
    expect(refused.outcome, DockerActionOutcome.failed);
    expect((await _container('act-a-1')).isRunning, isTrue);
    await _sh('cd /srv/act && docker compose down 2>&1');
  });

  test('Compose project: found, updated, data kept, and back again', () async {
    await _sh('publish web 1.0; publish side 1.0');
    await project('shop', '''
services:
  web:
    image: $_r/web
    volumes: ["data:/data", "/anon"]
    scale: 2
  side: {image: $_r/side}
  off: {image: $_r/side}
volumes: {data: }
''');
    await _sh('docker exec shop-web-1 sh -c "echo kept >/data/f; echo kept >/anon/f"; docker stop shop-off-1');
    const unit = DockerUnit.project('shop');
    expect((await _backend.plan(_target, unit)).blocks, [DockerBlock.nothing]);
    await _sh('publish web 2.0');
    final before = await _backend.inventory(_target, updates: true);
    expect(before.project('shop')!.updates, 2);
    expect(before.summary.updates, 2);
    // Looking does not download.
    expect((await _backend.plan(_target, unit)).changes, hasLength(2));
    expect(await _sh('docker exec shop-web-1 printenv APP_VERSION'), '1.0');

    final s = await _change(unit);
    expect(s.result, JobResult.succeeded);
    expect(s.units, hasLength(4));
    expect(await _sh('docker exec shop-web-1 printenv APP_VERSION'), '2.0');
    expect(await _sh('docker exec shop-web-2 printenv APP_VERSION'), '2.0');
    expect(await _sh('docker exec shop-web-1 cat /data/f /anon/f'), 'kept\nkept');
    var now = await _backend.inventory(_target, updates: true);
    final shop = now.project('shop')!;
    // What was not concerned was not touched.
    final side = before.project('shop')!.containers.firstWhere((c) => c.service == 'side');
    expect(now.container(side.id)!.startedAt, side.startedAt);
    expect(shop.containers.firstWhere((c) => c.service == 'off').isRunning, isFalse);
    expect(shop.updates, 0);
    expect(now.restorable(shop), ['web']);

    expect((await _change(unit, restore: true)).result, JobResult.succeeded);
    expect(await _sh('docker exec shop-web-2 printenv APP_VERSION'), '1.0');
    expect(await _sh('docker exec shop-web-1 cat /data/f /anon/f'), 'kept\nkept');
    now = await _backend.inventory(_target, updates: true);
    // Going back swaps the two, so the newer one can be brought back too.
    expect(now.restorable(now.project('shop')!), ['web']);
    expect(now.project('shop')!.updates, 2);
    await _sh('cd /srv/shop && docker compose down -v 2>&1');
  });

  test('a changed file is reported, a plan that no longer fits changes nothing', () async {
    await _sh('publish drift 1.0');
    await project('drift', 'services:\n  app: {image: $_r/drift}');
    const unit = DockerUnit.project('drift');
    await _sh('publish drift 2.0');
    final plan = await _backend.plan(_target, unit);
    expect(plan.drift, isEmpty);
    expect(plan.possible, isTrue);

    // Another image is published after the confirmation.
    await _sh('publish drift 3.0');
    var id = newJobId();
    expect((await _backend.start(_target, unit, jobId: id, plan: plan)).outcome, StartOutcome.started);
    expect((await _backend.start(_target, unit, jobId: id, plan: plan)).outcome, StartOutcome.duplicate);
    expect((await _follow(id)).result, JobResult.planChanged);
    expect(await _sh('docker exec drift-app-1 printenv APP_VERSION'), '1.0');

    // The file changes after the confirmation.
    final second = await _backend.plan(_target, unit);
    await _sh(
      r'''printf 'services:\n  app: {image: localhost:5000/drift, environment: {NEW: "1"}}\n' >/srv/drift/compose.yml''',
    );
    id = newJobId();
    await _backend.start(_target, unit, jobId: id, plan: second);
    expect((await _follow(id)).result, JobResult.planChanged);
    expect((await _backend.plan(_target, unit)).drift, ['app']);

    await _sh('mv /srv/drift/compose.yml /srv/drift/gone.yml');
    expect((await _backend.plan(_target, unit)).blocks, contains(DockerBlock.filesMissing));
    await _sh('docker rm -f drift-app-1');
    expect((await _backend.plan(_target, unit)).blocks, contains(DockerBlock.gone));
  });

  test('a bad new image is reported, and the way back works', () async {
    await _sh('publish sick 1.0');
    await project('sick', 'services:\n  app: {image: $_r/sick, restart: always}');
    const unit = DockerUnit.project('sick');
    await _sh("publish sick 2.0 'CMD [\"sh\",\"-c\",\"echo broken; exit 3\"]'");
    final s = await _change(unit);
    expect(s.result, JobResult.failed);
    expect(s.failure, JobFailure.unhealthy);
    expect((await _backend.inventory(_target)).project('sick')!.hasProblem, isTrue);
    expect((await _change(unit, restore: true)).result, JobResult.succeeded);
    expect(await _sh('docker exec sick-app-1 printenv APP_VERSION'), '1.0');
    await _sh('cd /srv/sick && docker compose down 2>&1');
  });

  test('an image or volume cannot decide which files are run', () async {
    await _sh(
      "publish evil 1.0 'LABEL com.docker.compose.project=evil com.docker.compose.project.config_files=/etc/evil.yml com.docker.compose.project.working_dir=/etc com.docker.compose.service=app com.docker.compose.oneoff=False'",
    );
    await _sh(
      r'''printf 'services:\n  app: {image: localhost:5000/evil, privileged: true}\n' >/etc/evil.yml; docker run -d --name evil localhost:5000/evil''',
    );
    expect((await _backend.plan(_target, const DockerUnit.project('evil'))).blocks, [DockerBlock.untrusted]);
    await _sh(r'''
docker rm -f evil; docker volume create evilv
d=/var/lib/docker/volumes/evilv/_data
printf 'services:\n  app: {image: localhost:5000/registry}\n' >$d/compose.yml
docker run -d --name evil2 --label com.docker.compose.project=evil2 --label com.docker.compose.oneoff=False \
  --label com.docker.compose.service=app --label com.docker.compose.project.config_files=$d/compose.yml \
  --label com.docker.compose.project.working_dir=$d busybox:1.37 sleep 999''');
    expect((await _backend.plan(_target, const DockerUnit.project('evil2'))).blocks, contains(DockerBlock.untrusted));
    await _sh('docker rm -f evil2');
  });

  test('images built here and pinned ones have no update', () async {
    await _sh(r'''
publish pin 1.0
docker pull -q localhost:5000/pin >/dev/null
d=$(docker image inspect --format '{{index .RepoDigests 0}}' localhost:5000/pin)
docker run -d --name pinned "$d"
printf 'FROM busybox:1.37\nCMD ["sleep","999"]\n' | docker build -q -t ownimage -
docker run -d --name built ownimage''');
    final i = await _backend.inventory(_target, updates: true);
    ImageState state(String name) => i.containers.firstWhere((c) => c.name == name).check!.state;
    expect(state('pinned'), ImageState.pinned);
    expect(state('built'), ImageState.local);
    expect(
      i.containers.firstWhere((c) => c.name == 'registry').check!.state,
      anyOf(ImageState.unknown, ImageState.local),
    );
    await _sh('docker rm -f pinned built');
  });

  test('container of its own: settings, data and way back', () async {
    await _sh("publish solo 1.0 'VOLUME /state'");
    await _sh(r'''
docker network create solonet
docker run -d --name solo --network solonet --network-alias friend --restart unless-stopped -e "SECRET=a b'c\"d\$x" -e MULTI="$(printf 'l1\nl2')" \
  -v solodata:/data -v /srv:/srv:ro -p 127.0.0.1:8099:8080 --memory 64m --label "own=x y" --hostname myhost --cap-drop NET_RAW \
  localhost:5000/solo
docker exec solo sh -c 'echo kept >/data/f; echo kept >/state/f'
''');
    final old = await _container('solo');
    final unit = DockerUnit.container(old.id);
    const facts =
        r'''{{json .HostConfig.PortBindings}} {{.HostConfig.Memory}} {{json .HostConfig.CapDrop}} {{.HostConfig.RestartPolicy.Name}} {{index .Config.Labels "own"}} {{.Config.Hostname}} {{.HostConfig.NetworkMode}}''';
    final settings = await _sh("docker inspect --format '$facts' solo");
    await _sh("publish solo 2.0 'VOLUME /state'");
    expect((await _container('solo', updates: true)).hasUpdate, isTrue);
    final s = await _change(unit);
    expect(s.result, JobResult.succeeded);
    expect(await _sh("docker inspect --format '$facts' solo"), settings);
    // The version came with the old image, so the new image decides it.
    expect(await _sh(r'''docker exec solo sh -c 'echo "$APP_VERSION|$SECRET|$MULTI"' '''), "2.0|a b'c\"d\$x|l1\nl2");
    expect(await _sh('docker exec solo cat /data/f /state/f'), 'kept\nkept');
    expect(await _sh('docker run --rm --network solonet busybox:1.37 ping -c1 -W2 friend >/dev/null && echo ok'), 'ok');
    final i = await _backend.inventory(_target);
    final now = i.containers.firstWhere((c) => c.name == 'solo');
    final kept = i.keptOf(now)!;
    expect(kept.id, old.id);
    expect(kept.isRunning, isFalse);
    expect(kept.restartPolicy, 'no');
    // A second update waits until the user removed the kept one.
    await _sh("publish solo 3.0 'VOLUME /state'");
    expect((await _backend.plan(_target, DockerUnit.container(now.id))).blocks, [DockerBlock.kept]);

    expect((await _change(DockerUnit.container(now.id), restore: true)).result, JobResult.succeeded);
    final back = await _container('solo');
    expect(back.id, old.id);
    expect(back.isRunning, isTrue);
    expect(back.restartPolicy, 'unless-stopped');
    final j = await _backend.inventory(_target);
    final r = await _backend.act(
      _target,
      DockerUnit.container(j.keptOf(back)!.id),
      DockerAction.removeKept,
      ident: j.ident,
    );
    expect(r.outcome, DockerActionOutcome.ok);
    expect((await _backend.inventory(_target)).keptOf(back), isNull);
    expect(await _sh('docker exec solo cat /data/f /state/f'), 'kept\nkept');
    // Nothing secret stays behind in the files of the jobs.
    expect(await _sh(r"grep -rl 'SECRET=' /var/lib/gatget-node | grep -v '[.]sh$' || echo none"), 'none');
    await _sh('docker rm -f solo; docker network rm solonet');
  });

  test('a container that does not start is undone at once', () async {
    await _sh('publish nostart 1.0; docker run -d --name nostart --restart always localhost:5000/nostart');
    final c = await _container('nostart');
    await _sh("publish nostart 2.0 'ENTRYPOINT [\"/not/there\"]'");
    final s = await _change(DockerUnit.container(c.id));
    expect(s.result, JobResult.failed);
    expect(s.failure, JobFailure.undone);
    final now = await _container('nostart');
    expect(now.id, c.id);
    expect(now.isRunning, isTrue);
    expect(now.restartPolicy, 'always');
    expect(await _sh('docker ps -aq --filter name=nostart | wc -l'), '1');
    await _sh('docker rm -f nostart');
  });

  test('what cannot be made anew safely is refused', () async {
    await _sh('''
publish odd 1.0; docker pull -q $_r/odd
docker run -d --name odd-rm --rm $_r/odd
docker run -d --name odd-host $_r/odd
docker run -d --name odd-guest --network container:odd-host $_r/odd
docker run -d --name odd-off $_r/odd; docker stop odd-off
docker run -d --name odd-vol --mount type=volume,dst=/x $_r/odd
publish odd 2.0''');
    Future<List<DockerBlock>> blocks(String name) async =>
        (await _backend.plan(_target, DockerUnit.container((await _container(name)).id))).blocks;
    expect(await blocks('odd-rm'), [DockerBlock.autoRemove]);
    expect(await blocks('odd-host'), [DockerBlock.sharedNetwork]);
    expect(await blocks('odd-guest'), [DockerBlock.sharedNetwork]);
    expect(await blocks('odd-off'), [DockerBlock.stopped]);
    expect(await blocks('odd-vol'), [DockerBlock.volumes]);
    await _sh('docker rm -f odd-rm odd-host odd-guest odd-off odd-vol');
  });
}
