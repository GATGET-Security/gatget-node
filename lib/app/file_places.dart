import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/files/files.dart';
import '../data/files/file_host.dart';
import 'container_files.dart';
import 'providers.dart';

/// Directories an administrator often needs. Offered on a host only after it
/// was seen that they are there.
const importantPlaces = [
  '/etc',
  '/etc/pve',
  '/var/log',
  '/opt',
  '/srv',
  '/home',
  '/mnt',
  '/var/lib/vz',
  '/var/lib/docker/volumes',
  // Synology, QNAP.
  '/volume1',
  '/share',
];

/// Which of [importantPlaces] a host has. Empty until there was a connection.
final filePlacesProvider = NotifierProvider.family<FilePlaces, List<String>, String>(FilePlaces.new);

class FilePlaces extends Notifier<List<String>> {
  FilePlaces(this.hostId);
  final String hostId;

  static String keyOf(String hostId) => 'files.places.$hostId';

  @override
  List<String> build() {
    try {
      final saved = jsonDecode(ref.read(keyValueStoreProvider).getString(keyOf(hostId)) ?? '[]') as List;
      return [
        for (final p in importantPlaces)
          if (saved.contains(p)) p,
      ];
    } on Object {
      return const [];
    }
  }

  /// Asks the host. Nobody waits for it, and a failure changes nothing.
  Future<void> look(RemoteFs fs) async {
    // A share has no directories everybody knows.
    if (!fs.traits.system) return;
    final found = <String>[];
    for (final path in importantPlaces) {
      try {
        if ((await fs.stat(path)).isDirectory) found.add(path);
      } on RemoteFsException catch (e) {
        if (e.kind == FileFailure.lost) return;
      } on Object {
        return;
      }
    }
    if (!ref.mounted) return;
    state = found;
    if (ref.read(fileHostsProvider).byId(hostId)?.demo ?? true) return;
    await ref.read(keyValueStoreProvider).setString(keyOf(hostId), jsonEncode(found));
  }

  /// The host is another system from now on.
  Future<void> forget() async {
    state = const [];
    await ref.read(keyValueStoreProvider).remove(keyOf(hostId));
  }
}
