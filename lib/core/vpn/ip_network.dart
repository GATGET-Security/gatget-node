import 'dart:io';
import 'dart:typed_data';

/// An address with a prefix length: a network (`192.168.178.0/24`), or the
/// address of an interface inside one (`192.168.178.202/24`).
final class IpNetwork {
  IpNetwork(this.address, this.prefix)
    : assert(prefix >= 0 && prefix <= address.rawAddress.length * 8, 'prefix out of range');

  final InternetAddress address;
  final int prefix;

  /// `10.0.0.0/8`, `fd00::1/64`, or a single address. `null` when it is
  /// none of them; host names and scoped addresses are not accepted.
  static IpNetwork? tryParse(String input) {
    final s = input.trim();
    final slash = s.indexOf('/');
    final address = parseIp(slash < 0 ? s : s.substring(0, slash));
    if (address == null) return null;
    final max = address.rawAddress.length * 8;
    if (slash < 0) return IpNetwork(address, max);
    final digits = s.substring(slash + 1);
    if (!RegExp(r'^\d{1,3}$').hasMatch(digits)) return null;
    final prefix = int.parse(digits);
    return prefix > max ? null : IpNetwork(address, prefix);
  }

  bool get isIPv6 => address.type == InternetAddressType.IPv6;
  int get maxPrefix => address.rawAddress.length * 8;
  bool get isSingleAddress => prefix == maxPrefix;

  /// The network this belongs to, without host bits. Android refuses routes
  /// that have some.
  IpNetwork get network {
    final raw = Uint8List.fromList(address.rawAddress);
    for (var bit = prefix; bit < maxPrefix; bit++) {
      raw[bit ~/ 8] &= ~(0x80 >> (bit % 8));
    }
    return IpNetwork(InternetAddress.fromRawAddress(raw), prefix);
  }

  bool contains(InternetAddress other) {
    if (other.type != address.type) return false;
    final a = address.rawAddress, b = other.rawAddress;
    for (var bit = 0; bit < prefix; bit++) {
      final mask = 0x80 >> (bit % 8);
      if ((a[bit ~/ 8] & mask) != (b[bit ~/ 8] & mask)) return false;
    }
    return true;
  }

  /// Whether this covers (nearly) the whole internet: a default route, or
  /// one of the large pieces it is sometimes split into.
  bool get isInternet => isIPv6 ? prefix < 7 : prefix < 8;

  @override
  String toString() => '${address.address}/$prefix';

  @override
  bool operator ==(Object other) => other is IpNetwork && other.prefix == prefix && other.address == address;

  @override
  int get hashCode => Object.hash(address, prefix);
}

/// Parses an address without a scope (`fe80::1%wlan0` is refused).
InternetAddress? parseIp(String s) {
  final t = s.trim();
  // Dart would take anything after a NUL character.
  if (!RegExp(r'^[0-9A-Fa-f:.]+$').hasMatch(t)) return null;
  return InternetAddress.tryParse(t);
}

/// Whether [a] can only be reached inside a private network.
bool isPrivateIp(InternetAddress a) {
  final r = a.rawAddress;
  if (a.type == InternetAddressType.IPv6) {
    // Mapped IPv4, unique local and link local.
    if (r.take(10).every((b) => b == 0) && r[10] == 0xff && r[11] == 0xff) {
      return isPrivateIp(InternetAddress.fromRawAddress(Uint8List.fromList(r.sublist(12))));
    }
    return (r[0] & 0xfe) == 0xfc || (r[0] == 0xfe && (r[1] & 0xc0) == 0x80);
  }
  return r[0] == 10 ||
      (r[0] == 172 && r[1] >= 16 && r[1] <= 31) ||
      (r[0] == 192 && r[1] == 168) ||
      (r[0] == 169 && r[1] == 254) ||
      // Carrier-grade NAT; also used by mesh VPNs.
      (r[0] == 100 && r[1] >= 64 && r[1] <= 127);
}

/// Whether [host] is an address or name of a home network. A guess for the
/// wording of a status, never a reason to trust anything.
bool looksLocal(String host) {
  final ip = parseIp(host);
  if (ip != null) return isPrivateIp(ip) || ip.isLoopback;
  final h = host.toLowerCase();
  return !h.contains('.') ||
      const ['.local', '.lan', '.home', '.box', '.internal', '.home.arpa', '.intranet', '.localdomain'].any(h.endsWith);
}
