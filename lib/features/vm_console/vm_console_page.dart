import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/remote_access.dart';
import '../../core/proxmox/proxmox.dart';
import '../../core/vnc/vnc.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/choice_sheet.dart';
import '../manage/confirm_sheet.dart';
import 'open_web_ui.dart';

/// Longest text that is typed from the clipboard.
const _maxPaste = 2000;

/// Longest text the keyboard may insert at once without a question.
const _maxWord = 20;

/// Screen, keyboard and mouse of a VM, over the verified connection of the
/// app and thus also through its VPN (docs/adr/0025).
class VmConsolePage extends ConsumerStatefulWidget {
  const VmConsolePage({super.key, required this.vm});
  final Guest vm;

  @override
  ConsumerState<VmConsolePage> createState() => _VmConsolePageState();
}

class _VmConsolePageState extends ConsumerState<VmConsolePage> {
  RfbClient? _console;
  Object? _error;
  ui.Image? _picture;
  bool _ended = false;
  int _attempt = 0;

  final _zoom = TransformationController();
  final _keyboard = FocusNode(debugLabel: 'VM keyboard');
  final _held = <PhysicalKeyboardKey, VncKey>{};
  late final AppLifecycleListener _lifecycle;

  /// Open while the app is out of sight: nobody needs pictures then.
  Completer<void>? _hidden;

  /// What the phone's keyboard edits. It always holds [_filler], so that
  /// deleting is noticed as well.
  static const _filler = '\u200b\u200b';
  final _typed = TextEditingController(text: _filler);

  /// Ctrl and Alt stay down for the next key.
  bool _ctrl = false, _alt = false;
  Offset? _drag;
  bool _dragging = false;

  late final OpenConsoles _open = ref.read(openConsolesProvider.notifier);
  late VncLayout _layout = switch (WidgetsBinding.instance.platformDispatcher.locale.languageCode) {
    'de' => VncLayout.de,
    'fr' => VncLayout.fr,
    _ => VncLayout.us,
  };

  @override
  void initState() {
    super.initState();
    final open = _open;
    scheduleMicrotask(open.opened);
    _lifecycle = AppLifecycleListener(
      // Their release would go elsewhere.
      onInactive: _releaseAll,
      onHide: () => _hidden ??= Completer<void>(),
      onShow: _shown,
    );
    unawaited(_connect());
  }

