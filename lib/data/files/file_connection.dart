import '../../core/files/remote_fs.dart';

/// A signed-in connection that serves files. The browser and the transfers
/// each get a session of their own, so that a large download does not hold
/// up the list.
abstract interface class FileConnection {
  Future<RemoteFs> open();
  bool get isClosed;
  Future<void> close();
}
