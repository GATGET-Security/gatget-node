import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/data_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

/// Pumps long enough for demo tasks (300 ms per step) to finish.
Future<void> settle(WidgetTester tester, {int steps = 12}) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> closeProgressSheet(WidgetTester tester) async {
  final close = find.widgetWithText(FilledButton, 'Close');
  if (close.evaluate().isNotEmpty) {
    await tester.tap(close.last);
    await settle(tester, steps: 4);
  }
}

void main() {
  testWidgets('container wizard creates a container through a tracked task', (tester) async {
    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);

    await tester.tap(find.text('Instances').last);
    await settle(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester, steps: 4);
    await tester.tap(find.text('New container'));
    await settle(tester);

    // General
    expect(find.text('Step 1 of 6'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Hostname'), 'wiki');
    await tester.tap(find.text('Next'));
    await settle(tester);
    // Template: a Debian template is preselected.
    expect(find.text('Step 2 of 6'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await settle(tester);
    // Access: nothing set yet → the step refuses to continue.
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('Step 3 of 6'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Root password'), 'correct-horse');
    await tester.enterText(find.widgetWithText(TextFormField, 'Repeat password'), 'correct-horse');
    await tester.tap(find.text('Next'));
    await settle(tester);
    // Resources, network, summary
    expect(find.text('Step 4 of 6'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('Step 5 of 6'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('Step 6 of 6'), findsOneWidget);
    await tester.tap(find.text('Create'));
    await settle(tester, steps: 30);

    final overview = await container.read(repositoryProvider).overview();
    final created = overview.guests.where((g) => g.name == 'wiki').toList();
    expect(created, hasLength(1));
    expect(created.single.type, GuestType.lxc);
    expect(find.text('Container wiki created'), findsOneWidget);
    await closeProgressSheet(tester);
    await unmountApp(tester);
  });

  testWidgets('snapshot is created only after the task finished', (tester) async {
    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    container.read(routerProvider).go('${Routes.instance(100)}/snapshots');
    await settle(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Take snapshot'));
    await settle(tester, steps: 4);
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'before-upgrade');
    await tester.tap(find.widgetWithText(FilledButton, 'Take snapshot').last);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Snapshot before-upgrade created'), findsNothing);
    await settle(tester, steps: 20);
    expect(find.text('Snapshot before-upgrade created'), findsOneWidget);
    await closeProgressSheet(tester);
    expect(find.text('before-upgrade'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('configuration editor saves changed cores', (tester) async {
    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    final repo = container.read(repositoryProvider);
    final guest = (await repo.overview()).guestById(201)!;
    final before = (await repo.editableConfig(guest.ref)).resources.cores;

    container.read(routerProvider).go('${Routes.instance(201)}/config');
    await settle(tester);
    await tester.tap(find.byTooltip('Increase').first);
    await tester.pump();
    await tester.tap(find.text('Save changes'));
    await settle(tester);

    expect((await repo.editableConfig(guest.ref)).resources.cores, before + 1);
    expect(find.text('Configuration saved'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('delete needs the typed VMID and a stopped guest', (tester) async {
    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    await container.read(favoritesProvider.notifier).toggle(201);

    container.read(routerProvider).go(Routes.instance(201));
    await settle(tester);
    await tester.tap(find.byTooltip('Actions'));
    await settle(tester, steps: 4);
    await tester.scrollUntilVisible(find.text('Delete'), 100, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Delete'));
    await settle(tester, steps: 4);

    final button = find.widgetWithText(FilledButton, 'Delete permanently');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.enterText(find.byType(TextField).last, '201');
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    await tester.tap(button);
    await settle(tester, steps: 20);

    final overview = await container.read(repositoryProvider).overview();
    expect(overview.guestById(201), isNull);
    expect(container.read(favoritesProvider), isNot(contains(201)));
    await closeProgressSheet(tester);
    await unmountApp(tester);
  });

  testWidgets('power action chosen in the action sheet still runs after the sheet closed', (tester) async {
    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    container.read(routerProvider).go(Routes.instance(101));
    await settle(tester);

    await tester.tap(find.byTooltip('Actions'));
    await settle(tester, steps: 4);
    await tester.tap(find.text('Shut down').first);
    await settle(tester, steps: 4);
    await tester.tap(find.widgetWithText(FilledButton, 'Shut down'));
    await settle(tester, steps: 30);

    final overview = await container.read(repositoryProvider).overview();
    expect(overview.guestById(101)!.state, GuestState.stopped);
    await unmountApp(tester);
  });
}
