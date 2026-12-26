import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/router.dart';

import '../helpers/layout.dart';
import '../helpers/standalone.dart';

void main() {
  for (final lang in ['de', 'en', 'es', 'fr', 'id', 'pt', 'ru', 'zh']) {
    for (final c in <LayoutConfig>[
      (size: const Size(320, 568), scale: 1.0, lang: lang),
      (size: const Size(360, 640), scale: 1.3, lang: lang),
    ]) {
      testWidgets('without Proxmox: ${c.label}', (tester) async {
        for (final empty in [true, false]) {
          await checkLayout(
            tester,
            c,
            prefs: standalonePrefs(
              lang: lang,
              hosts: empty ? const [] : const [webHost, mediaHost],
              shares: empty ? const [] : const [nasShare],
              updates: 1234,
            ),
            (w) async {
              for (final route in [
                Routes.dashboard,
                Routes.instances,
                Routes.maintenance,
                Routes.backups,
                Routes.terminal,
                Routes.files,
                Routes.storage,
                if (!empty) Routes.sshSystem('h1'),
                Routes.upgrades,
                Routes.docker,
                Routes.settings,
                Routes.vpn,
              ]) {
                await w.visit(route, '$route ${empty ? 'empty' : ''}');
              }
            },
          );
        }
      });
    }
  }
}