  @override
  void dispose() {
    _attempt++;
    _lifecycle.dispose();
    _shown();
    final open = _open;
    scheduleMicrotask(open.closed);
    unawaited(_console?.close());
    _picture?.dispose();
    _zoom.dispose();
    _keyboard.dispose();
    _typed.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final attempt = ++_attempt;
    unawaited(_console?.close());
    setState(() {
      _console = null;
      _error = null;
      _ended = false;
    });
    bool current() => mounted && attempt == _attempt;
    try {
      final console = await ref.read(repositoryProvider).vmConsole(widget.vm.ref)!;
      if (!current()) return unawaited(console.close());
      setState(() => _console = console);
      var first = true;
      while (current() && !console.closed) {
        await _hidden?.future;
        if (!current()) return;
        await console.nextFrame(changes: !first);
        first = false;
        if (!current()) return;
        await _paint(console, attempt);
        // About 20 pictures a second are plenty, and spare the battery.
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      if (current()) setState(() => _ended = true);
    } on Object catch (e) {
      if (current()) setState(() => _error = e);
    }
  }

  Future<void> _paint(RfbClient console, int attempt) async {
    final s = console.screen;
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(s.pixels, s.width, s.height, ui.PixelFormat.rgba8888, done.complete);
    final picture = await done.future;
    if (!mounted || attempt != _attempt) return picture.dispose();
    setState(() {
      _picture?.dispose();
      _picture = picture;
    });
  }

  void _shown() {
    _hidden?.complete();
    _hidden = null;
  }

  // --- Keyboard --------------------------------------------------------------

  void _key(VncKey k, {required bool down}) => _console?.key(scancode: k.scancode, keysym: k.keysym, down: down);

  void _press(VncKey k, {bool shift = false, bool altGr = false}) {
    final around = [if (_ctrl) VncKey.control, if (_alt) VncKey.alt, if (shift) VncKey.shift, if (altGr) VncKey.altGr];
    for (final m in around) {
      _key(m, down: true);
    }
    _key(k, down: true);
    _key(k, down: false);
    for (final m in around.reversed) {
      _key(m, down: false);
    }
    if (_ctrl || _alt) setState(() => _ctrl = _alt = false);
  }

  /// False if the layout has no such character.
  bool _type(String char) {
    final s = _layout.strokeFor(char);
    if (s == null) return false;
    _press(s.key, shift: s.shift, altGr: s.altGr);
    if (s.dead) _press(const VncKey(0x39, 0x20));
    return true;
  }

  void _onTyped(String text) {
    if (text == _filler) return;
    // The keyboard may still be composing; every change is typed at once.
    final common = text.startsWith(_filler) ? _filler.length : 0;
    if (common == 0 && text.length < _filler.length) {
      _press(VncKey.backspace);
    } else {
      var skipped = false;
      final added = text.substring(common).replaceAll('\u200b', '');
      // More than a word: the keyboard offered the clipboard.
      if (added.length > _maxWord) unawaited(_typeText(added));
      for (final c in added.length > _maxWord ? Characters.empty : added.characters) {
        if (!_type(c)) skipped = true;
      }
      if (skipped) context.showSnack(context.l10n.vncSkipped);
    }
    _typed.value = const TextEditingValue(
      text: _filler,
      selection: TextSelection.collapsed(offset: _filler.length),
    );
  }

  /// A connected keyboard: positions, down and up, as at the machine.
  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    final k = VncKey.ofUsb(e.physicalKey.usbHidUsage);
    // The keyboard on the screen also reports some keys; they come without
    // a place on a real one and are handled as text.
    if (k == null || e.deviceType != ui.KeyEventDeviceType.keyboard) return KeyEventResult.ignored;
    switch (e) {
      case KeyDownEvent() || KeyRepeatEvent():
        // Up has to name the same key as down, whatever Shift does meanwhile.
        final key = _held[e.physicalKey] ??= k.named(e.character ?? e.logicalKey.keyLabel.toLowerCase());
        _key(key, down: true);
      case KeyUpEvent():
        final key = _held.remove(e.physicalKey);
        if (key == null) return KeyEventResult.ignored;
        _key(key, down: false);
    }
    return KeyEventResult.handled;
  }

  void _releaseHeld() {
    for (final k in _held.values) {
      _key(k, down: false);
    }
    _held.clear();
  }

  void _releaseAll() {
    _releaseHeld();
    _endDrag();
  }

  void _toggleKeyboard() {
    if (_keyboard.hasFocus && MediaQuery.viewInsetsOf(context).bottom > 0) {
      _keyboard.unfocus();
    } else {
      _keyboard.requestFocus();
      unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.show'));
    }
  }

  Future<void> _paste() async {
    final l = context.l10n;
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    if (!mounted) return;
    if (text.isEmpty) return context.showSnack(l.vncPasteEmpty);
    await _typeText(text);
  }

