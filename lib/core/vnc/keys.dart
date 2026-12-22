/// A key of a PC keyboard: its position (scancode set 1, extended keys with
/// 0x80) and the X11 name for servers that want that instead.
final class VncKey {
  const VncKey(this.scancode, this.keysym);
  final int scancode, keysym;

  @override
  bool operator ==(Object other) => other is VncKey && other.scancode == scancode && other.keysym == keysym;

  @override
  int get hashCode => Object.hash(scancode, keysym);

  static const escape = VncKey(0x01, 0xff1b);
  static const backspace = VncKey(0x0e, 0xff08);
  static const tab = VncKey(0x0f, 0xff09);
  static const enter = VncKey(0x1c, 0xff0d);
  static const control = VncKey(0x1d, 0xffe3);
  static const shift = VncKey(0x2a, 0xffe1);
  static const alt = VncKey(0x38, 0xffe9);
  static const altGr = VncKey(0xb8, 0xfe03);
  static const superKey = VncKey(0xdb, 0xffeb);
  static const home = VncKey(0xc7, 0xff50);
  static const up = VncKey(0xc8, 0xff52);
  static const pageUp = VncKey(0xc9, 0xff55);
  static const left = VncKey(0xcb, 0xff51);
  static const right = VncKey(0xcd, 0xff53);
  static const end = VncKey(0xcf, 0xff57);
  static const down = VncKey(0xd0, 0xff54);
  static const pageDown = VncKey(0xd1, 0xff56);
  static const insert = VncKey(0xd2, 0xff63);
  static const delete = VncKey(0xd3, 0xffff);

  /// F1 to F12.
  static VncKey function(int n) => VncKey(n <= 10 ? 0x3a + n : 0x4c + n, 0xffbd + n);

  /// The key of a connected keyboard, by its USB usage (page 7). The layout
  /// is up to the VM, as with a keyboard at the machine itself.
  static VncKey? ofUsb(int usage) {
    final code = usage - 0x70000;
    if (code < 4 || code > 0xe7) return null;
    final scan = code >= 0xe0 ? _usbModifiers[code - 0xe0] : (code - 4 < _usb.length ? _usb[code - 4] : 0);
    return scan == 0 ? null : VncKey(scan, _keysyms[scan] ?? 0);
  }

  /// With the X11 name of [char], for servers that go by that.
  VncKey named(String? char) {
    if (keysym != 0 || char == null || char.runes.length != 1) return this;
    final rune = char.runes.single;
    return rune < 0x20 || rune == 0x7f ? this : VncKey(scancode, _keysymOf(rune));
  }

  static int _keysymOf(int rune) => rune < 0x100 ? rune : 0x1000000 | rune;

  static const _usb = [
    // a to z
    0x1e, 0x30, 0x2e, 0x20, 0x12, 0x21, 0x22, 0x23, 0x17, 0x24, 0x25, 0x26, 0x32, //
    0x31, 0x18, 0x19, 0x10, 0x13, 0x1f, 0x14, 0x16, 0x2f, 0x11, 0x2d, 0x15, 0x2c, //
    // 1 to 0
    0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x08, 0x09, 0x0a, 0x0b, //
    // Enter, Escape, Backspace, Tab, Space, - = [ ] \ # ; ' ` , . /
    0x1c, 0x01, 0x0e, 0x0f, 0x39, 0x0c, 0x0d, 0x1a, 0x1b, 0x2b, 0x2b, 0x27, 0x28, 0x29, 0x33, 0x34, 0x35, //
    // Caps Lock, F1 to F12
    0x3a, 0x3b, 0x3c, 0x3d, 0x3e, 0x3f, 0x40, 0x41, 0x42, 0x43, 0x44, 0x57, 0x58, //
    // Print, Scroll Lock, Pause (a sequence, left out), Insert, Home, Page Up
    0xb7, 0x46, 0, 0xd2, 0xc7, 0xc9, //
    // Delete, End, Page Down, right, left, down, up
    0xd3, 0xcf, 0xd1, 0xcd, 0xcb, 0xd0, 0xc8, //
    // Num Lock, / * - + Enter, 1 to 9, 0, .
    0x45, 0xb5, 0x37, 0x4a, 0x4e, 0x9c, 0x4f, 0x50, 0x51, 0x4b, 0x4c, 0x4d, 0x47, 0x48, 0x49, 0x52, 0x53, //
    // the key next to the left Shift, menu
    0x56, 0xdd,
  ];
  static const _usbModifiers = [0x1d, 0x2a, 0x38, 0xdb, 0x9d, 0x36, 0xb8, 0xdc];

