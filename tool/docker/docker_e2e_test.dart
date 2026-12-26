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
import 'dart:math';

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
    expect((await _backend.plan(_target, const DockerUnit.project('evil'))).blocks, [DockerBlock.gone]);
    // Even one that claims everything Compose sets.
    await _sh(
      "docker rm -f evil; publish evil 2.0 'LABEL com.docker.compose.project=evil com.docker.compose.config-hash=x com.docker.compose.project.config_files=/etc/evil.yml com.docker.compose.project.working_dir=/etc com.docker.compose.service=app com.docker.compose.oneoff=False'; docker pull -q localhost:5000/evil; docker run -d --name evil localhost:5000/evil",
    );
    expect((await _backend.plan(_target, const DockerUnit.project('evil'))).blocks, [DockerBlock.untrusted]);
    await _sh(r'''
docker rm -f evil; docker volume create evilv
d=/var/lib/docker/volumes/evilv/_data
printf 'services:\n  app: {image: localhost:5000/registry}\n' >$d/compose.yml
docker run -d --name evil2 --label com.docker.compose.config-hash=x --label com.docker.compose.project=evil2 --label com.docker.compose.oneoff=False \
  --label com.docker.compose.service=app --label com.docker.compose.project.config_files=$d/compose.yml \
  --label com.docker.compose.project.working_dir=$d busybox:1.37 sleep 999''');
    expect((await _backend.plan(_target, const DockerUnit.project('evil2'))).blocks, contains(DockerBlock.untrusted));
    await _sh('docker rm -f evil2');
  });

  test('Compose touches nothing beyond the plan', () async {
    await _sh(r'''
publish calm 1.0; printf 'FROM busybox:1.37\nCMD ["sleep","999"]\nLABEL n=1\n' | docker build -q -t ownpart -''');
    String yaml(String init) =>
        '''
services:
  a: {image: $_r/calm, scale: 2, stop_grace_period: 1s, depends_on: {init: {condition: service_completed_successfully}}}
  part: {image: ownpart, stop_grace_period: 1s, networks: [other]}
  flaky:
    image: busybox:1.37
    restart: always
    volumes: ["data:/data"]
    command: sh -c "[ -e /data/x ] || { touch /data/x; exit 1; }; sleep 999"
    stop_grace_period: 1s
  init: {image: busybox:1.37, command: "true $init"}
volumes: {data: }
networks: {other: }''';
    await project('calm', yaml('1'));
    // The project itself asks to remove what is not in its files.
    await _sh('''
echo COMPOSE_REMOVE_ORPHANS=1 >/srv/calm/.env
docker create --name calm-orphan --label com.docker.compose.project=calm --label com.docker.compose.oneoff=False \\
  --label com.docker.compose.service=orphan --label com.docker.compose.config-hash=x --label com.docker.compose.project.config_files=/srv/calm/compose.yml \\
  --label com.docker.compose.project.working_dir=/srv/calm busybox:1.37''');
    await _sh(r'''
publish calm 2.0; printf 'FROM busybox:1.37\nCMD ["sleep","999"]\nLABEL n=2\n' | docker build -q -t ownpart -''');
    await _sh("cat >/srv/calm/compose.yml <<'Y'\n${yaml('2')}\nY");
    const unit = DockerUnit.project('calm');
    final before = (await _backend.inventory(_target)).project('calm')!.containers;
    expect(before.firstWhere((c) => c.service == 'flaky').restarts, 1);

    final plan = await _backend.plan(_target, unit);
    expect(plan.blocks, isEmpty);
    expect(plan.items.map((i) => i.name), unorderedEquals(['a', 'a', 'flaky']));
    final s = await _change(unit);
    expect(s.result, JobResult.succeeded, reason: 'a restart weeks ago is no failure');
    final now = (await _backend.inventory(_target)).project('calm')!;
    for (final name in ['init', 'flaky', 'orphan', 'part']) {
      final (old, c) = (
        before.firstWhere((c) => c.service == name),
        now.containers.firstWhere((c) => c.service == name),
      );
      expect((c.id, c.startedAt), (old.id, old.startedAt), reason: name);
    }
    expect((await _backend.inventory(_target)).restorable(now), ['a']);

    await _sh('publish calm 3.0; docker stop calm-a-2');
    expect((await _backend.plan(_target, unit)).blocks, contains(DockerBlock.stopped));
    await _sh('docker start calm-a-2; docker rm calm-orphan calm-init-1');
    expect((await _backend.plan(_target, unit)).blocks, isEmpty);

    // Only newer versions of Compose replace networks and volumes.
    final compose = (await _backend.inventory(_target)).composeVersion!.split('.').map(int.tryParse).toList();
    if (compose[0]! > 2 || compose[1]! >= 40) {
      await _sh(r"sed -i 's/^networks: .*/networks: {other: , default: {labels: {x: y}}}/' /srv/calm/compose.yml");
      expect((await _backend.plan(_target, unit)).blocks, [DockerBlock.resources]);
      await _sh(
        r"sed -i 's/^networks: .*/networks: {other: }/; s/^volumes: .*/volumes: {data: {labels: {x: y}}}/' /srv/calm/compose.yml",
      );
      expect((await _backend.plan(_target, unit)).blocks, [DockerBlock.resources]);
    }
    await _sh('cd /srv/calm && docker compose down -v 2>&1');
  });

  test('a file that changes during the download is not run', () async {
    await _sh('publish late 1.0');
    await project('late', 'services:\n  app: {image: $_r/late, stop_grace_period: 1s}');
    const unit = DockerUnit.project('late');
    await _sh(r'''
publish late 2.0
cat >/usr/local/sbin/docker <<'W'
#!/bin/sh
/usr/local/bin/docker "$@"; r=$?
[ "$1" = pull ] && echo '    privileged: true' >>/srv/late/more.yml && sed -i 's/1s}/1s, privileged: true}/' /srv/late/compose.yml
exit $r
W
chmod +x /usr/local/sbin/docker''');
    try {
      expect((await _change(unit)).result, JobResult.planChanged);
    } finally {
      await _sh('rm /usr/local/sbin/docker');
    }
    expect(await _sh('docker exec late-app-1 printenv APP_VERSION'), '1.0');
    await _sh('docker rm -f late-app-1');
  });

  test('one change at a time: an action waits for a job, and the other way round', () async {
    await _sh('publish turn 1.0; docker run -d --name turn --stop-timeout 1 $_r/turn');
    final c = await _container('turn');
    final ident = (await _backend.inventory(_target)).ident;
    Future<DockerActionOutcome> restart() async =>
        (await _backend.act(_target, DockerUnit.container(c.id), DockerAction.restart, ident: ident)).outcome;
    // A job that was requested and has not written its process yet.
    final id = newJobId();
    await _sh(
      '''
mkdir -p /var/lib/gatget-node; cd /var/lib/gatget-node
printf 'start=%s\nboot=%s\nphase=starting\n' "\$(date +%s)" "\$(cat /proc/sys/kernel/random/boot_id)-\$(sed 's/^.*) //' /proc/1/stat | cut -d' ' -f20)" >$id.state; printf %s $id >current''',
    );
    expect(await restart(), DockerActionOutcome.busy);
    await _sh('echo end=1 >>/var/lib/gatget-node/$id.state');
    // An action of another device holds the lock.
    await _sh('(flock 9; sleep 4) 9>/var/lib/gatget-node/lock >/dev/null 2>&1 & sleep 1');
    expect(await restart(), DockerActionOutcome.busy);
    await _sh('sleep 4');
    expect(await restart(), DockerActionOutcome.ok);
    await _sh('docker rm -f turn');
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
      // Depends on whether the real registry can be reached.
      anyOf(ImageState.unknown, ImageState.local, ImageState.current, ImageState.update),
    );
    await _sh('docker rm -f pinned built');
  });

  test('a private registry: the sign-in of the system is used, and its absence is said', () async {
    String random(int bytes) =>
        List.generate(bytes, (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    final password = random(12);
    // Registries only take bcrypt, which the crypt() of Linux knows.
    final salt = '\$2b\$05\$${random(11)}';
    final hash = '${(await Process.run('perl', ['-e', r'print crypt($ARGV[0], $ARGV[1])', password, salt])).stdout}';
    expect(hash, startsWith(r'$2b$05$'));
    const r = 'localhost:5001';
    Future<void> offer(String version) => _sh('''
publish private-source $version
docker pull -q $_r/private-source
docker tag $_r/private-source $r/staging:$version
docker push -q $r/staging:$version
docker buildx imagetools create -t $r/app:latest $r/staging:$version 2>&1
''');
    Future<void> signIn() => _sh("printf %s '$password' | docker login -u someone --password-stdin $r 2>&1");
    await _sh('''
mkdir -p /srv/registry
printf '%s\\n' 'someone:$hash' >/srv/registry/users
docker rm private-registry 2>/dev/null || true
docker run -d --name private-registry -p 127.0.0.1:5001:5000 -v /srv/registry:/auth:ro -e REGISTRY_AUTH=htpasswd -e REGISTRY_AUTH_HTPASSWD_REALM=test -e REGISTRY_AUTH_HTPASSWD_PATH=/auth/users registry:2
sleep 2
''');
    await signIn();
    await offer('1.0');
    await project('private', '''
services:
  app: {image: $r/app}
''');
    Future<ImageCheck> check() async =>
        (await _backend.inventory(_target, updates: true)).project('private')!.containers.single.check!;
    expect((await check()).state, ImageState.current);
    await offer('2.0');
    expect((await check()).state, ImageState.update);
    await _sh('docker logout $r');
    final without = await check();
    expect((without.state, without.problem), (ImageState.unknown, ImageProblem.auth));
    await signIn();
    expect((await _change(const DockerUnit.project('private'))).result, JobResult.succeeded);
    expect(await _sh(r"docker exec private-app-1 sh -c 'echo $APP_VERSION'"), '2.0');
    expect(await _run(buildDockerInventoryScript(updates: true)), isNot(contains(password)));
    await _sh('docker logout $r; docker stop -t 1 private-app-1 private-registry');
  });

  test('an image for several processors: a change of the whole is one update', () async {
    Future<void> offer(String version) => _sh('''
for a in amd64 arm64; do
  printf 'FROM scratch\\nENV APP_VERSION=$version\\nCMD ["/none"]\\n' | docker build -q --platform linux/\$a -t $_r/multi-\$a:$version -
  docker push -q $_r/multi-\$a:$version
done
docker buildx imagetools create -t $_r/multi:latest $_r/multi-amd64:$version $_r/multi-arm64:$version 2>&1
''');
    await offer('1');
    await _sh('docker create --name multi $_r/multi 2>&1');
    expect((await _container('multi', updates: true)).check!.state, ImageState.current);
    await offer('2');
    expect((await _container('multi', updates: true)).check!.state, ImageState.update);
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

  test('unusual settings are carried over exactly', () async {
    await _sh(r'''
publish exact 1.0 'ENTRYPOINT ["/bin/busybox"]' 'CMD ["sleep","999"]'
docker pull -q localhost:5000/exact
docker run -d --name exact-none --stop-timeout 1 --entrypoint "" -e "TOKEN=topsecret-env" localhost:5000/exact sleep 998
docker run -d --name exact-same --stop-timeout 1 --entrypoint /bin/busybox localhost:5000/exact sleep 999
docker create --name exact-from -v exactro:/ro busybox:1.37
docker run -d --name exact-more --stop-timeout 1 --volumes-from exact-from:ro -v exactdata:/slash/ --mac-address 02:42:0a:63:00:aa localhost:5000/exact
publish exact 2.0 'ENTRYPOINT ["/bin/busybox"]' 'CMD ["sleep","999"]'
cat >/usr/local/sbin/grep <<'W'
#!/bin/sh
printf '%s\n' "$*" >>/tmp/grep.args
exec /bin/grep "$@"
W
chmod +x /usr/local/sbin/grep''');
    const facts = r'''{{.Path}} {{json .Args}} {{range .Mounts}}{{.Destination}}={{.RW}} {{end}}''';
    try {
      for (final name in ['exact-none', 'exact-same', 'exact-more']) {
        final before = await _sh("docker inspect --format '$facts' $name");
        final s = await _change(DockerUnit.container((await _container(name)).id));
        expect(s.result, JobResult.succeeded, reason: '$name ${s.log.join('\n')}');
        expect(
          (await _sh("docker inspect --format '$facts' $name")).split(' ')..sort(),
          before.split(' ')..sort(),
          reason: name,
        );
      }
      expect(await _sh('cat /tmp/grep.args'), isNot(contains('topsecret')), reason: 'arguments are public');
    } finally {
      await _sh('rm -f /usr/local/sbin/grep /tmp/grep.args');
    }
    expect(await _sh('docker exec exact-more cat /sys/class/net/eth0/address'), '02:42:0a:63:00:aa');
    await _sh('docker rm -f \$(docker ps -aq --filter name=exact-)');
  });

  test('going back that fails, and a job that is cut off, leave the container running', () async {
    await _sh(r'''
publish safe 1.0; docker network create safenet
docker run -d --name safe --stop-timeout 1 --restart always --network safenet localhost:5000/safe
publish safe 2.0
docker create --name safe.gatget-new busybox:1.37''');
    // What an earlier job never started is no obstacle.
    expect((await _change(DockerUnit.container((await _container('safe')).id))).result, JobResult.succeeded);
    final now = await _container('safe');
    // The kept one refers to a network that no longer exists.
    await _sh(
      'docker network disconnect safenet safe; docker network rm safenet; docker network create safenet; docker network connect safenet safe',
    );
    final s = await _change(DockerUnit.container(now.id), restore: true);
    expect((s.result, s.failure), (JobResult.failed, JobFailure.undone));
    var c = await _container('safe');
    expect((c.id, c.isRunning, c.restartPolicy), (now.id, true, 'always'));
    expect((await _container('safe.gatget-previous')).restartPolicy, 'no');
    await _sh('docker rm safe.gatget-previous; docker rm -f safe');

    // The system shuts down while the old container is being stopped.
    await _sh('''
publish safe 3.0; docker pull -q $_r/safe
docker run -d --name safe --stop-timeout 5 --restart always $_r/safe sh -c 'trap "" TERM; while :; do sleep 1; done'
publish safe 4.0''');
    c = await _container('safe');
    final unit = DockerUnit.container(c.id);
    final plan = await _backend.plan(_target, unit);
    expect(plan.blocks, isEmpty);
    final id = newJobId();
    await _backend.start(_target, unit, jobId: id, plan: plan);
    await _sh('''
cd /var/lib/gatget-node; for i in \$(seq 100); do docker inspect safe.gatget-new >/dev/null 2>&1 && break; sleep 0.2; done
sleep 1; kill -TERM "\$(sed -n 's/^pid=//p' $id.state)"''');
    expect((await _follow(id)).failure, JobFailure.undone);
    final after = await _container('safe');
    expect((after.id, after.isRunning, after.restartPolicy), (c.id, true, 'always'));
    expect(await _sh('docker ps -aq --filter name=safe | wc -l'), '1');

    await _sh('docker run -d --name safe.gatget-swap busybox:1.37 sleep 99');
    expect((await _backend.plan(_target, unit)).blocks, [DockerBlock.leftover]);
    await _sh('docker rm -f safe safe.gatget-swap; docker network rm safenet');
  });

  test('what cannot be made anew safely is refused', () async {
    await _sh('''
publish odd 1.0; docker pull -q $_r/odd
docker run -d --name odd-rm --rm $_r/odd
docker run -d --name odd-host $_r/odd
docker run -d --name odd-guest --network container:odd-host $_r/odd
docker run -d --name odd-pid --pid container:odd-guest $_r/odd
docker run -d --name odd-off $_r/odd; docker stop odd-off
docker run -d --name odd-vol --mount type=volume,dst=/x $_r/odd
publish odd 2.0''');
    Future<List<DockerBlock>> blocks(String name) async =>
        (await _backend.plan(_target, DockerUnit.container((await _container(name)).id))).blocks;
    expect(await blocks('odd-rm'), [DockerBlock.autoRemove]);
    expect(await blocks('odd-host'), [DockerBlock.sharedNetwork]);
    expect(await blocks('odd-guest'), [DockerBlock.sharedNetwork]);
    expect(await blocks('odd-pid'), [DockerBlock.sharedNetwork]);
    expect(await blocks('odd-off'), [DockerBlock.stopped]);
    expect(await blocks('odd-vol'), [DockerBlock.volumes]);
    await _sh('docker run -d --name odd-user --link odd-host:db $_r/odd');
    expect(await blocks('odd-host'), unorderedEquals([DockerBlock.sharedNetwork, DockerBlock.links]));
    await _sh('docker rm -f odd-user odd-rm odd-host odd-guest odd-pid odd-off odd-vol');
  });

  test('a shutdown ends every process of the job: the container still runs afterwards', () async {
    await _sh('''
publish group 1.0; docker pull -q $_r/group
docker run -d --name group --stop-timeout 6 --restart always $_r/group sh -c 'trap "" TERM; while :; do sleep 1; done'
publish group 2.0''');
    final c = await _container('group');
    final unit = DockerUnit.container(c.id);
    final plan = await _backend.plan(_target, unit);
    final id = newJobId();
    await _backend.start(_target, unit, jobId: id, plan: plan);
    // As systemd does it: also the `docker stop` that is waiting.
    await _sh(
      '''
cd /var/lib/gatget-node; for i in \$(seq 100); do docker inspect group.gatget-new >/dev/null 2>&1 && break; sleep 0.2; done
sleep 1; p=\$(sed -n 's/^pid=//p' $id.state); kill -TERM -"\$(ps -o pid,pgid | awk -v p="\$p" '\$1 == p { print \$2 }')"''',
    );
    expect((await _follow(id)).failure, JobFailure.undone);
    await Future<void>.delayed(const Duration(seconds: 8));
    final after = await _container('group');
    expect((after.id, after.isRunning, after.restartPolicy), (c.id, true, 'always'));
    await _sh('docker rm -f group');
  });

  test('without a complete preview nothing is updated', () async {
    await _sh('publish blind 1.0');
    await project('blind', '''
services:
  a: {image: $_r/blind, stop_grace_period: 1s, configs: [c]}
configs: {c: {content: hello}}''');
    await _sh('''
publish blind 2.0; docker pull -q $_r/blind
printf 'networks: {default: {labels: {x: y}}}\\n' >>/srv/blind/compose.yml''');
    final compose = (await _backend.inventory(_target)).composeVersion!.split('.').map(int.tryParse).toList();
    if (compose[0]! > 2 || compose[1]! >= 40) {
      expect((await _backend.plan(_target, const DockerUnit.project('blind'))).blocks, contains(DockerBlock.resources));
    }
    await _sh('cd /srv/blind && docker compose down 2>&1');
  });

  test('going back never gives another service an older version', () async {
    await _sh('publish pair 1.0');
    await project('pair', 'services:\n  a: {image: $_r/pair, stop_grace_period: 1s}');
    await _sh('publish pair 2.0');
    const unit = DockerUnit.project('pair');
    expect((await _change(unit)).result, JobResult.succeeded);
    expect((await _backend.plan(_target, unit, restore: true)).blocks, isEmpty);
    await _sh('''
printf '  b: {image: $_r/pair, stop_grace_period: 1s}\\n' >>/srv/pair/compose.yml
cd /srv/pair && docker compose up -d 2>&1''');
    expect((await _backend.plan(_target, unit, restore: true)).blocks, [DockerBlock.sameImage]);
    await _sh('docker stop pair-b-1');
    expect((await _backend.plan(_target, unit, restore: true)).blocks, [DockerBlock.sameImage]);
    await _sh('cd /srv/pair && docker compose down 2>&1');
  });

  test('restarts along with others are announced; the log names no parts of passwords', () async {
    await _sh(r'publish chain 1.$(date +%s); docker pull -q localhost:5000/chain');
    await project('chain', '''
services:
  a: {image: $_r/chain, stop_grace_period: 1s, environment: {PW: "\${PW}"}}
  dep:
    image: busybox:1.37
    command: sleep 999
    stop_grace_period: 1s
    depends_on: {a: {condition: service_started, restart: true}}
  loop: {image: busybox:1.37, command: "sh -c 'sleep 9; exit 1'", restart: always}''');
    await _sh(r'''
echo 'PW=Hunter$Secret99word' >/srv/chain/.env; publish chain 2.$(date +%s)''');
    const unit = DockerUnit.project('chain');
    // Until it has failed at least once.
    await Future<void>.delayed(const Duration(seconds: 12));
    final plan = await _backend.plan(_target, unit);
    expect(plan.blocks, isEmpty);
    expect(plan.also, ['dep']);
    final before = await _container('chain-dep-1');
    final id = newJobId();
    expect((await _backend.start(_target, unit, jobId: id, plan: plan)).outcome, StartOutcome.started);
    expect((await _follow(id)).result, JobResult.succeeded, reason: 'loop failed before as well');
    final after = await _container('chain-dep-1');
    // Older versions of Compose make it anew instead of restarting it.
    expect(after.startedAt, isNot(before.startedAt));
    expect(await _sh('grep -c Secret99word /var/lib/gatget-node/$id.log || true'), '0');
    await _sh('cd /srv/chain && docker compose down 2>&1');
  });

  test('a job is noticed without root; images do not crowd out or join others', () async {
    await _sh(
      '''
publish crowd 1.0 'LABEL com.docker.compose.project=crowdy com.docker.compose.service=x'
docker run -d --name crowd-1 --expose 20000-22500 $_r/crowd; docker run -d --name crowd-2 -p 8055:8055 busybox:1.37 sleep 99''',
    );
    final inv = await _backend.inventory(_target);
    expect(inv.containers.firstWhere((c) => c.name == 'crowd-2').ports.any((p) => p.host == '8055'), isTrue);
    expect(inv.project('crowdy'), isNull);
    // Any process whose command line is that of a job.
    await _sh('''
printf 'sleep 60\\n' >/var/lib/gatget-node/0fake.sh; (sh /var/lib/gatget-node/0fake.sh >/dev/null 2>&1 &)
adduser -D -G "\$(stat -c %G /var/run/docker.sock)" plain 2>/dev/null || true''');
    Future<String> plain(String script) async {
      final p = await Process.start('docker', ['exec', '-i', '-u', 'plain', _name, '/bin/sh', '-s']);
      p.stdin.add(utf8.encode(script));
      await p.stdin.close();
      return p.stdout.transform(utf8.decoder).join();
    }

    // Without root, a system may be known by something else.
    final unit = DockerUnit.container(inv.containers.firstWhere((c) => c.name == 'crowd-2').id);
    final ident = RegExp('@ident=([0-9a-f]+)').firstMatch(await plain(buildDockerPlanScript(unit)))![1]!;
    final script = buildDockerActionScript(unit: unit, action: DockerAction.restart, ident: ident);
    expect(await plain(script), contains('@action=busy'));
    await _sh('pkill -f 0fake.sh; rm /var/lib/gatget-node/0fake.sh');
    expect(await plain(script), contains('@action=ok'));
    await _sh('docker rm -f crowd-1 crowd-2');
  });

  test('services that share a network card are updated together', () async {
    await _sh('publish vpn 1.0; publish behind 1.0');
    await project('shared', '''
services:
  vpn: {image: $_r/vpn, stop_grace_period: 1s}
  app: {image: $_r/behind, network_mode: "service:vpn", stop_grace_period: 1s}
''');
    await _sh('publish vpn 2.0');
    final before = (await _backend.inventory(_target)).project('shared')!;
    final result = await _change(DockerUnit.project(before.name));
    expect(result.result, JobResult.succeeded);
    final i = await _backend.inventory(_target, updates: true);
    final after = i.project('shared')!;
    expect(after.containers.every((c) => c.isRunning), isTrue);
    DockerContainer of(String service) => after.containers.firstWhere((c) => c.service == service);
    expect(i.image(of('vpn').imageId)!.version, '2.0');
    // The other one hangs on the new container, not on the one that is gone.
    expect(await _sh("docker inspect -f '{{.HostConfig.NetworkMode}}' ${of('app').id}"), 'container:${of('vpn').id}');
    expect(await _sh('docker exec ${of('app').id} hostname'), await _sh('docker exec ${of('vpn').id} hostname'));
    await _sh('cd /srv/shared && docker compose down 2>&1');
  });

  test('a container with an address of its own: macvlan is refused, IPv6 is kept', () async {
    await _sh('''
publish lan 1.0; docker pull -q $_r/lan
docker network create -d macvlan --subnet 10.99.0.0/24 -o parent=docker0 lannet
docker run -d --name lan --network lannet --ip 10.99.0.9 $_r/lan
publish lan 2.0''');
    // Two containers with the same address would meet in the network.
    expect((await _backend.plan(_target, DockerUnit.container((await _container('lan')).id))).blocks, [
      DockerBlock.networks,
    ]);
    await _sh('docker rm -f lan; docker network rm lannet');

    // Not every kernel that runs these tests has IPv6.
    if (await _sh('ls /proc/net/if_inet6 2>/dev/null || true') == '') {
      markTestSkipped('no IPv6 in this kernel');
      return;
    }
    await _sh('''
docker network create --ipv6 --subnet fd00:99::/64 six
docker run -d --name six --stop-timeout 1 --network six --ip6 fd00:99::9 $_r/lan
publish lan 3.0''');
    expect((await _change(DockerUnit.container((await _container('six')).id))).result, JobResult.succeeded);
    expect(
      await _sh("docker inspect -f '{{range .NetworkSettings.Networks}}{{.GlobalIPv6Address}}{{end}}' six"),
      'fd00:99::9',
    );
    await _sh('docker rm -f -v \$(docker ps -aq --filter name=six); docker network rm six');
  });

  test('Swarm looks after its containers, the app only shows them', () async {
    await _sh(
      'docker swarm init --advertise-addr 127.0.0.1; docker service create --detach --name svc busybox:1.37 sleep 999',
    );
    try {
      DockerContainer? c;
      for (var i = 0; i < 30 && c == null; i++) {
        c = (await _backend.inventory(_target)).containers.where((c) => c.name.startsWith('svc.')).firstOrNull;
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      expect(c!.manager, 'Docker Swarm');
      expect((await _backend.plan(_target, DockerUnit.container(c.id))).blocks, contains(DockerBlock.managed));
    } finally {
      await _sh('docker service rm svc; docker swarm leave --force');
    }
  });

  test('dozens of containers are listed completely and in time', () async {
    await _sh('publish many 1.0; docker pull -q $_r/many');
    await project(
      'many',
      'services:\n${[for (var i = 0; i < 60; i++) '  s$i: {image: $_r/many, stop_grace_period: 0s, network_mode: none}'].join('\n')}',
    );
    final watch = Stopwatch()..start();
    final p = (await _backend.inventory(_target, updates: true)).project('many')!;
    printOnFailure('${watch.elapsed}');
    expect(p.containers, hasLength(60));
    expect(p.containers.every((c) => c.isRunning && c.check?.state == ImageState.current), isTrue);
    expect(watch.elapsed, lessThan(const Duration(seconds: 60)));
    expect((await _backend.stats(_target)).length, greaterThanOrEqualTo(60));
    await _sh('cd /srv/many && docker compose down 2>&1');
  });

  test('the power fails in the middle of an update of a project: nothing is lost, and it can be done again', () async {
    await _sh('publish power 1.0');
    await project('power', '''
services:
  a: {image: $_r/power, volumes: ["data:/data"], restart: always, stop_grace_period: 1s}
  b: {image: $_r/power, restart: always, stop_grace_period: 8s, command: ["sh", "-c", "trap '' TERM; while :; do sleep 1; done"]}
volumes: {data: }
''');
    await _sh('docker exec power-a-1 sh -c "echo kept >/data/file"; publish power 2.0');
    final unit = const DockerUnit.project('power');
    final plan = await _backend.plan(_target, unit);
    expect(plan.blocks, isEmpty);
    final id = newJobId();
    await _backend.start(_target, unit, jobId: id, plan: plan);
    // Both are being replaced: one is new already, the other still stops.
    await _sh(
      '''
for i in \$(seq 200); do docker ps -a --format '{{.Names}} {{.Image}} {{.Status}}' | grep -q 'power-a-1.*Up' && [ "\$(docker ps -aq --filter label=com.docker.compose.project=power | wc -l)" -gt 2 ] && break; sleep 0.1; done''',
    );
    await Process.run('docker', ['kill', '-s', 'KILL', _name]);
    expect((await Process.run('docker', ['start', _name])).exitCode, 0);
    for (var i = 0; i < 60; i++) {
      final up = await Process.run('docker', [
        'exec',
        '-e',
        'DOCKER_HOST=unix:///var/run/docker.sock',
        _name,
        'docker',
        'info',
      ]);
      if (up.exitCode == 0) break;
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    await _sh('for i in \$(seq 60); do curl -s -o /dev/null http://$_r/v2/ && break; sleep 0.5; done');
    // Nothing goes on by itself, and nothing is said to have worked.
    expect((await _follow(id)).result, isNot(JobResult.succeeded));
    // The old containers run again with their data; what Compose had made
    // for them is in the way, and the app says so.
    expect(await _sh('docker exec power-a-1 cat /data/file'), 'kept');
    final again = await _backend.plan(_target, unit);
    expect(again.blocks, [DockerBlock.leftover]);
    await _sh('docker rm \$(docker ps -aq --filter status=created --filter label=com.docker.compose.project=power)');
    expect((await _change(unit)).result, JobResult.succeeded);
    final i = await _backend.inventory(_target, updates: true);
    final after = i.project('power')!;
    expect(after.containers, hasLength(2));
    expect(after.containers.every((c) => c.isRunning && i.image(c.imageId)!.version == '2.0'), isTrue);
    expect(await _sh('docker exec power-a-1 cat /data/file'), 'kept');
    await _sh('cd /srv/power && docker compose down -v 2>&1');
  });
}
