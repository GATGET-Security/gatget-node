import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';
import 'sync_providers.dart';

/// Keeps to the schedule of the synchronisations while the app is open, and
/// tells Android about it for the rest of the time.
class SyncClock extends ConsumerStatefulWidget {
  const SyncClock({super.key, required this.child, this.interval = const Duration(minutes: 1)});
  final Widget child;
  final Duration interval;

  @override
  ConsumerState<SyncClock> createState() => _SyncClockState();
}

class _SyncClockState extends ConsumerState<SyncClock> {
  Timer? _timer;
  late final _foreground = ref.read(appForegroundProvider);

  @override
  void initState() {
    super.initState();
    _foreground.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(syncPairsProvider.notifier).announce());
    });
    _changed();
  }

  @override
  void dispose() {
    _foreground.removeListener(_changed);
    _timer?.cancel();
    super.dispose();
  }

  void _changed() {
    _timer?.cancel();
    _timer = _foreground.value ? Timer.periodic(widget.interval, (_) => _tick()) : null;
  }

  void _tick() {
    if (mounted) unawaited(ref.read(syncProvider.notifier).tick());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
