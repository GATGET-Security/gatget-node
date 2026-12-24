import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// How the editor shows files, for all of them.
typedef EditorOptions = ({bool numbers, bool wrap, bool review});

final editorOptionsProvider = NotifierProvider<EditorOptionsController, EditorOptions>(EditorOptionsController.new);

class EditorOptionsController extends Notifier<EditorOptions> {
  static const _key = 'files.editor';

  @override
  EditorOptions build() {
    // What was switched off; everything is on at first.
    final off = (ref.read(keyValueStoreProvider).getString(_key) ?? '').split(',');
    return (numbers: !off.contains('numbers'), wrap: !off.contains('wrap'), review: !off.contains('review'));
  }

  void set({bool? numbers, bool? wrap, bool? review}) {
    state = (numbers: numbers ?? state.numbers, wrap: wrap ?? state.wrap, review: review ?? state.review);
    final off = [if (!state.numbers) 'numbers', if (!state.wrap) 'wrap', if (!state.review) 'review'];
    unawaited(ref.read(keyValueStoreProvider).setString(_key, off.join(',')));
  }
}
