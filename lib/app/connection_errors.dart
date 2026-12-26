import '../core/files/remote_fs.dart';
import '../data/files/share_exception.dart';
import '../data/ssh/ssh_host.dart';

/// Whether a connection broke or could not be made: the next attempt may
/// succeed, and nothing says that anything is wrong with what was asked for.
bool isConnectionLoss(Object e) => switch (e) {
  RemoteFsException(:final kind) => kind == FileFailure.lost,
  SshException(:final kind) => kind == SshFailure.connection || kind == SshFailure.timeout,
  ShareException(:final kind) => const {
    ShareFailure.unreachable,
    ShareFailure.timeout,
    ShareFailure.lost,
    ShareFailure.maintenance,
  }.contains(kind),
  _ => false,
};

/// Whether signing in did not work, for whatever reason.
bool isSignInProblem(Object e) => e is SshException || e is ShareException;

/// Asking again without the user would only lock the account.
bool isWrongPassword(Object e) => switch (e) {
  SshException(:final kind) => kind == SshFailure.authFailed,
  ShareException(:final kind) => const {
    ShareFailure.signIn,
    ShareFailure.account,
    ShareFailure.guest,
    ShareFailure.passwordRequired,
    ShareFailure.tooManyRequests,
  }.contains(kind),
  _ => false,
};