  /// Types [text] after a look at exactly what will be typed.
  Future<void> _typeText(String text) async {
    final l = context.l10n;
    final all = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n').characters;
    if (all.length > _maxPaste) return context.showSnack(l.vncPasteTooLong(_maxPaste), error: true);
    final chars = <String>[], missing = <String>{};
    for (final c in all) {
      _layout.strokeFor(c) == null ? missing.add(_visible(c)) : chars.add(c);
    }
    final enters = chars.where((c) => c == '\n').length;
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.clipboardPaste,
      title: l.vncPasteTitle,
      body: chars.map((c) => c == '\n' ? '⏎\n' : (c == '\t' ? '⇥' : c)).join(),
      bullets: [
        if (enters > 0) l.vncPasteEnters(enters),
        if (missing.isNotEmpty) l.vncPasteMissing(missing.take(12).join('  ') + (missing.length > 12 ? ' …' : '')),
      ],
      confirmLabel: l.vncPasteDo,
    );
    if (!ok || !mounted) return;
    // Ctrl or Alt of the key row is not meant for the text.
    setState(() => _ctrl = _alt = false);
    final attempt = _attempt;
    for (final c in chars) {
      if (!mounted || attempt != _attempt) return;
      _type(c);
      // The VM reads its keyboard slowly and forgets what is too fast.
      await Future<void>.delayed(const Duration(milliseconds: 12));
    }
  }

  /// Characters without a glyph by their number.
  static String _visible(String c) => RegExp(r'^[\p{L}\p{N}\p{P}\p{S}]', unicode: true).hasMatch(c)
      ? c
      : 'U+${c.runes.first.toRadixString(16).toUpperCase().padLeft(4, '0')}';

  void _ctrlAltDel() {
    setState(() => _ctrl = _alt = true);
    _press(VncKey.delete);
  }

  Future<void> _chooseLayout() async {
    final l = context.l10n;
    final picked = await showChoiceSheet<VncLayout>(
      context,
      title: l.vncLayout,
      selected: _layout,
      options: [
        for (final v in VncLayout.values)
          (
            v,
            switch (v) {
              VncLayout.us => l.vncLayoutUs,
              VncLayout.de => l.vncLayoutDe,
              VncLayout.fr => l.vncLayoutFr,
            },
          ),
      ],
    );
    if (picked != null && mounted) setState(() => _layout = picked);
  }

  // --- Mouse -----------------------------------------------------------------

  void _click(Offset at, {int button = 1}) {
    final (x, y) = (at.dx.floor(), at.dy.floor());
    _console
      ?..pointer(x, y, buttons: 0)
      ..pointer(x, y, buttons: button)
      ..pointer(x, y, buttons: 0);
  }

  void _onLongPress(LongPressMoveUpdateDetails d) {
    if (!_dragging && d.offsetFromOrigin.distance < 12 / _zoom.value.getMaxScaleOnAxis()) return;
    if (!_dragging) {
      _dragging = true;
      _console?.pointer(_drag!.dx.floor(), _drag!.dy.floor(), buttons: 1);
    }
    _drag = d.localPosition;
    _console?.pointer(d.localPosition.dx.floor(), d.localPosition.dy.floor(), buttons: 1);
  }

  void _onLongPressEnd(LongPressEndDetails d) {
    if (_dragging) {
      _console?.pointer(d.localPosition.dx.floor(), d.localPosition.dy.floor(), buttons: 0);
    } else {
      _click(d.localPosition, button: 4);
    }
    _dragging = false;
  }

  /// The system took the finger over.
  void _endDrag() {
    if (_dragging) _console?.pointer(_drag!.dx.floor(), _drag!.dy.floor(), buttons: 0);
    _dragging = false;
  }

  // --- View --------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final live = _console != null && !_ended && _error == null;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.vm.name),
        actions: [
          IconButton(
            tooltip: l.vncKeyboard,
            icon: const Icon(LucideIcons.keyboard),
            onPressed: live ? _toggleKeyboard : null,
          ),
          PopupMenuButton<VoidCallback>(
            tooltip: l.more,
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (f) => f(),
            itemBuilder: (_) => [
              PopupMenuItem(value: _ctrlAltDel, enabled: live, child: Text(l.vncCtrlAltDel)),
              PopupMenuItem(value: () => unawaited(_paste()), enabled: live, child: Text(l.vncPaste)),
              PopupMenuItem(value: () => unawaited(_chooseLayout()), child: Text(l.vncLayout)),
              PopupMenuItem(value: () => unawaited(openWebUi(context, ref, widget.vm)), child: Text(l.openInBrowser)),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _body()),
            if (live) _KeyRow(ctrl: _ctrl, alt: _alt, onKey: _onRowKey, onCtrl: _toggleCtrl, onAlt: _toggleAlt),
          ],
        ),
      ),
    );
  }

  void _onRowKey(VncKey k) {
    Haptics.tap(ref);
    _press(k);
  }

  void _toggleCtrl() => setState(() => _ctrl = !_ctrl);
  void _toggleAlt() => setState(() => _alt = !_alt);

  Widget _body() {
    final l = context.l10n;
    final picture = _picture;
    if (_error case final error?) {
      return _Panel(
        child: ErrorPanel(error: error, onRetry: () => unawaited(_connect())),
      );
    }
    if (_ended) {
      return _Panel(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.vncEnded, textAlign: TextAlign.center, style: context.text.titleMedium),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => unawaited(_connect()),
                icon: const Icon(LucideIcons.refreshCw, size: 18),
                label: Text(l.terminalReconnect),
              ),
            ],
          ),
        ),
      );
    }
    if (_console == null || picture == null) {
      return _Panel(child: LoadingPanel(message: l.vncConnecting(widget.vm.name)));
    }
    final size = Size(picture.width.toDouble(), picture.height.toDouble());
    return Stack(
      children: [
        // Takes what the keyboard on the screen writes. Invisible, but laid
        // out: Android shows no keyboard for a field without a size.
        Positioned(
          left: 0,
          bottom: 0,
          width: 1,
          height: 1,
          child: ExcludeSemantics(
            child: Opacity(
              opacity: 0,
              child: Focus(
                onKeyEvent: _onKey,
                onFocusChange: (has) => has ? null : _releaseHeld(),
                child: TextField(
                  controller: _typed,
                  focusNode: _keyboard,
                  autofocus: true,
                  showCursor: false,
                  enableInteractiveSelection: false,
                  autocorrect: false,
                  enableSuggestions: false,
                  enableIMEPersonalizedLearning: false,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.send,
                  textCapitalization: TextCapitalization.none,
                  onChanged: _onTyped,
                  // A mouse click on the picture must not end the typing.
                  onTapOutside: (_) {},
                  // Enter must not close the keyboard.
                  onEditingComplete: () => _press(VncKey.enter),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: InteractiveViewer(
            transformationController: _zoom,
            maxScale: 8,
            child: Center(
              child: FittedBox(
                child: Semantics(
                  label: l.vncScreen(widget.vm.name),
                  hint: l.vncHelp,
                  image: true,
                  child: Listener(
                    onPointerCancel: (_) => _endDrag(),
                    child: GestureDetector(
                      onTapUp: (d) => _click(d.localPosition),
                      onLongPressStart: (d) {
                        Haptics.tap(ref);
                        _drag = d.localPosition;
                      },
                      onLongPressMoveUpdate: _onLongPress,
                      onLongPressEnd: _onLongPressEnd,
                      child: CustomPaint(size: size, painter: _Picture(picture)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.theme.scaffoldBackgroundColor,
    child: Center(child: SingleChildScrollView(child: child)),
  );
}

class _Picture extends CustomPainter {
  const _Picture(this.image);
  final ui.Image image;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawImage(image, Offset.zero, Paint()..filterQuality = FilterQuality.medium);

  @override
  bool shouldRepaint(_Picture old) => !identical(old.image, image);
}

/// The keys a phone does not have.
class _KeyRow extends StatelessWidget {
  const _KeyRow({
    required this.ctrl,
    required this.alt,
    required this.onKey,
    required this.onCtrl,
    required this.onAlt,
  });

  final bool ctrl, alt;
  final ValueChanged<VncKey> onKey;
  final VoidCallback onCtrl, onAlt;

  @override
  Widget build(BuildContext context) {
    Widget key(String label, VoidCallback onTap, {bool on = false, IconData? icon}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
      child: Material(
        color: on ? context.theme.colorScheme.primary : context.theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 46, minHeight: 42),
            child: Center(
              widthFactor: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: icon != null
                    ? Icon(icon, size: 18, semanticLabel: label)
                    : Text(
                        label,
                        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: on ? context.theme.colorScheme.onPrimary : null,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
    return Material(
      color: context.theme.scaffoldBackgroundColor,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            key('Esc', () => onKey(VncKey.escape)),
            key('Tab', () => onKey(VncKey.tab)),
            key('Ctrl', onCtrl, on: ctrl),
            key('Alt', onAlt, on: alt),
            key('Up', () => onKey(VncKey.up), icon: LucideIcons.arrowUp),
            key('Down', () => onKey(VncKey.down), icon: LucideIcons.arrowDown),
            key('Left', () => onKey(VncKey.left), icon: LucideIcons.arrowLeft),
            key('Right', () => onKey(VncKey.right), icon: LucideIcons.arrowRight),
            key('Enter', () => onKey(VncKey.enter), icon: LucideIcons.cornerDownLeft),
            key('Win', () => onKey(VncKey.superKey)),
            key('Del', () => onKey(VncKey.delete)),
            key('Home', () => onKey(VncKey.home)),
            key('End', () => onKey(VncKey.end)),
            key('PgUp', () => onKey(VncKey.pageUp)),
            key('PgDn', () => onKey(VncKey.pageDown)),
            for (var i = 1; i <= 12; i++) key('F$i', () => onKey(VncKey.function(i))),
          ],
        ),
      ),
    );
  }
}
