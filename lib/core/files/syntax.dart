/// What a piece of text is, for its color.
enum SyntaxKind { comment, key, string, number, keyword, section, variable, tag }

typedef SyntaxSpan = ({int start, int end, SyntaxKind kind});

/// The kinds of files the editor colors. Simple patterns per line, not a
/// parser: wrong colors at worst, and quick on a phone.
enum Syntax {
  ini,
  yaml,
  json,
  shell,
  xml,
  markdown;

  /// By name, or by the first line of a script.
  static Syntax? of(String name, [String firstLine = '']) {
    final n = name.toLowerCase();
    final dot = n.lastIndexOf('.');
    final ending = dot < 0 ? '' : n.substring(dot + 1);
    if (n == 'dockerfile' || n == 'containerfile' || n == 'makefile' || n.startsWith('dockerfile.')) return shell;
    if (n.startsWith('.env')) return ini;
    final byEnding = switch (ending) {
      'yaml' || 'yml' => yaml,
      'json' || 'jsonc' || 'webmanifest' => json,
      'sh' || 'bash' || 'zsh' || 'ash' || 'ksh' || 'profile' || 'bashrc' || 'zshrc' || 'py' || 'pl' || 'rb' => shell,
      'xml' || 'html' || 'htm' || 'svg' || 'xhtml' || 'plist' || 'xsd' => xml,
      'md' || 'markdown' => markdown,
      'ini' || 'conf' || 'cfg' || 'cnf' || 'toml' || 'properties' || 'env' || 'desktop' || 'repo' || 'list' => ini,
      'service' || 'timer' || 'socket' || 'mount' || 'target' || 'path' || 'network' || 'netdev' || 'link' => ini,
      'sources' || 'pref' || 'rules' => ini,
      _ => null,
    };
    if (byEnding != null) return byEnding;
    if (firstLine.startsWith('#!')) return shell;
    if (firstLine.startsWith('<?xml')) return xml;
    if (firstLine.startsWith('---')) return yaml;
    // Below /etc most files without an ending look like this.
    if (dot <= 0) return ini;
    return null;
  }

  List<(RegExp, List<SyntaxKind?>)> get _rules => switch (this) {
    ini => _ini,
    yaml => _yaml,
    json => _json,
    shell => _shell,
    xml => _xml,
    markdown => _markdown,
  };

  /// The colored pieces of [text], in order and without overlap.
  List<SyntaxSpan> spans(String text) {
    final out = <SyntaxSpan>[];
    final rules = _rules;
    // All patterns as one: the first that fits at a place wins.
    var at = 0;
    final next = [for (final (r, _) in rules) _Lookup(r)];
    // In endless lines the search for the other end of something would take
    // endless as well. They stay without colors.
    text = _withoutEndlessLines(text);
    while (at < text.length) {
      Match? best;
      var which = 0;
      for (var i = 0; i < next.length; i++) {
        final m = next[i].from(text, at);
        if (m != null && m.end > m.start && (best == null || m.start < best.start)) {
          best = m;
          which = i;
        }
      }
      if (best == null) break;
      final kinds = rules[which].$2;
      // A pattern consists of its groups, one behind the other.
      var p = best.start;
      for (var g = 1; g <= best.groupCount; g++) {
        final part = best[g] ?? '';
        final kind = kinds[g - 1];
        if (kind != null && part.isNotEmpty) out.add((start: p, end: p + part.length, kind: kind));
        p += part.length;
      }
      at = best.end;
    }
    return out;
  }

  static List<(RegExp, List<SyntaxKind?>)> _all(Map<String, List<SyntaxKind?>> m) => [
    for (final MapEntry(:key, :value) in m.entries) (RegExp(key, multiLine: true), value),
  ];

  static const _number = r'((?<![\w.-])-?\d+(?:\.\d+)?(?![\w.-]))';

  static String _withoutEndlessLines(String text) {
    const longest = 1000;
    StringBuffer? out;
    var copied = 0;
    for (var start = 0; start < text.length;) {
      final found = text.indexOf('\n', start);
      final end = found < 0 ? text.length : found;
      if (end - start > longest) {
        (out ??= StringBuffer())
          ..write(text.substring(copied, start))
          ..write(' ' * (end - start));
        copied = end;
      }
      start = end + 1;
    }
    return out == null ? text : (out..write(text.substring(copied))).toString();
  }

