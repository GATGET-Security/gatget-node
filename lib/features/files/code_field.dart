import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/files/files.dart';
import '../../ui/context_ext.dart';

/// On the dark background of the terminal, in both themes.
Color syntaxColor(SyntaxKind kind) => switch (kind) {
  SyntaxKind.comment => const Color(0xFF8B9BAD),
  SyntaxKind.key => const Color(0xFF7DBBFF),
  SyntaxKind.string => const Color(0xFF7EE2A0),
  SyntaxKind.number => const Color(0xFFFFCF6E),
  SyntaxKind.keyword => const Color(0xFFDDB2F5),
  SyntaxKind.section => const Color(0xFF86E6EC),
  SyntaxKind.variable => const Color(0xFFFFB38A),
  SyntaxKind.tag => const Color(0xFF7DBBFF),
};

/// Text with colors for what it is, and marks for what was searched.
class CodeController extends TextEditingController {
  Syntax? _syntax;
  List<TextRange> _matches = const [];
  int _current = -1;

  /// Above this, typing would become slow. Then the text stays plain.
  static const maxColored = 96 * 1024;

  String? _coloredText;
  List<SyntaxSpan> _colored = const [];

  Syntax? get syntax => _syntax;
  set syntax(Syntax? value) {
    if (value == _syntax) return;
    _syntax = value;
    _coloredText = null;
    notifyListeners();
  }

  void mark(List<TextRange> matches, int current) {
    if (matches.isEmpty && _matches.isEmpty) return;
    _matches = matches;
    _current = current;
    notifyListeners();
  }

  List<SyntaxSpan> _spans() {
    final syntax = _syntax;
    if (syntax == null || text.length > maxColored) return const [];
    if (_coloredText != text) {
      _coloredText = text;
      _colored = syntax.spans(text);
    }
    return _colored;
  }

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final spans = _spans();
    if (spans.isEmpty && _matches.isEmpty) {
      return super.buildTextSpan(context: context, style: style, withComposing: withComposing);
    }
    final out = <TextSpan>[];
    var at = 0;
    void colored(int from, int to, TextStyle? extra) {
      var i = _first(spans, from);
      var p = from;
      while (p < to) {
        final s = i < spans.length ? spans[i] : null;
        if (s == null || s.start >= to) {
          out.add(TextSpan(text: text.substring(p, to), style: extra));
          return;
        }
        if (s.start > p) out.add(TextSpan(text: text.substring(p, s.start), style: extra));
        final start = math.max(p, s.start), end = math.min(to, s.end);
        out.add(
          TextSpan(
            text: text.substring(start, end),
            style: (extra ?? const TextStyle()).copyWith(color: extra?.color ?? syntaxColor(s.kind)),
          ),
        );
        p = end;
        i++;
      }
    }

    for (final (i, m) in _matches.indexed) {
      if (m.start < at || m.end > text.length) continue;
      if (m.start > at) colored(at, m.start, null);
      colored(
        m.start,
        m.end,
        TextStyle(
          color: Colors.black,
          backgroundColor: i == _current ? const Color(0xFFFFCF6E) : const Color(0xFF9AA7B4),
        ),
      );
      at = m.end;
    }
    if (at < text.length) colored(at, text.length, null);
    return TextSpan(style: style, children: out);
  }

  /// The first span that ends after [offset].
  static int _first(List<SyntaxSpan> spans, int offset) {
    var low = 0, high = spans.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      spans[mid].end <= offset ? low = mid + 1 : high = mid;
    }
    return low;
  }
}

/// A text field for configuration files, with line numbers next to it and
/// long lines wrapped or not.
class CodeField extends StatefulWidget {
  const CodeField({
    super.key,
    required this.controller,
    required this.undo,
    required this.scroll,
    required this.focus,
    required this.style,
    required this.readOnly,
    required this.numbers,
    required this.wrap,
  });
  final CodeController controller;
  final UndoHistoryController undo;
  final ScrollController scroll;
  final FocusNode focus;
  final TextStyle style;
  final bool readOnly;
  final bool numbers;
  final bool wrap;

  @override
  State<CodeField> createState() => CodeFieldState();
}

class CodeFieldState extends State<CodeField> {
  final _field = GlobalKey();

  /// Where each line begins.
  String? _of;
  List<int> _lines = const [0];
  double _charWidth = 0;
  double _longest = 0;

  static const _padding = 14.0;

  List<int> _starts() {
    final text = widget.controller.text;
    if (!identical(_of, text) && _of != text) {
      _of = text;
      final starts = [0];
      var longest = 0;
      for (var i = text.indexOf('\n'); i >= 0; i = text.indexOf('\n', i + 1)) {
        longest = math.max(longest, i - starts.last);
        starts.add(i + 1);
      }
      _longest = math.max(longest, text.length - starts.last).toDouble();
      _lines = starts;
    }
    return _lines;
  }

