import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/data/settings/app_settings.dart';
import 'package:gatget_node/features/vpn/vpn_editor_page.dart';
import 'package:gatget_node/features/vpn/vpn_import.dart';
import 'package:gatget_node/features/vpn/vpn_page.dart';
import 'package:gatget_node/ui/widgets/add_button.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_vpn.dart';
import '../helpers/layout.dart';
import '../helpers/vpn_app.dart';

void main() {
  for (final lang in AppSettings.supportedLanguages) {
    for (final (size, scale) in [(const Size(320, 568), 1.3), (const Size(393, 852), 1.0)]) {
      final config = (size: size, scale: scale, lang: lang);
      testWidgets('no overflow in VPN: ${config.label}', (tester) async {
        final phone = FakeVpn()..goMobile();
        final import = sampleConfig(allowed: '0.0.0.0/0');
        final vpn = sampleProfile(sampleConfig(), servers: {'s1', 's2'});
        await checkLayout(
          tester,
          config,
          prefs: vpnPrefs(lang: lang, profiles: [vpn]),
          connector: vpnConnector(phone),
          overrides: vpnOverrides(phone),
          (w) async {
            await storeSecrets(w.app, vpn: (vpn, import));
            w.app.read(sessionProvider.notifier).reconnect().ignore();
            await settle(tester, 4);
            await w.visit(Routes.dashboard, 'dashboard with VPN');
            await w.visit(Routes.vpn, 'VPN list');
            await tester.tap(find.byType(AddButton));
            await w.scrollThrough('VPN sources');
            await w.closePushed();
            await w.visit(Routes.vpnProfile('vpn1'), 'VPN profile');
            await w.closePushed();
            await w.visit(Routes.vpn, 'VPN list');
            final context = tester.element(find.byType(VpnPage));
            final nav = Navigator.of(context);
            for (final (name, page) in [
              ('VPN import', VpnImportPage(import: import)),
              ('VPN editor', VpnEditorPage(profile: vpn)),
            ]) {
              final route = MaterialPageRoute<void>(builder: (_) => page);
              nav.push(route).ignore();
              await w.scrollThrough(name);
              nav.removeRoute(route);
              await w.settle();
            }
            showRouterGuide(context).ignore();
            await w.scrollThrough('router guide');
            nav.pop();
            await w.settle();
            phone.startOther();
            await settle(tester, 4);
            await w.visit(Routes.dashboard, 'dashboard, other VPN');
          },
        );
      });
    }
  }
}
