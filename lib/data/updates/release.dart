// Pure logic of the optional update check: GitHub release parsing, version
// comparison and the checks an APK must pass before it is offered for
// installation. No I/O here, so every rule is unit-tested.

/// The project's repository. Releases are read anonymously; the app holds no
/// GitHub credentials.
const releaseRepository = 'GATGET-Security/gatget-node';

/// The only hosts an update request may talk to (API, release page and the
/// storage hosts GitHub redirects downloads to).
const allowedUpdateHosts = {
  'api.github.com',
  'github.com',
  'objects.githubusercontent.com',
  'release-assets.githubusercontent.com',
};

/// Largest APK the app downloads; the current APK is about 25 MiB.
const maxUpdateBytes = 200 * 1024 * 1024;

/// HTTPS on the default port to one of [allowedUpdateHosts], no user info.
bool isAllowedUpdateUri(Uri uri) =>
    uri.scheme == 'https' &&
    uri.port == 443 &&
    uri.userInfo.isEmpty &&
    allowedUpdateHosts.contains(uri.host.toLowerCase());

/// `MAJOR.MINOR.PATCH[-PRE]`, compared as in Semantic Versioning (build
/// metadata after `+` is ignored).
final class SemVer implements Comparable<SemVer> {
  const SemVer(this.major, this.minor, this.patch, [this.pre = '']);

  static SemVer? tryParse(String input) {
    final m = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$').firstMatch(input.trim());
    if (m == null) return null;
    return SemVer(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!), m[4] ?? '');
  }

  final int major;
  final int minor;
  final int patch;

  /// Pre-release label (`beta.1`); empty for a final release.
  final String pre;

  /// Versions 0.x and those with a label such as `1.0.0-beta.1`.
  bool get isBeta => major == 0 || pre.isNotEmpty;

  @override
  int compareTo(SemVer o) {
    for (final (a, b) in [(major, o.major), (minor, o.minor), (patch, o.patch)]) {
      if (a != b) return a.compareTo(b);
    }
    if (pre == o.pre) return 0;
    if (pre.isEmpty) return 1; // 1.0.0 > 1.0.0-beta
    if (o.pre.isEmpty) return -1;
    final x = pre.split('.');
    final y = o.pre.split('.');
    for (var i = 0; i < x.length && i < y.length; i++) {
      final nx = int.tryParse(x[i]);
      final ny = int.tryParse(y[i]);
      final c = (nx != null && ny != null)
          ? nx.compareTo(ny)
          : (nx != null)
          ? -1
          : (ny != null)
          ? 1
          : x[i].compareTo(y[i]);
      if (c != 0) return c;
    }
    return x.length.compareTo(y.length);
  }

  bool operator >(SemVer o) => compareTo(o) > 0;

  @override
  bool operator ==(Object other) => other is SemVer && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch, pre);

  @override
  String toString() => '$major.$minor.$patch${pre.isEmpty ? '' : '-$pre'}';
}

final class ReleaseAsset {
  const ReleaseAsset({required this.name, required this.url, required this.size});

  final String name;
  final Uri url;
  final int size;
}

/// The parts of a GitHub release the update check needs.
final class GithubRelease {
  const GithubRelease({
    required this.tag,
    required this.version,
    required this.page,
    required this.publishedAt,
    required this.apk,
    required this.checksum,
    this.prerelease = false,
  });

  /// Parses one release as GitHub's API describes it. Returns null for
  /// drafts, unparsable tags or foreign links.
  static GithubRelease? fromJson(Map<String, dynamic> j) {
    if (j['draft'] == true) return null;
    final tag = j['tag_name'];
    final version = tag is String ? SemVer.tryParse(tag) : null;
    final page = Uri.tryParse(j['html_url'] as String? ?? '');
    if (version == null || page == null || !isAllowedUpdateUri(page)) return null;
    final assets = <ReleaseAsset>[];
    for (final a in (j['assets'] as List<dynamic>? ?? const [])) {
      if (a is! Map<String, dynamic>) continue;
      final name = a['name'];
      final url = Uri.tryParse(a['browser_download_url'] as String? ?? '');
      final size = a['size'];
      if (name is! String || url == null || size is! int || !isAllowedUpdateUri(url)) continue;
      assets.add(ReleaseAsset(name: name, url: url, size: size));
    }
    final apk = assets.where((a) => a.name.toLowerCase().endsWith('.apk')).firstOrNull;
    final checksum = apk == null ? null : assets.where((a) => a.name == '${apk.name}.sha256').firstOrNull;
    return GithubRelease(
      tag: tag as String,
      version: version,
      page: page,
      publishedAt: DateTime.tryParse(j['published_at'] as String? ?? ''),
      apk: apk,
      checksum: checksum,
      prerelease: j['prerelease'] == true,
    );
  }

  final String tag;
  final SemVer version;
  final Uri page;
  final DateTime? publishedAt;
  final ReleaseAsset? apk;

  /// `<apk>.sha256` as written by the release workflow.
  final ReleaseAsset? checksum;

