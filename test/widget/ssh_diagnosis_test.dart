import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/file_home.dart';
import 'package:gatget_node/app/file_links.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/terminal/ssh_diagnosis_page.dart';
import 'package:gatget_node/features/terminal/ssh_host_page.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/files_app.dart';
import '../helpers/test_app.dart';
import 'backup_flows_test.dart' show settle;

void main() {
  testWidgets('nobody at the saved address: the one Proxmox reports can take its place', (tester) async {
    // A port of this machine nobody listens on.
    final port = (await tester.runAsync(() async {
      final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = s.port;
      await s.close();
      return port;
    }))!;
    final host = SshHost(
      id: 'ha',
      name: 'Home Assistant',
      host: '127.0.0.1',
      port: port,
      username: 'root',
      hostKeyFingerprint: 'SHA256:old',
      hostKeyType: 'ssh-ed25519',
    );
    final t = await realFilesApp(tester, hosts: [host]);
    final systems = t.app.listen(knownSystemsProvider('home'), (_, _) {});
    await settle(tester);
    final vm = systems.read().firstWhere((s) => s.target.vmid == 200).target;
    systems.close();
    await t.app.read(fileLinksProvider).assign('home', vm, (state: LinkState.confirmed, host: host, marks: const {}));
    unawaited(openSshDiagnosis(tester.element(find.byType(Scaffold).first), host));
    await settle(tester);
    for (var i = 0; i < 20 && find.text('Home Assistant has another address').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settle(tester);
    }
    expect(find.text('Home Assistant has another address'), findsOneWidget);
    await tester.tap(find.textContaining('Use 192.').first);
    await settle(tester);
    // Only a proposal: nothing is saved before the user does it.
    expect(find.byType(SshHostPage), findsOneWidget);
    expect(t.app.read(sshHostsProvider).byId('ha')!.host, '127.0.0.1');
    // Saving would look at that address at once, so the test ends here.
    expect(find.widgetWithText(TextFormField, '192.168.178.20'), findsOneWidget);
    await unmountApp(tester);
  });
}
