import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../data/platform/platform_bridge.dart';
import '../data/updates/release.dart';
import '../data/updates/update_service.dart';
import 'diagnostics.dart';
import 'providers.dart';

final packageInfoProvider = FutureProvider<PackageInfo>((_) => PackageInfo.fromPlatform());

final platformBridgeProvider = Provider<PlatformBridge>((_) => const PlatformBridge());

final updateServiceProvider = Provider<UpdateService>((_) => UpdateService(userAgent: 'GATGET-Node-update-check'));

/// App id, versionCode and signing certificate of the installed app; null
/// where Android cannot tell (other platforms, tests).
final installedPackageProvider = FutureProvider<PackageFacts?>((ref) async {
  try {
    return await ref.watch(platformBridgeProvider).installedPackage();
  } on Object {
    return null;
  }
});

enum UpdatePhase { idle, checking, downloading, verifying, ready, rejected }

/// Something the user has to know about, beside the check result.
enum UpdateIssue { androidOnly, downloadFailed, needsPermission, installFailed }

final class UpdateState {
  const UpdateState({
    this.phase = UpdatePhase.idle,
    this.check,
    this.lastChecked,
    this.progress,
    this.problems = const [],
    this.apkPath,
    this.issue,
  });

  final UpdatePhase phase;
  final UpdateCheck? check;
  final DateTime? lastChecked;

  /// Download progress 0–1.
  final double? progress;

  /// Why the downloaded APK is not offered ([UpdatePhase.rejected]).
  final List<ApkProblem> problems;

  /// The verified APK ([UpdatePhase.ready]).
  final String? apkPath;
  final UpdateIssue? issue;

  bool get busy => phase == UpdatePhase.checking || phase == UpdatePhase.downloading || phase == UpdatePhase.verifying;

  GithubRelease? get available => switch (check) {
    UpdateAvailable(:final release) => release,
    _ => null,
  };

  UpdateState copyWith({
    UpdatePhase? phase,
    UpdateCheck? check,
    DateTime? lastChecked,
    double? progress,
    List<ApkProblem>? problems,
    String? apkPath,
    UpdateIssue? issue,
    bool clearIssue = false,
  }) => UpdateState(
    phase: phase ?? this.phase,
    check: check ?? this.check,
    lastChecked: lastChecked ?? this.lastChecked,
    progress: progress ?? this.progress,
    problems: problems ?? this.problems,
    apkPath: apkPath ?? this.apkPath,
    issue: clearIssue ? null : issue ?? this.issue,
  );
}

/// The optional update check.
///
/// - Only runs when the user taps "Check now", or at app start when the user
///   turned on the automatic check (at most once a day).
/// - A downloaded APK is offered only after [verifyApk] passed: published
///   SHA-256, same app id, newer versionCode, same signing certificate.
/// - Installing always goes through Android's own installer dialog.
class UpdateController extends Notifier<UpdateState> {
  static const lastCheckKey = 'updates.lastCheck';
  static const autoInterval = Duration(hours: 24);

  @override
  UpdateState build() {
    final raw = ref.read(keyValueStoreProvider).getString(lastCheckKey);
    return UpdateState(lastChecked: raw == null ? null : DateTime.tryParse(raw));
  }

  Future<void> check() async {
    if (state.busy) return;
    final log = ref.read(diagnosticsLogProvider);
    state = UpdateState(phase: UpdatePhase.checking, lastChecked: state.lastChecked);
    final version = await _installedVersion();
    final result = await ref.read(updateServiceProvider).check(version);
    final now = DateTime.now();
    unawaited(ref.read(keyValueStoreProvider).setString(lastCheckKey, now.toUtc().toIso8601String()));
    switch (result) {
      case UpdateAvailable(:final release):
        log.info('update', 'release ${release.version} available (installed $version)');
      case UpToDate():
        log.info('update', 'up to date ($version)');
      case NoPublicRelease():
        log.info('update', 'no public release visible');
      case UpdateRateLimited():
        log.warning('update', 'GitHub rate limit reached');
      case UpdateCheckFailed(:final error):
        log.error('update', error);
    }
    state = UpdateState(check: result, lastChecked: now);
  }

