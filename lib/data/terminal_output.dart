import 'dart:async';

/// Output channel of a terminal session that keeps everything until the
/// terminal subscribes.
///
/// Sessions start reading from the server as soon as they exist, but the
/// terminal only subscribes a few asynchronous steps later. A broadcast
/// stream drops events that arrive while nobody listens, so the first
/// prompt, login banner or error message of a fast server could vanish.
/// This channel is a single-subscription stream: events are buffered until
/// the one listener arrives, then delivered in order.
final class TerminalOutput {
  final _controller = StreamController<String>();

  /// The output; can be listened to once.
  Stream<String> get stream => _controller.stream;

  bool get isClosed => _controller.isClosed;

  void add(String data) {
    if (data.isEmpty || _controller.isClosed) return;
    _controller.add(data);
  }

  /// Ends the stream after the buffered output. Does not wait for a
  /// listener (a session closed before anyone subscribed must not hang).
  void close() {
    if (!_controller.isClosed) unawaited(_controller.close());
  }
}
