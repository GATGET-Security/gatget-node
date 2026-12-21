import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/validation.dart';
import '../../ui/widgets/choice_segments.dart';
import 'form_widgets.dart';
import 'provisioning_providers.dart';

/// Network settings shared by both wizards.
class NetDraft extends ChangeNotifier {
  NetDraft();

  /// Prefilled from an existing `netN` property string of a guest.
  factory NetDraft.fromProperty(String raw) {
    final p = parsePropertyString(raw);
    final d = NetDraft()
      ..bridge = p['bridge']
      ..firewall = p['firewall'] == '1'
      .._originalIp = p['ip']
      .._originalIp6 = p['ip6'];
    d.vlan.text = p['tag'] ?? '';
    switch (p['ip']) {
      case null || 'manual':
        d.ipv4 = Ipv4Mode.none;
      case 'dhcp':
        d.ipv4 = Ipv4Mode.dhcp;
      case final ip:
        d
          ..ipv4 = Ipv4Mode.static
          ..ipv4Cidr.text = ip
          ..gateway4.text = p['gw'] ?? '';
    }
    switch (p['ip6']) {
      case null || 'manual':
        d.ipv6 = Ipv6Mode.none;
      case 'auto':
        d.ipv6 = Ipv6Mode.auto;
      case 'dhcp':
        d.ipv6 = Ipv6Mode.dhcp;
      case final ip:
        d
          ..ipv6 = Ipv6Mode.static
          ..ipv6Cidr.text = ip
          ..gateway6.text = p['gw6'] ?? '';
    }
    return d;
  }

  String? _originalIp;
  String? _originalIp6;

  String? bridge;
  bool firewall = true;
  Ipv4Mode ipv4 = Ipv4Mode.dhcp;
  Ipv6Mode ipv6 = Ipv6Mode.auto;
  final vlan = TextEditingController();
  final ipv4Cidr = TextEditingController();
  final gateway4 = TextEditingController();
  final ipv6Cidr = TextEditingController();
  final gateway6 = TextEditingController();

  void update(void Function(NetDraft d) change) {
    change(this);
    notifyListeners();
  }

  int? get vlanTag => int.tryParse(vlan.text.trim());

  NetSpec toSpec() => NetSpec(
    bridge: bridge!,
    vlan: vlanTag,
    firewall: firewall,
    ipv4: ipv4,
    ipv4Cidr: ipv4Cidr.text.trim(),
    gateway4: gateway4.text.trim(),
    ipv6: ipv6,
    ipv6Cidr: ipv6Cidr.text.trim(),
    gateway6: gateway6.text.trim(),
  );

  /// Applies the draft to an existing property string, keeping the MAC
  /// address, NIC model and any option this form does not show.
  String applyTo(String raw, {required bool container}) {
    String? ip;
    String? gw;
    String? ip6;
    String? gw6;
    if (container) {
      // `manual` (configured inside the container) is kept when "off" is chosen.
      ip = switch (ipv4) {
        Ipv4Mode.dhcp => 'dhcp',
        Ipv4Mode.static => ipv4Cidr.text.trim(),
        Ipv4Mode.none => _originalIp == 'manual' ? null : '',
      };
      gw = ipv4 == Ipv4Mode.static ? gateway4.text.trim() : '';
      ip6 = switch (ipv6) {
        Ipv6Mode.auto => 'auto',
        Ipv6Mode.dhcp => 'dhcp',
        Ipv6Mode.static => ipv6Cidr.text.trim(),
        Ipv6Mode.none => _originalIp6 == 'manual' ? null : '',
      };
      gw6 = ipv6 == Ipv6Mode.static ? gateway6.text.trim() : '';
    }
    return editNetProperty(
      raw,
      bridge: bridge,
      vlan: vlanTag?.toString() ?? '',
      firewall: firewall,
      ip: ip,
      gw: gw,
      ip6: ip6,
      gw6: gw6,
    );
  }

  /// Human readable summary for the confirmation page.
  String describe(BuildContext context, {required bool container}) {
    final l = context.l10n;
    final parts = <String>[bridge ?? '–'];
    if (vlanTag != null) parts.add('VLAN $vlanTag');
    if (container) {
      parts.add(switch (ipv4) {
        Ipv4Mode.dhcp => 'IPv4 DHCP',
        Ipv4Mode.static => ipv4Cidr.text.trim(),
        Ipv4Mode.none => l.ipNone('IPv4'),
      });
      parts.add(switch (ipv6) {
        Ipv6Mode.auto => 'IPv6 SLAAC',
        Ipv6Mode.dhcp => 'IPv6 DHCP',
        Ipv6Mode.static => ipv6Cidr.text.trim(),
        Ipv6Mode.none => l.ipNone('IPv6'),
      });
    }
    if (firewall) parts.add(l.firewall);
    return parts.join(' · ');
  }

