import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';

void main() {
  group('LxcConsoleSettings', () {
    test('uses the Proxmox defaults for missing keys', () {
      final s = LxcConsoleSettings.fromConfig({'hostname': 'fileserver'});
      expect(s.mode, LxcConsoleMode.tty);
      expect(s.consoleDevice, isTrue);
      expect(s.ttyCount, 2);
    });

    test('reads cmode, console and tty leniently', () {
      final s = LxcConsoleSettings.fromConfig({'cmode': 'shell', 'console': '0', 'tty': '4'});
      expect(s.mode, LxcConsoleMode.shell);
      expect(s.consoleDevice, isFalse);
      expect(s.ttyCount, 4);
      expect(LxcConsoleSettings.fromConfig({'cmode': 'console'}).mode, LxcConsoleMode.console);
      expect(LxcConsoleSettings.fromConfig({'cmode': 'bogus'}).mode, LxcConsoleMode.tty);
    });
  });

  group('quietConsoleCauses', () {
    test('an unconfirmed session points to the connection only', () {
      expect(quietConsoleCauses(confirmed: false, settings: const LxcConsoleSettings()), [
        QuietConsoleCause.notConfirmed,
      ]);
    });

    test('default tty mode: login prompt first, missing getty second', () {
      expect(quietConsoleCauses(confirmed: true, settings: const LxcConsoleSettings()), [
        QuietConsoleCause.loginPromptNeedsEnter,
        QuietConsoleCause.needsTtyGetty,
      ]);
    });

    test('server-side misconfigurations are named', () {
      expect(quietConsoleCauses(confirmed: true, settings: const LxcConsoleSettings(ttyCount: 0)), [
        QuietConsoleCause.noTty,
      ]);
      expect(
        quietConsoleCauses(
          confirmed: true,
          settings: const LxcConsoleSettings(mode: LxcConsoleMode.console, consoleDevice: false),
        ),
        [QuietConsoleCause.consoleDeviceOff],
      );
      expect(quietConsoleCauses(confirmed: true, settings: const LxcConsoleSettings(mode: LxcConsoleMode.shell)), [
        QuietConsoleCause.shellSilent,
      ]);
    });

    test('unknown settings still suggest Enter', () {
      expect(quietConsoleCauses(confirmed: true), [QuietConsoleCause.loginPromptNeedsEnter]);
    });
  });

  group('hasVisibleText', () {
    test('ignores escape sequences, control characters and whitespace', () {
      expect(hasVisibleText(''), isFalse);
      expect(hasVisibleText('\r\n  \t'), isFalse);
      expect(hasVisibleText('\x1b[?1h\x1b=\x1b[H\x1b[2J'), isFalse);
      expect(hasVisibleText('\x1b]0;title\x07'), isFalse);
      expect(hasVisibleText('\x1b[1;32m\x1b[0m'), isFalse);
      expect(hasVisibleText('\x1b7\x1b(B\x1b8\x1b>'), isFalse);
    });

    test('finds real output', () {
      expect(hasVisibleText('login: '), isTrue);
      expect(hasVisibleText('\x1b[1;32mroot@ct\x1b[0m# '), isTrue);
      expect(hasVisibleText('ü'), isTrue);
    });
  });
}
