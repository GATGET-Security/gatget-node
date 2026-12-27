import 'dart:async';

import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/files/share_finder.dart';

/// Finds what a test put there, by the name of the system. Asks nobody.
final class FakeShareFinder implements ShareFinder {
  FakeShareFinder({this.near = true, Map<String, List<FoundShare>>? there}) : there = there ?? {};
  bool near;
  final Map<String, List<FoundShare>> there;

  /// Holds the answers back.
  Completer<void>? gate;
  final looked = <String, List<String>>{};

  @override
  Future<bool> isNear(String host) async => near;

  @override
  Future<List<FoundShare>> look(FileHostKind kind, String system, List<String> addresses) async {
    looked[system] = addresses;
    await gate?.future;
    return [
      for (final f in there[system] ?? const <FoundShare>[])
        if (f.kind == kind) f,
    ];
  }

  static FoundShare smb(String system, String host) =>
      FoundShare(system: system, kind: FileHostKind.smb, host: host, port: 445, product: 'SMB 3.1.1');

  static FoundShare cloud(String system, String host, {bool confirmed = true}) => FoundShare(
    system: system,
    kind: FileHostKind.webdav,
    host: host,
    port: 443,
    product: confirmed ? 'Nextcloud 31.0.2' : '',
    confirmed: confirmed,
  );
}
