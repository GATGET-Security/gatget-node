import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/data/files/device_files.dart';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('dev.gatget.node/files');
  const device = PlatformDeviceFiles();
  final calls = <MethodCall>[];
  tearDown(() {
    calls.clear();
    messenger.setMockMethodCallHandler(channel, null);
  });

  void answer(Object? Function(MethodCall) handler) => messenger.setMockMethodCallHandler(channel, (c) async {
    calls.add(c);
    return handler(c);
  });

  test('reads in pieces from an offset and always closes', () async {
    final pieces = [
      Uint8List.fromList([1, 2]),
      Uint8List.fromList([3]),
      Uint8List(0),
    ];
    answer(
      (c) => switch (c.method) {
        'openRead' => 7,
        'read' => pieces.removeAt(0),
        _ => null,
      },
    );
    const file = DeviceFile(name: 'a', ref: 'content://a', size: 5);
    expect((await device.read(file, offset: 2).toList()).expand((c) => c), [1, 2, 3]);
    expect((calls.first.arguments as Map)['offset'], 2);
    expect(calls.last.method, 'close');
  });

  test('problems of the phone have their own names; cancelled pickers are none', () async {
    answer((c) => c.method == 'write' ? throw PlatformException(code: 'full') : (c.method == 'openWrite' ? 3 : null));
    expect(await device.pickFolder(), isNull);
    expect(await device.pickFiles(), isEmpty);
    final w = await device.write(const DevicePlace('content://b'));
    await expectLater(
      w.add(Uint8List(1)),
      throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', FileFailure.deviceFull)),
    );
  });

  test('without the platform side nothing breaks', () async {
    await device.keepAwake(enabled: true);
    await expectLater(device.pickFiles(), throwsA(isA<RemoteFsException>()));
  });
}
