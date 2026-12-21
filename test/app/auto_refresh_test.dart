import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/data/settings/app_settings.dart';
import 'package:gatget_node/data/storage/stores.dart';

void main() {
  var builds = 0;
  // 1 s refresh interval scaled down to 20 ms.
  final ticking = Provider.autoDispose<int>((ref) {
    autoRefresh(ref, factor: 0.02);
    return ++builds;
  });

  ProviderContainer container() {
    final kv = MemoryKeyValueStore();
    kv.setString('settings', const AppSettings(refreshSeconds: 1).encode());
    final c = ProviderContainer(overrides: [keyValueStoreProvider.overrideWithValue(kv)]);
    addTearDown(c.dispose);
    return c;
  }

  setUp(() => builds = 0);

  test('refreshes on schedule in the foreground', () async {
    final c = container();
    final sub = c.listen(ticking, (_, _) {});
    addTearDown(sub.close);
    await Future<void>.delayed(const Duration(milliseconds: 90));
    expect(builds, greaterThan(2));
  });

  test('does not poll in the background and refreshes once on return', () async {
    final c = container();
    final sub = c.listen(ticking, (_, _) {});
    addTearDown(sub.close);
    c.read(appForegroundProvider).value = false;
    final before = builds;
    await Future<void>.delayed(const Duration(milliseconds: 120));
    // At most the build that was already due when the app left.
    expect(builds - before, lessThanOrEqualTo(1));
    final paused = builds;

    c.read(appForegroundProvider).value = true;
    c.read(ticking);
    expect(builds, paused + 1);
  });

  test('leaving the app does not itself trigger a reload', () async {
    final c = container();
    final sub = c.listen(ticking, (_, _) {});
    addTearDown(sub.close);
    final before = builds;
    c.read(appForegroundProvider).value = false;
    c.read(ticking);
    expect(builds, before);
  });
}
