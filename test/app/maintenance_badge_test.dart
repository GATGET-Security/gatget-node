import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/data_providers.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/maintenance_summary.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/maintenance/records.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/storage/stores.dart';

import '../helpers/faulty_repository.dart';

final class _Counting extends FaultyRepository {
  int overviews = 0;
  int updateLists = 0;

  @override
  Future<ClusterOverview> overview() {
    overviews++;
    return super.overview();
  }

  @override
  Future<List<AptUpdate>> aptUpdates(String node) {
    updateLists++;
    return super.aptUpdates(node);
  }
}

SystemReport _report({int updates = 0, RebootNeed reboot = RebootNeed.none, DateTime? at}) => SystemReport(
  checkedAt: at ?? DateTime.now(),
  ident: 'a' * 64,
  os: const OsRelease(id: 'debian', version: '13'),
  packageManager: PackageManager.apt,
  updates: [for (var i = 0; i < updates; i++) PackageUpdate(name: 'p$i', from: '1', to: '2')],
  reboot: reboot,
);

UpdateJob _job(String key, JobResult result) => UpdateJob(
  id: 'j' * 32,
  targetKey: key,
  targetName: key,
  startedAt: DateTime.now().subtract(const Duration(minutes: 5)),
  endedAt: DateTime.now(),
  result: result,
);

void main() {
  late _Counting repo;
  late ProviderContainer c;

  setUp(() async {
    repo = _Counting();
    c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore({'settings': '{"refresh":0}'})),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        serverConnectorProvider.overrideWithValue(FaultyConnector(repo)),
      ],
    );
    addTearDown(repo.dispose);
    addTearDown(c.dispose);
    await c.read(serversProvider.notifier).addDemo();
    c.listen(maintenanceBadgeProvider, (_, _) {});
  });

  int? badge() => c.read(maintenanceBadgeProvider);
  Future<void> records(Map<String, SystemReport> reports, {List<UpdateJob> jobs = const []}) async {
    await c
        .read(maintenanceRecordsProvider(c.read(activeServerProvider)!.id).notifier)
        .change((_) => MaintenanceRecords(reports: reports, jobs: jobs));
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  test('the badge loads nothing by itself and takes along what pages load', () async {
    await records({'guest/100': _report(updates: 3)});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(badge(), isNull, reason: 'nothing is known yet, which is not "nothing to do"');
    expect(repo.overviews, 0);
    expect(repo.updateLists, 0);

    // A page is open for a moment.
    final page = c.listen(overviewProvider, (_, _) {});
    await c.read(overviewProvider.future);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(badge(), 1);
    expect(repo.overviews, 1);
    expect(repo.updateLists, 0, reason: 'listening in starts nothing');
    page.close();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    // ignore: deprecated_member_use
    expect(c.exists(overviewProvider), isFalse, reason: 'and keeps nothing alive');

    // Results of a check arrive while no page shows the overview.
    await records({'guest/100': _report(), 'guest/103': _report(reboot: RebootNeed.flagged)});
    expect(badge(), 1);
    await records({'guest/100': _report(), 'guest/103': _report()});
    expect(badge(), 0);
    expect(repo.overviews, 1);
    expect(repo.updateLists, 0);
  });

  test('it is the number of the maintenance view', () async {
    c.listen(maintenanceSummaryProvider, (_, _) {});
    await c.read(overviewProvider.future);
    await records(
      {
        'node/pve': _report(updates: 2, reboot: RebootNeed.flagged),
        'guest/100': _report(updates: 1),
        // Recommended only, and up to date: nothing the user has to do.
        'guest/101': _report(reboot: RebootNeed.services),
        'guest/103': _report(reboot: RebootNeed.flagged),
        // Switched off: nothing can be done now.
        'guest/201': _report(updates: 9),
        // No longer exists.
        'guest/999': _report(updates: 9),
      },
      jobs: [_job('guest/105', JobResult.failed), _job('guest/106', JobResult.lost)],
    );
    final summary = c.read(maintenanceSummaryProvider).value!;
    expect(
      {
        for (final s in summary.systems)
          if (s.needsAttention) s.target.key,
      },
      {'node/pve', 'guest/100', 'guest/103', 'guest/105', 'guest/106'},
    );
    expect(summary.attention, 5);
    expect(badge(), 5);
  });

  test('a restart outside the app, and another server, do not leave an old number', () async {
    c.listen(overviewProvider, (_, _) {});
    final o = await c.read(overviewProvider.future);
    final guest = o.value.guestById(103)!;
    final before = DateTime.now().subtract(guest.uptime + const Duration(days: 1));
    await records({MaintenanceTarget.guest(guest).key: _report(reboot: RebootNeed.flagged, at: before)});
    c.invalidate(overviewProvider);
    await c.read(overviewProvider.future);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(badge(), 0, reason: 'it has started since');

    await records({'guest/100': _report(updates: 1)});

    expect(badge(), 1);
    await c.read(serversProvider.notifier).remove(c.read(activeServerProvider)!.id);
    expect(badge(), isNull);
  });
}