  @override
  void dispose() {
    for (final c in [vlan, ipv4Cidr, gateway4, ipv6Cidr, gateway6]) {
      c.dispose();
    }
    super.dispose();
  }
}

/// Bridge, VLAN, firewall and – for containers – IP configuration.
class NetworkStep extends ConsumerWidget {
  const NetworkStep({super.key, required this.node, required this.draft, required this.container});

  final String node;
  final NetDraft draft;
  final bool container;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final bridges = ref.watch(bridgesProvider(node));
    return ListenableBuilder(
      listenable: draft,
      builder: (context, _) {
        final list = bridges.value ?? const <NetworkBridge>[];
        if (draft.bridge == null && list.isNotEmpty) {
          // Default: the first active bridge (normally vmbr0).
          draft.bridge = (list.where((b) => b.active).firstOrNull ?? list.first).iface;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FormSection(
              title: l.bridgeLabel,
              children: [
                if (bridges.hasError)
                  FormNotice(text: l.loadFailed, warning: true)
                else if (bridges.isLoading && list.isEmpty)
                  const LinearProgressIndicator()
                else if (list.isEmpty)
                  FormNotice(text: l.noBridges, warning: true)
                else
                  PickerField(
                    label: l.bridgeLabel,
                    icon: LucideIcons.network,
                    value: draft.bridge,
                    helper: list.where((b) => b.iface == draft.bridge).firstOrNull?.comments,
                    onTap: () async {
                      final b = await showOptionSheet<NetworkBridge>(
                        context,
                        title: l.bridgeLabel,
                        options: list,
                        label: (b) => b.iface,
                        subtitle: (b) => [
                          if (b.comments != null && b.comments!.isNotEmpty) b.comments!,
                          if (b.cidr != null) b.cidr!,
                          if (b.vlanAware) l.vlanAware,
                          if (!b.active) l.inactive,
                        ].join(' · '),
                        selected: list.where((x) => x.iface == draft.bridge).firstOrNull,
                      );
                      if (b != null) draft.update((d) => d.bridge = b.iface);
                    },
                  ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: draft.vlan,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (v) => (v == null || v.trim().isEmpty) ? null : rangeValidator(context, 1, 4094)(v),
                  decoration: InputDecoration(labelText: l.vlanTag, helperText: l.vlanTagHint),
                ),
                SwitchRow(
                  title: l.firewall,
                  subtitle: l.firewallHint,
                  value: draft.firewall,
                  onChanged: (v) => draft.update((d) => d.firewall = v),
                ),
              ],
            ),
            if (container) ...[
              FormSection(
                title: 'IPv4',
                children: [
                  ChoiceSegments<Ipv4Mode>(
                    choices: [
                      const Choice(Ipv4Mode.dhcp, 'DHCP'),
                      Choice(Ipv4Mode.static, l.ipStatic),
                      Choice(Ipv4Mode.none, l.ipOff),
                    ],
                    selected: draft.ipv4,
                    onChanged: (v) => draft.update((d) => d.ipv4 = v),
                  ),
                  if (draft.ipv4 == Ipv4Mode.static) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: draft.ipv4Cidr,
                      // Numeric keypads lack "/" on many Android keyboards (e.g.
                      // Samsung); the URL layout offers digits, "." and "/".
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      enableSuggestions: false,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: validatorFor(context, validateCidr),
                      decoration: InputDecoration(labelText: l.ipAddressCidr, hintText: '192.168.1.50/24'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: draft.gateway4,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: validatorFor(context, validateIp),
                      decoration: InputDecoration(labelText: l.gatewayOptional, hintText: '192.168.1.1'),
                    ),
                  ],
                ],
              ),
              FormSection(
                title: 'IPv6',
                children: [
                  ChoiceSegments<Ipv6Mode>(
                    choices: [
                      const Choice(Ipv6Mode.auto, 'SLAAC'),
                      const Choice(Ipv6Mode.dhcp, 'DHCP'),
                      Choice(Ipv6Mode.static, l.ipStatic),
                      Choice(Ipv6Mode.none, l.ipOff),
                    ],
                    selected: draft.ipv6,
                    onChanged: (v) => draft.update((d) => d.ipv6 = v),
                  ),
                  if (draft.ipv6 == Ipv6Mode.static) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: draft.ipv6Cidr,
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      enableSuggestions: false,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: validatorFor(context, (v) => validateCidr(v, v6: true)),
                      decoration: InputDecoration(labelText: l.ipAddressCidr, hintText: 'fd00::50/64'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: draft.gateway6,
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      enableSuggestions: false,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: validatorFor(context, (v) => validateIp(v, v6: true)),
                      decoration: InputDecoration(labelText: l.gatewayOptional, hintText: 'fd00::1'),
                    ),
                  ],
                ],
              ),
            ] else
              FormNotice(text: l.vmNetworkHint),
          ],
        );
      },
    );
  }
}