  static final _ini = _all({
    r'(^[ \t]*[#;].*$)': [SyntaxKind.comment],
    r'(^[ \t]*\[[^\]\n]*\])': [SyntaxKind.section],
    r'''("(?:[^"\\\n]|\\.)*")''': [SyntaxKind.string],
    r'''('[^'\n]*')''': [SyntaxKind.string],
    r'(^[ \t]*(?:export[ \t]+)?[\w.-]+)([ \t]*[=:])': [SyntaxKind.key, null],
    r'([ \t]#.*$)': [SyntaxKind.comment],
    r'(\$\{?\w+\}?)': [SyntaxKind.variable],
    r'(\b(?:true|false|yes|no|on|off|none)\b)': [SyntaxKind.keyword],
    _number: [SyntaxKind.number],
  });
  static final _yaml = _all({
    r'(^[ \t]*#.*$)': [SyntaxKind.comment],
    r'([ \t]#.*$)': [SyntaxKind.comment],
    r'(^(?:---|\.\.\.)$)': [SyntaxKind.section],
    r'''(^[ \t]*(?:-[ \t]+)*)([\w./${}-]+|"[^"\n]*"|'[^'\n]*')(:)(?=\s|$)''': [null, SyntaxKind.key, null],
    r'''("(?:[^"\\\n]|\\.)*")''': [SyntaxKind.string],
    r'''('[^'\n]*')''': [SyntaxKind.string],
    r'(\$\{?\w+(?::?[-?+][^}\n]*)?\}?)': [SyntaxKind.variable],
    r'((?<=\s)[&*!][\w!/.-]+)': [SyntaxKind.variable],
    r'(\b(?:true|false|null|yes|no|on|off)\b)': [SyntaxKind.keyword],
    _number: [SyntaxKind.number],
  });
  static final _json = _all({
    r'("(?:[^"\\\n]|\\.)*")(\s*:)': [SyntaxKind.key, null],
    r'("(?:[^"\\\n]|\\.)*")': [SyntaxKind.string],
    r'(//.*$)': [SyntaxKind.comment],
    r'(\b(?:true|false|null)\b)': [SyntaxKind.keyword],
    r'(-?\b\d+(?:\.\d+)?(?:[eE][+-]?\d+)?\b)': [SyntaxKind.number],
  });
  static final _shell = _all({
    r'(^[ \t]*#.*$)': [SyntaxKind.comment],
    // Without its end it goes on to the end of the text.
    r'''("(?:[^"\\]|\\[\s\S])*(?:"|\\?$(?![\s\S])))''': [SyntaxKind.string],
    r"('[^']*')": [SyntaxKind.string],
    r'([ \t]#.*$)': [SyntaxKind.comment],
    r'(^[ \t]*(?:export[ \t]+)?[A-Za-z_]\w*)(=)': [SyntaxKind.key, null],
    r'(\$(?:\{[^}\n]*\}|\w+|[@*#?$!-]))': [SyntaxKind.variable],
    r'((?<![\w./-])(?:if|then|else|elif|fi|for|while|until|do|done|case|esac|in|function|return|exit|local|export|set|'
        r'unset|shift|break|continue|trap|source|FROM|RUN|CMD|COPY|ADD|ENV|ARG|EXPOSE|VOLUME|WORKDIR|USER|ENTRYPOINT|'
        r'LABEL|HEALTHCHECK|def|class|import|from|as|try|except|with|elif|lambda|None|True|False)(?![\w./-]))': [
      SyntaxKind.keyword,
    ],
    _number: [SyntaxKind.number],
  });
  static final _xml = _all({
    r'(<!--[\s\S]*?(?:-->|$(?![\s\S])))': [SyntaxKind.comment],
    r'(<[?!/]?[\w:.-]+|[?/]?>)': [SyntaxKind.tag],
    r'''(\s[\w:.-]+)(\s*=\s*)("[^"<]*"|'[^'<]*')''': [SyntaxKind.key, null, SyntaxKind.string],
    r'(&[\w#]+;)': [SyntaxKind.variable],
  });
  static final _markdown = _all({
    r'(^#{1,6} .*$)': [SyntaxKind.section],
    r'(^```[\s\S]*?(?:^```|$(?![\s\S])))': [SyntaxKind.string],
    r'(`[^`\n]+`)': [SyntaxKind.string],
    r'(^[ \t]*(?:[-*+]|\d+\.) )(\[[ xX]\])?': [SyntaxKind.keyword, SyntaxKind.variable],
    r'(\*\*[^*\n]+\*\*)': [SyntaxKind.key],
    r'(\[[^\]\n]*\])(\([^)\n]*\))': [SyntaxKind.key, SyntaxKind.variable],
    r'(^> .*$)': [SyntaxKind.comment],
  });
}

/// The next place a pattern fits, looked up only when it was passed.
final class _Lookup {
  _Lookup(this._pattern);
  final RegExp _pattern;
  Match? _found;
  bool _none = false;

  Match? from(String text, int at) {
    if (_none) return null;
    final f = _found;
    if (f != null && f.start >= at) return f;
    final m = _pattern.allMatches(text, at).where((m) => m.end > m.start).firstOrNull;
    if (m == null) _none = true;
    return _found = m;
  }
}