  /// The automatic check: only when enabled and the last one is older than
  /// [autoInterval].
  Future<void> autoCheck() async {
    if (!ref.read(settingsProvider).updateCheck) return;
    final last = state.lastChecked;
    if (last != null && DateTime.now().difference(last) < autoInterval) return;
    await check();
  }

  Future<SemVer> _installedVersion() async {
    try {
      final info = await ref.read(packageInfoProvider.future);
      return SemVer.tryParse(info.version) ?? const SemVer(0, 0, 0);
    } on Object {
      return const SemVer(0, 0, 0);
    }
  }

  /// Downloads the release APK into the app's private cache and verifies it.
  Future<void> downloadAndVerify() async {
    final release = state.available;
    final apk = release?.apk;
    if (release == null || apk == null || state.busy) return;
    final log = ref.read(diagnosticsLogProvider);
    final bridge = ref.read(platformBridgeProvider);
    final service = ref.read(updateServiceProvider);
    final installed = await ref.read(installedPackageProvider.future);
    final dirPath = installed == null ? null : await bridge.updateDirectory();
    if (installed == null || dirPath == null) {
      state = state.copyWith(issue: UpdateIssue.androidOnly);
      return;
    }
    state = UpdateState(
      check: state.check,
      lastChecked: state.lastChecked,
      phase: UpdatePhase.downloading,
      progress: 0,
    );
    File? file;
    try {
      final checksum = release.checksum;
      final expected = checksum == null ? null : parseSha256File(await service.fetchText(checksum));
      if (expected == null) {
        _reject(const [ApkProblem.checksumMissing]);
        return;
      }
      final dir = Directory(dirPath);
      for (final old in dir.listSync().whereType<File>().where((f) => f.path.endsWith('.apk'))) {
        old.deleteSync();
      }
      file = File('${dir.path}/update-${release.version}.apk');
      var shown = 0;
      final actual = await service.download(
        apk,
        file,
        onProgress: (received, total) {
          final percent = received * 100 ~/ total;
          if (percent == shown) return;
          shown = percent;
          state = state.copyWith(progress: received / total);
        },
      );
      state = state.copyWith(phase: UpdatePhase.verifying);
      PackageFacts? candidate;
      try {
        candidate = await bridge.inspectApk(file.path);
      } on Object {
        candidate = null;
      }
      final problems = verifyApk(
        installed: installed,
        candidate: candidate,
        expectedSha256: expected,
        actualSha256: actual,
      );
      if (problems.isNotEmpty) {
        if (file.existsSync()) file.deleteSync();
        _reject(problems);
        return;
      }
      log.info('update', 'APK ${release.version} verified');
      state = state.copyWith(phase: UpdatePhase.ready, apkPath: file.path);
    } on Object catch (e, s) {
      log.error('update', e, s);
      if (file != null && file.existsSync()) file.deleteSync();
      state = state.copyWith(phase: UpdatePhase.idle, issue: UpdateIssue.downloadFailed);
    }
  }

  void _reject(List<ApkProblem> problems) {
    ref.read(diagnosticsLogProvider).warning('update', 'APK rejected: ${problems.map((p) => p.name).join(', ')}');
    state = state.copyWith(phase: UpdatePhase.rejected, problems: problems);
  }

  /// Hands the verified APK to Android's installer.
  Future<void> install() async {
    final path = state.apkPath;
    if (state.phase != UpdatePhase.ready || path == null) return;
    String result;
    try {
      result = await ref.read(platformBridgeProvider).installApk(path);
    } on Object catch (e) {
      ref.read(diagnosticsLogProvider).error('update', e);
      result = 'failed';
    }
    state = switch (result) {
      'needsPermission' => state.copyWith(issue: UpdateIssue.needsPermission),
      'started' => state.copyWith(clearIssue: true),
      _ => state.copyWith(issue: UpdateIssue.installFailed),
    };
  }
}

final updateControllerProvider = NotifierProvider<UpdateController, UpdateState>(UpdateController.new);

/// Runs the automatic check once at start (and when it is switched on).
final autoUpdateCheckProvider = Provider<void>((ref) {
  ref.listen(settingsProvider.select((s) => s.updateCheck), (_, on) {
    if (on) unawaited(Future(() => ref.read(updateControllerProvider.notifier).autoCheck()));
  }, fireImmediately: true);
});