  /// For the keys without a character. The others go by position only.
  static const _keysyms = {
    0x01: 0xff1b, 0x0e: 0xff08, 0x0f: 0xff09, 0x1c: 0xff0d, 0x1d: 0xffe3, 0x2a: 0xffe1, 0x36: 0xffe2, //
    0x38: 0xffe9, 0x39: 0x20, 0xb8: 0xfe03, 0x9d: 0xffe4, 0xdb: 0xffeb, 0xdc: 0xffec, 0x9c: 0xff8d, //
    0xc7: 0xff50, 0xc8: 0xff52, 0xc9: 0xff55, 0xcb: 0xff51, 0xcd: 0xff53, 0xcf: 0xff57, 0xd0: 0xff54, //
    0xd1: 0xff56, 0xd2: 0xff63, 0xd3: 0xffff, //
  };
}

/// What to press for a character.
final class KeyStroke {
  const KeyStroke(this.key, {this.shift = false, this.altGr = false, this.dead = false});
  final VncKey key;
  final bool shift, altGr;

  /// Waits for the next letter; a space gives the character itself.
  final bool dead;
}

/// The keyboard layout that is set in the VM. A phone sends characters, but
/// a console wants keys, so the app has to know where they are.
enum VncLayout {
  us(
    '`1234567890-=qwertyuiop[]asdfghjkl;\'\\\u0000zxcvbnm,./',
    '~!@#\$%^&*()_+QWERTYUIOP{}ASDFGHJKL:"|\u0000ZXCVBNM<>?',
    {},
    '',
  ),
  de('^1234567890ß´qwertzuiopü+asdfghjklöä#<yxcvbnm,.-', '°!"§\$%&/()=?`QWERTZUIOPÜ*ASDFGHJKLÖÄ\'>YXCVBNM;:_', {
    '²': '2', '³': '3', '{': '7', '[': '8', ']': '9', '}': '0', '\\': 'ß', '@': 'q', '€': 'e', '~': '+', //
    '|': '<', 'µ': 'm', //
  }, '^´`'),
  fr('²&é"\'(-è_çà)=azertyuiop^\$qsdfghjklmù*<wxcvbn,;:!', '\u00001234567890°+AZERTYUIOP¨£QSDFGHJKLM%µ>WXCVBN?./§', {
    '~': 'é', '#': '"', '{': "'", '[': '(', '|': '-', '`': 'è', '\\': '_', '@': 'à', ']': ')', '}': '=', //
    '€': 'e', //
  }, '^¨');

  const VncLayout(this._plain, this._shift, this._altGr, this._dead);
  final String _plain, _shift, _dead;
  final Map<String, String> _altGr;

  static const _positions = [
    0x29, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x08, 0x09, 0x0a, 0x0b, 0x0c, 0x0d, //
    0x10, 0x11, 0x12, 0x13, 0x14, 0x15, 0x16, 0x17, 0x18, 0x19, 0x1a, 0x1b, //
    0x1e, 0x1f, 0x20, 0x21, 0x22, 0x23, 0x24, 0x25, 0x26, 0x27, 0x28, 0x2b, //
    0x56, 0x2c, 0x2d, 0x2e, 0x2f, 0x30, 0x31, 0x32, 0x33, 0x34, 0x35, //
  ];

  /// `null` if the layout has no key for [char].
  KeyStroke? strokeFor(String char) {
    if (char == '\n' || char == '\r') return const KeyStroke(VncKey.enter);
    if (char == '\t') return const KeyStroke(VncKey.tab);
    if (char == ' ') return const KeyStroke(VncKey(0x39, 0x20));
    if (char == '\u0000') return null;
    final rune = char.runes.first;
    VncKey at(int i) => VncKey(_positions[i], VncKey._keysymOf(rune));
    final dead = _dead.contains(char);
    if (_plain.indexOf(char) case final i when i >= 0) return KeyStroke(at(i), dead: dead);
    if (_shift.indexOf(char) case final i when i >= 0) return KeyStroke(at(i), shift: true, dead: dead);
    if (_altGr[char] case final base?) return KeyStroke(at(_plain.indexOf(base)), altGr: true);
    return null;
  }
}
