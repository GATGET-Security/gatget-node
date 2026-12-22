import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/remote_access.dart';
import '../core/vpn/vpn.dart';
import '../data/vpn/vpn_platform.dart';
import '../l10n/generated/app_localizations.dart';
import 'widgets/status.dart';

/// Short status of the way to the server; `null` when there is none to show.
({String label, PillTone tone, IconData icon})? pathStatus(AppLocalizations l, ServerPath path) => switch (path) {
  ServerPath.none => null,
  ServerPath.checking => (label: l.sessionConnecting, tone: PillTone.neutral, icon: LucideIcons.radar),
  ServerPath.local => (label: l.vpnStLocal, tone: PillTone.success, icon: LucideIcons.house),
  ServerPath.direct => (label: l.vpnStDirect, tone: PillTone.success, icon: LucideIcons.globe),
  ServerPath.starting => (label: l.vpnStStarting, tone: PillTone.info, icon: LucideIcons.shieldEllipsis),
  ServerPath.tunnel => (label: l.vpnStTunnel, tone: PillTone.success, icon: LucideIcons.shieldCheck),
  ServerPath.otherVpn => (label: l.vpnStOther, tone: PillTone.success, icon: LucideIcons.shield),
  ServerPath.blocked => (label: l.vpnStBlocked, tone: PillTone.warning, icon: LucideIcons.shieldAlert),
  ServerPath.unreachable => (label: l.vpnStUnreachable, tone: PillTone.danger, icon: LucideIcons.wifiOff),
};

/// Why the server is not reached, and what helps.
({String title, String hint}) describePathProblem(AppLocalizations l, PathProblem? problem) => switch (problem) {
  null => (title: l.vpnPrUnreachable, hint: l.vpnPrUnreachableHint),
  PathProblem.offline => (title: l.vpnPrOffline, hint: l.vpnPrOfflineHint),
  PathProblem.otherVpn => (title: l.vpnPrOther, hint: l.vpnPrOtherHint),
  PathProblem.otherVpnOnly => (title: l.vpnPrOther, hint: l.vpnPrOtherPlainHint),
  PathProblem.displaced => (title: l.vpnPrDisplaced, hint: l.vpnPrOtherHint),
  PathProblem.consent => (title: l.vpnPrConsent, hint: l.vpnPrConsentHint),
  PathProblem.paused => (title: l.vpnPrPaused, hint: l.vpnPrPausedHint),
  PathProblem.autoOff => (title: l.vpnPrAutoOff, hint: l.vpnPrAutoOffHint),
  PathProblem.keysMissing => (title: l.vpnPrKeys, hint: l.vpnPrKeysHint),
  PathProblem.config => (title: l.vpnPrConfig, hint: l.vpnPrConfigHint),
  PathProblem.dns => (title: l.vpnPrDns, hint: l.vpnPrDnsHint),
  PathProblem.service => (title: l.vpnPrService, hint: l.vpnPrServiceHint),
  PathProblem.handshake => (title: l.vpnPrHandshake, hint: l.vpnPrHandshakeHint),
  PathProblem.behindTunnel => (title: l.vpnPrBehind, hint: l.vpnPrBehindHint),
  PathProblem.foreign || PathProblem.foreignBehindTunnel => (title: l.vpnPrForeign, hint: l.vpnPrForeignHint),
};

String wgErrorText(AppLocalizations l, WgError error) => switch (error) {
  WgError.notAConfig => l.vpnErNotConfig,
  WgError.tooLarge => l.vpnErTooLarge,
  WgError.syntax => l.vpnErSyntax,
  WgError.privateKey => l.vpnErPrivateKey,
  WgError.publicKey => l.vpnErPublicKey,
  WgError.presharedKey => l.vpnErPsk,
  WgError.address => l.vpnErAddress,
  WgError.dns => l.vpnErDns,
  WgError.endpoint => l.vpnErEndpoint,
  WgError.allowedIps => l.vpnErAllowedIps,
  WgError.port || WgError.mtu || WgError.keepalive => l.vpnErNumber,
  WgError.noPeer => l.vpnErNoPeer,
  WgError.duplicatePeer => l.vpnErDuplicate,
  WgError.ownKeyAsPeer => l.vpnErOwnKey,
};

/// Any problem while importing. Never quotes the input: it contains keys.
String importErrorText(AppLocalizations l, Object error) => switch (error) {
  WgConfigException(:final error, line: final int line) => l.vpnErLine(wgErrorText(l, error), line),
  WgConfigException(:final error) => wgErrorText(l, error),
  WgArchiveException(error: WgArchiveError.damaged) => l.vpnErDamaged,
  WgArchiveException(error: WgArchiveError.unsupported) => l.vpnErUnsupported,
  WgArchiveException(error: WgArchiveError.tooLarge) => l.vpnErTooLarge,
  WgArchiveException(error: WgArchiveError.empty) => l.vpnErEmpty,
  VpnInputException(error: VpnInputError.noCamera) => l.vpnErNoCamera,
  VpnInputException(error: VpnInputError.denied) => l.vpnErCameraDenied,
  _ => l.vpnErUnreadable,
};
