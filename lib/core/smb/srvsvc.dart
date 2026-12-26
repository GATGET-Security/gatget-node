import 'dart:typed_data';

import 'bytes.dart';
import 'smb_exception.dart';

final class SmbShare {
  const SmbShare(this.name, this.type, [this.comment = '']);
  final String name;

  /// As the server sent it: kind in the low bits, two marks in the high ones.
  final int type;
  final String comment;

  /// A folder for people: no printer, no pipe, nothing for administrators.
  /// By an old custom a `$` at the end hides a share.
  bool get isFolder => type & 0x0fffffff == 0 && type & 0x80000000 == 0 && !name.endsWith(r'$');
}

/// The one question to a server's list of shares (MS-SRVS NetrShareEnum),
/// in DCE/RPC (C706) as it goes through the pipe `srvsvc`.
abstract final class Srvsvc {
  static const _interface = [
    ...[0xc8, 0x4f, 0x32, 0x4b, 0x70, 0x16, 0xd3, 0x01, 0x12, 0x78, 0x5a, 0x47, 0xbf, 0x6e, 0xe1, 0x88],
    ...[3, 0, 0, 0],
  ];
  static const _ndr = [
    ...[0x04, 0x5d, 0x88, 0x8a, 0xeb, 0x1c, 0xc9, 0x11, 0x9f, 0xe8, 0x08, 0x00, 0x2b, 0x10, 0x48, 0x60],
    ...[2, 0, 0, 0],
  ];

  /// Shares in one list; no server has nearly as many.
  static const maxShares = 10000;

  static Uint8List _packet(int type, int call, Uint8List content) =>
      (ByteWriter()
            ..add([5, 0, type, 3, 0x10, 0, 0, 0])
            ..u16(16 + content.length)
            ..u16(0)
            ..u32(call)
            ..add(content))
          .take();

  static Uint8List bind() => _packet(
    11,
    1,
    (ByteWriter()
          ..u16(4280)
          ..u16(4280)
          ..u32(0)
          ..u32(1)
          ..u16(0)
          ..u16(1)
          ..add(_interface)
          ..add(_ndr))
        .take(),
  );

  static Uint8List ask(String server) {
    final name = encodeUtf16('\\\\$server\u0000');
    final w = ByteWriter()
      ..u32(0x20000)
      ..u32(name.length ~/ 2)
      ..u32(0)
      ..u32(name.length ~/ 2)
      ..add(name)
      ..align(4)
      // Level 1: name, kind and comment.
      ..u32(1)
      ..u32(1)
      ..u32(0x20004)
      ..u32(0)
      ..u32(0)
      ..u32(0xffffffff)
      ..u32(0);
    final stub = w.take();
    return _packet(
      0,
      2,
      (ByteWriter()
            ..u32(stub.length)
            ..u16(0)
            ..u16(15)
            ..add(stub))
          .take(),
    );
  }

  /// Length of the packet that begins with [start], which has 16 bytes.
  static int lengthOf(Uint8List start) {
    final r = ByteReader(start);
    if (r.u8(0) != 5 || r.u8(4) != 0x10 || r.u16(8) < 24) throw const SmbException.protocol('RPC');
    return r.u16(8);
  }

  static bool isLast(Uint8List packet) => packet[3] & 2 != 0;

  static void checkBound(Uint8List packet) {
    final r = ByteReader(packet);
    // The result comes after a name of any length.
    final at = 26 + r.u16(24) + 3 & ~3;
    if (r.u8(2) != 12 || r.u8(at) < 1 || r.u16(at + 4) != 0) {
      throw const SmbException(SmbFailure.unsupported, detail: 'list of shares');
    }
  }

  /// The part of an answer in [packet].
  static Uint8List content(Uint8List packet) {
    final r = ByteReader(packet);
    if (r.u8(2) == 3) {
      final fault = r.u32(24);
      throw SmbException(
        fault == 5 ? SmbFailure.accessDenied : SmbFailure.unsupported,
        detail: 'list of shares, 0x${fault.toRadixString(16)}',
      );
    }
    if (r.u8(2) != 2 || r.u16(10) != 0) throw const SmbException.protocol('RPC');
    return r.slice(24, r.length - 24);
  }

  static List<SmbShare> shares(Uint8List stub) {
    final r = ByteReader(stub);
    final result = r.u32(stub.length - 4);
    if (result != 0) {
      throw SmbException(
        result == 5 ? SmbFailure.accessDenied : SmbFailure.refused,
        detail: 'list of shares, error $result',
      );
    }
    if (r.u32(0) != 1 || r.u32(4) != 1) throw const SmbException.protocol('list of shares');
    if (r.u32(8) == 0 || r.u32(12) == 0 || r.u32(16) == 0) return const [];
    final count = r.u32(12);
    if (count > maxShares || r.u32(20) != count) throw const SmbException.protocol('list of shares');
    // First all fixed parts, then all texts in the same order.
    var at = 24 + 12 * count;
    String? text(int pointer) {
      if (r.u32(pointer) == 0) return null;
      final used = r.u32(at + 8);
      if (used > 0x10000 || r.u32(at + 4) != 0) throw const SmbException.protocol('list of shares');
      final s = r.text(at + 12, 2 * used);
      at += 12 + 2 * used + 3 & ~3;
      final end = s.indexOf('\u0000');
      return end < 0 ? s : s.substring(0, end);
    }

    return [
      for (var i = 0; i < count; i++) SmbShare(text(24 + 12 * i) ?? '', r.u32(28 + 12 * i), text(32 + 12 * i) ?? ''),
    ];
  }
}