  RenderEditable? _editable() {
    RenderEditable? found;
    void look(Element e) {
      if (found != null) return;
      if (e is StatefulElement && e.state is EditableTextState) {
        found = (e.state as EditableTextState).renderEditable;
        return;
      }
      e.visitChildren(look);
    }

    (_field.currentContext as Element?)?.visitChildren(look);
    return found;
  }

  /// Scrolls to [offset], whoever has the keyboard.
  void show(int offset) {
    final r = _editable();
    if (r == null) return;
    final rect = r.getLocalRectForCaret(TextPosition(offset: offset));
    final at = widget.scroll.position;
    if (rect.top < 0 || rect.bottom > at.viewportDimension) {
      at.jumpTo((at.pixels + rect.top - at.viewportDimension / 3).clamp(0, at.maxScrollExtent));
    }
    if (!widget.wrap) r.showOnScreen(rect: rect.inflate(24));
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final measure = TextPainter(
      text: TextSpan(text: '0' * 10, style: widget.style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    _charWidth = measure.width / 10;
    measure.dispose();
    final muted = widget.style.copyWith(color: context.colors.terminalForeground.withValues(alpha: 0.55));

    final field = TextField(
      key: _field,
      controller: widget.controller,
      undoController: widget.undo,
      scrollController: widget.scroll,
      focusNode: widget.focus,
      readOnly: widget.readOnly,
      expands: true,
      maxLines: null,
      textAlignVertical: TextAlignVertical.top,
      keyboardType: TextInputType.multiline,
      // A keyboard that corrects breaks configuration files, and it must not
      // learn what is in them.
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      smartDashesType: SmartDashesType.disabled,
      smartQuotesType: SmartQuotesType.disabled,
      style: widget.style,
      cursorColor: context.colors.terminalForeground,
      decoration: const InputDecoration(
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.fromLTRB(_padding, _padding, _padding, _padding),
      ),
    );

    return LayoutBuilder(
      builder: (context, box) => ListenableBuilder(
        listenable: widget.controller,
        builder: (context, child) {
          final starts = _starts();
          final digits = math.max(2, '${starts.length}'.length);
          final gutter = widget.numbers ? digits * _charWidth * 0.85 + 16 : 0.0;
          final room = math.max(0.0, box.maxWidth - gutter);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.numbers)
                ExcludeSemantics(
                  child: ClipRect(
                    child: CustomPaint(
                      size: Size(gutter, double.infinity),
                      painter: _Numbers(
                        starts: starts,
                        editable: _editable,
                        style: muted.copyWith(fontSize: (widget.style.fontSize ?? 14) * 0.85),
                        scaler: scaler,
                        top: _padding,
                        repaint: Listenable.merge([widget.scroll, widget.controller]),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: widget.wrap ? const NeverScrollableScrollPhysics() : null,
                  child: SizedBox(
                    // Wide letters take two places at most.
                    width: widget.wrap ? room : math.max(room, (_longest + 2) * _charWidth * _wide + 2 * _padding),
                    child: child,
                  ),
                ),
              ),
            ],
          );
        },
        child: field,
      ),
    );
  }

  /// Texts with letters from outside Latin may be wider than one place.
  double get _wide => (_of ?? '').length < 200000 && (_of ?? '').codeUnits.any((c) => c > 0x2ff) ? 2 : 1;
}

/// Numbers next to the first row of each line, where the text field really
/// drew it.
class _Numbers extends CustomPainter {
  _Numbers({
    required this.starts,
    required this.editable,
    required this.style,
    required this.scaler,
    required this.top,
    required Listenable repaint,
  }) : super(repaint: repaint);
  final List<int> starts;
  final RenderEditable? Function() editable;
  final TextStyle style;
  final TextScaler scaler;
  final double top;

  @override
  void paint(Canvas canvas, Size size) {
    final r = editable();
    if (r == null || !r.hasSize) return;
    final length = r.text?.toPlainText().length ?? 0;
    double yOf(int line) => top + r.getLocalRectForCaret(TextPosition(offset: math.min(starts[line], length))).top;
    var low = 0, high = starts.length - 1;
    // The last line that begins above the visible part.
    while (low < high) {
      final mid = (low + high + 1) >> 1;
      yOf(mid) <= 0 ? low = mid : high = mid - 1;
    }
    for (var i = low; i < starts.length; i++) {
      final y = yOf(i);
      if (y > size.height) break;
      final p = TextPainter(
        text: TextSpan(text: '${i + 1}', style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      p
        ..paint(canvas, Offset(size.width - 6 - p.width, y + (r.preferredLineHeight - p.height) / 2))
        ..dispose();
    }
  }

  @override
  bool shouldRepaint(_Numbers old) => old.starts != starts || old.style != style || old.scaler != scaler;
}
