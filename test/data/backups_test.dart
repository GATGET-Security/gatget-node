import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/backups/backup_overview.dart';
import 'package:gatget_node/data/demo/demo_prune.dart';

Guest _guest(int vmid, {String node = 'pve', bool template = false}) => Guest(
  ref: GuestRef(node: node, type: GuestType.lxc, vmid: vmid),
  name: 'ct$vmid',
  state: GuestState.running,
  template: template,
);

BackupEntry _archive(int vmid, DateTime t, {String storage = 'nas', bool protected = false}) => BackupEntry(
  volid: '$storage:backup/vzdump-lxc-$vmid-${t.millisecondsSinceEpoch}.tar.zst',
  storage: storage,
  created: t,
  vmid: vmid,
  size: 100,
  protected: protected,
  node: 'pve',
);

ClusterTask _task(String id, DateTime start, String status, {String node = 'pve'}) => ClusterTask(
  upid: 'UPID:$node:1:1:1:vzdump:$id:root@pam:',
  node: node,
  type: 'vzdump',
  id: id,
  startTime: start,
  endTime: start.add(const Duration(minutes: 5)),
  status: status,
);

NodeStorage _storage(String name, {String type = 'cifs', int total = 1000, int used = 100}) => NodeStorage(
  storage: name,
  type: type,
  content: const ['backup'],
  total: total,
  used: used,
  available: total - used,
);