  /// Marked as a pre-release on GitHub.
  final bool prerelease;
}

/// Result of asking GitHub for the latest release.
sealed class UpdateCheck {
  const UpdateCheck();
}

final class UpToDate extends UpdateCheck {
  const UpToDate(this.latest);
  final GithubRelease latest;
}

final class UpdateAvailable extends UpdateCheck {
  const UpdateAvailable(this.release);
  final GithubRelease release;
}

/// 404: no published release, or the repository is private (then GitHub
/// answers anonymous requests with 404 as well).
final class NoPublicRelease extends UpdateCheck {
  const NoPublicRelease();
}

/// GitHub's anonymous rate limit (60 requests per hour and address).
final class UpdateRateLimited extends UpdateCheck {
  const UpdateRateLimited();
}

final class UpdateCheckFailed extends UpdateCheck {
  const UpdateCheckFailed(this.error);
  final Object error;
}

/// The newest release that is meant for [installed], from GitHub's list
/// (ADR 0030). Whoever uses a beta gets the next beta or the final version;
/// whoever uses a final version only gets final ones.
GithubRelease? newestFor(SemVer installed, List<dynamic> releases) {
  GithubRelease? newest;
  for (final j in releases) {
    final r = j is Map<String, dynamic> ? GithubRelease.fromJson(j) : null;
    if (r == null || !installed.isBeta && (r.prerelease || r.version.isBeta)) continue;
    if (newest == null || r.version > newest.version) newest = r;
  }
  return newest;
}

UpdateCheck evaluateRelease(GithubRelease? release, SemVer installed) {
  if (release == null) return const NoPublicRelease();
  return release.version > installed ? UpdateAvailable(release) : UpToDate(release);
}

/// First token of a `sha256sum` line, if it is a SHA-256 digest.
String? parseSha256File(String content) {
  final token = content.trim().split(RegExp(r'\s+')).firstOrNull?.toLowerCase();
  return token != null && RegExp(r'^[0-9a-f]{64}$').hasMatch(token) ? token : null;
}

/// Package facts read by Android: of the installed app, or of an APK file.
final class PackageFacts {
  const PackageFacts({
    required this.packageName,
    required this.versionCode,
    required this.signers,
    this.signerHistory = const [],
  });

  factory PackageFacts.fromMap(Map<Object?, Object?> m) => PackageFacts(
    packageName: m['packageName'] as String? ?? '',
    versionCode: (m['versionCode'] as num?)?.toInt() ?? 0,
    signers: {for (final s in m['signers'] as List<Object?>? ?? const []) _normalizeDigest(s as String)},
    signerHistory: [for (final s in m['history'] as List<Object?>? ?? const []) _normalizeDigest(s as String)],
  );

  final String packageName;
  final int versionCode;

  /// SHA-256 digests of the current signing certificates.
  final Set<String> signers;

  /// Earlier certificates the APK's key rotation lineage vouches for
  /// (APK Signature Scheme v3), oldest first.
  final List<String> signerHistory;
}

String _normalizeDigest(String s) => s.toLowerCase().replaceAll(RegExp('[^0-9a-f]'), '');

/// Why a downloaded APK is not offered for installation.
enum ApkProblem {
  /// The checksum file is missing or unreadable.
  checksumMissing,

  /// The file's SHA-256 differs from the published checksum.
  checksumMismatch,

  /// Android could not read the APK or its signature.
  unreadable,

  /// Another app id than the installed app.
  wrongPackage,

  /// Not newer than the installed build (Android refuses downgrades).
  notNewer,

  /// Signed with another key and no rotation proof for the installed key.
  /// Installing it would require uninstalling the app first (losing its
  /// data), so it is never offered.
  signatureMismatch,
}

/// The checks before an APK is offered: SHA-256, app id, versionCode and
/// signing certificate. An empty result means the APK may be offered.
List<ApkProblem> verifyApk({
  required PackageFacts installed,
  required PackageFacts? candidate,
  required String? expectedSha256,
  required String actualSha256,
}) {
  final problems = <ApkProblem>[];
  if (expectedSha256 == null) {
    problems.add(ApkProblem.checksumMissing);
  } else if (expectedSha256.toLowerCase() != actualSha256.toLowerCase()) {
    problems.add(ApkProblem.checksumMismatch);
  }
  if (candidate == null || candidate.packageName.isEmpty || candidate.signers.isEmpty) {
    problems.add(ApkProblem.unreadable);
    return problems;
  }
  if (candidate.packageName != installed.packageName) problems.add(ApkProblem.wrongPackage);
  if (candidate.versionCode <= installed.versionCode) problems.add(ApkProblem.notNewer);
  final sameKey =
      installed.signers.isNotEmpty &&
      candidate.signers.length == installed.signers.length &&
      candidate.signers.containsAll(installed.signers);
  final rotatedFromOurs = installed.signers.length == 1 && candidate.signerHistory.contains(installed.signers.single);
  if (!sameKey && !rotatedFromOurs) problems.add(ApkProblem.signatureMismatch);
  return problems;
}
