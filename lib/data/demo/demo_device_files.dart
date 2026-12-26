import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import '../files/device_files.dart';
import 'demo_files.dart';

/// The phone's side of the demo: two sample files to upload, and downloads
/// that lead nowhere. The demo neither reads nor writes real files.
final class DemoDeviceFiles implements DeviceFiles {
  const DemoDeviceFiles();

  static final _yaml = Uint8List.fromList(
    utf8.encode('services:\n  whoami:\n    image: traefik/whoami:latest\n    restart: unless-stopped\n'),
  );
  static const _photo = 48 * 1024 * 1024;

  @override
  Future<List<DeviceFile>> pickFiles() async => [
    DeviceFile(name: 'whoami.yaml', ref: 'demo:yaml', size: _yaml.length),
    const DeviceFile(name: 'rack-video.mp4', ref: 'demo:video', size: _photo),
  ];

  @override
  Future<DevicePlace?> pickFolder() async => const DevicePlace('demo:folder', tree: 'demo:folder');

  @override
  Future<DevicePlace?> pickDestination(String name) async => const DevicePlace('demo:file');

  @override
  Future<DevicePlace> createFile(DevicePlace folder, String name) async => const DevicePlace('demo:file');

  @override
  Future<DevicePlace> createFolder(DevicePlace folder, String name) async => folder;

  @override
  Stream<Uint8List> read(DeviceFile file, {int offset = 0}) async* {
    if (file.ref == 'demo:yaml') {
      yield Uint8List.sublistView(_yaml, offset);
      return;
    }
    const length = 128 * 1024;
    for (var at = offset; at < _photo; at += length) {
      yield DemoFiles.filler(at, min(length, _photo - at));
    }
  }

  @override
  Future<DeviceWriter> write(DevicePlace file, {int offset = 0}) async => const _Nowhere();

  @override
  Future<int?> size(DevicePlace file) async => null;

  @override
  Future<String?> digest(DevicePlace file) async => null;

  @override
  Future<bool> keep(String ref, {bool write = false}) async => false;

  @override
  Future<void> release(String ref) async {}

  @override
  Future<void> delete(DevicePlace file, {bool onlyEmpty = false}) async {}

  @override
  Future<int?> modified(DeviceFile file) async => null;

  @override
  Future<void> keepAwake({required bool enabled}) async {}
}

final class _Nowhere implements DeviceWriter {
  const _Nowhere();

  @override
  Future<void> add(Uint8List chunk) async {}

  @override
  Future<void> close() async {}
}