void main() {
  final now = DateTime.utc(2026, 12, 21, 12);
  final daily = [for (var d = 0; d < 5; d++) now.subtract(Duration(days: d, hours: 9))];

  group('retention', () {
    test('parses property strings and objects alike', () {
      final a = RetentionPolicy.tryParse('keep-last=3,keep-daily=7');
      final b = RetentionPolicy.tryParse({'keep-last': 3, 'keep-daily': '7'});
      expect(a, b);
      expect(a!.format(), 'keep-last=3,keep-daily=7');
      expect(RetentionPolicy.tryParse(''), isNull);
      expect(RetentionPolicy.tryParse({'keep-all': true})!.keepAll, isTrue);
    });

    test('a job reads object-form retention from the API', () {
      final job = BackupJob.fromJson({
        'id': 'j',
        'schedule': 'sun 01:30',
        'prune-backups': {'keep-weekly': 4},
      });
      expect(job.retention, const RetentionPolicy(weekly: 4));
    });
  });

  group('job specs', () {
    test('switching selection removes the fields that no longer apply', () {
      const spec = BackupJobSpec(
        schedule: '02:00',
        storage: 'nas',
        selection: BackupSelection.include,
        vmids: [100, 101],
      );
      expect(spec.toParams(), containsPair('vmid', '100,101'));
      expect(spec.toParams().containsKey('all'), isFalse);
      expect(spec.deletions, containsAll(['all', 'exclude', 'pool', 'node', 'prune-backups', 'comment']));
      expect(spec.deletions, isNot(contains('vmid')));
    });

    test('include without guests is invalid', () {
      expect(const BackupJobSpec(schedule: '02:00', storage: 'nas', selection: BackupSelection.include).isValid, false);
      expect(const BackupJobSpec(schedule: ' ', storage: 'nas').isValid, false);
    });

    test('run now passes the job options on, without scheduling keys', () {
      final params = vzdumpParamsFromJob({
        'id': 'backup-x',
        'type': 'vzdump',
        'schedule': '03:00',
        'enabled': 1,
        'node': 'pve',
        'next-run': 1,
        'all': true,
        'storage': 'nas',
        'prune-backups': {'keep-last': 3, 'keep-daily': 7},
        'performance': {'max-workers': 2},
      });
      expect(params, {
        'all': '1',
        'storage': 'nas',
        'prune-backups': 'keep-last=3,keep-daily=7',
        'performance': 'max-workers=2',
      });
    });
  });

  group('schedules', () {
    test('daily time and weekday lists', () {
      final s = CalendarSchedule.tryParse('03:00')!;
      expect(s.previous(now), DateTime.utc(2026, 12, 21, 3));
      expect(s.next(now), DateTime.utc(2026, 12, 22, 3));
      // 2026-12-21 is a Monday.
      final w = CalendarSchedule.tryParse('sat,sun 01:30')!;
      expect(w.previous(now), DateTime.utc(2026, 12, 20, 1, 30));
      final r = CalendarSchedule.tryParse('mon..fri 22:00')!;
      expect(r.previous(now), DateTime.utc(2026, 12, 18, 22));
    });

    test('repetitions and minute-only schedules', () {
      expect(CalendarSchedule.tryParse('*/15')!.previous(now.add(const Duration(minutes: 7))), now);
      expect(CalendarSchedule.tryParse('2/6:00')!.hours, {2, 8, 14, 20});
      expect(CalendarSchedule.tryParse('hourly')!.minutes, {0});
    });

    test('the node offset shifts the wall clock', () {
      final s = CalendarSchedule.tryParse('03:00')!;
      // 03:00 in UTC+1 is 02:00 UTC.
      expect(s.previous(now, offset: const Duration(hours: 1)), DateTime.utc(2026, 12, 21, 2));
    });

    test('date-based schedules are not evaluated', () {
      expect(CalendarSchedule.tryParse('monthly'), isNull);
      expect(CalendarSchedule.tryParse('*-*-01 03:00'), isNull);
      expect(CalendarSchedule.tryParse('nonsense'), isNull);
    });

    test('node time rounds to quarter hours', () {
      final t = NodeTime.fromEpochs(timezone: 'Europe/Berlin', time: 1000, localtime: 1000 + 3601);
      expect(t.offset, const Duration(hours: 1));
    });
  });

  group('guest status', () {
    final job = const BackupJob(id: 'nightly', schedule: '03:00', storage: 'nas', all: true, exclude: [102]);

    BackupOverview overview({
      List<BackupEntry> archives = const [],
      List<ClusterTask> tasks = const [],
      List<UncoveredGuest>? uncovered,
      bool jobsReadable = true,
      List<BackupJob>? jobs,
      bool storageReadable = true,
    }) => BackupOverview(
      jobs: jobs ?? [job],
      jobsReadable: jobsReadable,
      storages: [BackupStorage(node: 'pve', storage: _storage('nas'), readable: storageReadable)],
      archives: archives,
      tasks: tasks,
      uncovered: uncovered,
      nodes: const ['pve'],
    );

    GuestBackupStatus statusOf(int vmid, BackupOverview o) => guestBackupStatuses([_guest(vmid)], o, now).single;

    test('regular daily backups are ok, an old newest archive is overdue', () {
      expect(statusOf(100, overview(archives: [for (final t in daily) _archive(100, t)])).health, BackupHealth.ok);
      final old = [for (final t in daily) _archive(100, t.subtract(const Duration(days: 3)))];
      expect(statusOf(100, overview(archives: old)).health, BackupHealth.overdue);
    });

    test('excluded guests are not covered; Proxmox'
        's own list wins', () {
      expect(statusOf(102, overview()).health, BackupHealth.notCovered);
      final viaServer = overview(uncovered: const [UncoveredGuest(vmid: 100)]);
      expect(statusOf(100, viaServer).health, BackupHealth.notCovered);
    });

    test('unreadable jobs or storages never claim a missing backup', () {
      expect(statusOf(100, overview(jobsReadable: false, jobs: const [])).health, BackupHealth.unknown);
      expect(statusOf(100, overview(storageReadable: false)).health, BackupHealth.unknown);
      expect(statusOf(100, overview()).health, BackupHealth.noArchive);
    });

    test('pool jobs make coverage unknown instead of "not covered"', () {
      final o = overview(
        jobs: const [BackupJob(id: 'p', schedule: '03:00', pool: 'prod')],
      );
      expect(statusOf(100, o).covered, isNull);
      expect(statusOf(100, o).health, BackupHealth.unknown);
    });

    test('only a failed task of exactly this guest marks it failed', () {
      final archives = [for (final t in daily) _archive(100, t)];
      // A multi-guest job run carries no guest id: not attributed.
      final multi = overview(
        archives: archives,
        tasks: [_task('', now.subtract(const Duration(hours: 1)), 'job errors')],
      );
      expect(statusOf(100, multi).health, BackupHealth.ok);
      final own = overview(archives: archives, tasks: [_task('100', now.subtract(const Duration(hours: 1)), 'error')]);
      expect(statusOf(100, own).health, BackupHealth.failed);
      // A newer archive resolves an older failure.
      final resolved = overview(archives: archives, tasks: [_task('100', daily.last, 'error')]);
      expect(statusOf(100, resolved).health, BackupHealth.ok);
    });

    test('templates are skipped', () {
      expect(guestBackupStatuses([_guest(900, template: true)], overview(), now), isEmpty);
    });
  });

  group('last job run', () {
    const job = BackupJob(id: 'nightly', schedule: '03:00', storage: 'nas', all: true);
    final due = DateTime.utc(2026, 12, 21, 3);

    BackupOverview overview(List<ClusterTask> tasks, {List<BackupJob> jobs = const [job], bool time = true}) =>
        BackupOverview(
          jobs: jobs,
          tasks: [...tasks, _task('', due.subtract(const Duration(days: 2)), 'OK')],
          nodes: const ['pve'],
          nodeTimes: time ? const {'pve': NodeTime(timezone: 'UTC', offset: Duration.zero)} : const {},
        );

    test('a task at the scheduled time is the run', () {
      final r = jobLastRun(job, overview([_task('', due.add(const Duration(seconds: 20)), 'WARNINGS: 1')]), now);
      expect(r.state, JobRunState.warning);
      expect(r.scheduled, due);
    });

    test('no task in the window is "not found", not "failed"', () {
      expect(jobLastRun(job, overview(const []), now).state, JobRunState.notFound);
    });

    test('two jobs due at the same time are ambiguous', () {
      const other = BackupJob(id: 'other', schedule: '03:05', storage: 'nas', vmids: [100]);
      final r = jobLastRun(job, overview([_task('', due, 'OK')], jobs: const [job, other]), now);
      expect(r.state, JobRunState.unknown);
    });

    test('unknown time zone or unparsable schedule is unknown', () {
      expect(jobLastRun(job, overview([_task('', due, 'OK')], time: false), now).state, JobRunState.unknown);
      const monthly = BackupJob(id: 'm', schedule: 'monthly', storage: 'nas', all: true);
      expect(jobLastRun(monthly, overview(const [], jobs: const [monthly]), now).state, JobRunState.unknown);
    });
  });

  group('space warnings', () {
    test('fill level thresholds', () {
      BackupStorage s(int used) => BackupStorage(
        node: 'pve',
        storage: _storage('nas', used: used),
      );
      expect(spaceWarning(s(100), const []), SpaceWarning.none);
      expect(spaceWarning(s(860), const []), SpaceWarning.nearlyFull);
      expect(spaceWarning(s(960), const []), SpaceWarning.full);
    });

    test('the next run may not fit – except on deduplicating PBS', () {
      final latest = [_archive(100, now)..size, _archive(101, now)];
      final big = [for (final a in latest) BackupEntry(volid: a.volid, storage: 'nas', created: now, size: 400)];
      final local = BackupStorage(node: 'pve', storage: _storage('nas', used: 500));
      final pbs = BackupStorage(
        node: 'pve',
        storage: _storage('pbs', type: 'pbs', used: 500),
      );
      expect(spaceWarning(local, big), SpaceWarning.mayNotFit);
      expect(spaceWarning(pbs, big), SpaceWarning.none);
    });
  });

  test('latest archive per guest, newest first', () {
    final o = BackupOverview(
      archives: [
        _archive(100, now.subtract(const Duration(days: 2))),
        _archive(100, now),
        _archive(106, now.subtract(const Duration(days: 1))),
      ],
    );
    expect(o.latestPerGuest.map((b) => (b.vmid, b.created)), [
      (100, now),
      (106, now.subtract(const Duration(days: 1))),
    ]);
  });

  group('demo prune simulation', () {
    test('keeps per rule, never touches protected archives', () {
      final archives = [
        for (final t in daily) _archive(100, t),
        _archive(100, now.subtract(const Duration(days: 30)), protected: true),
      ];
      final marks = simulatePrune(archives, const RetentionPolicy(last: 2));
      expect(marks.values.where((m) => m == PruneMark.keep), hasLength(2));
      expect(marks.values.where((m) => m == PruneMark.remove), hasLength(3));
      expect(marks[archives.last.volid], PruneMark.protected);
    });

    test('keep-all removes nothing', () {
      final archives = [for (final t in daily) _archive(100, t)];
      expect(simulatePrune(archives, const RetentionPolicy(keepAll: true)).values.toSet(), {PruneMark.keep});
    });
  });
}
