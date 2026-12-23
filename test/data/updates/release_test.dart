import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/data/updates/release.dart';

const _a = 'aa11';
const _b = 'bb22';

Map<String, dynamic> _releaseJson({
  String tag = 'v0.2.2',
  bool draft = false,
  bool prerelease = false,
  List<Map<String, dynamic>>? assets,
}) => {
  'tag_name': tag,
  'draft': draft,
  'prerelease': prerelease,
  'html_url': 'https://github.com/$releaseRepository/releases/tag/$tag',
  'published_at': '2026-12-20T10:00:00Z',
  'assets':
      assets ??
      [
        {
          'name': 'gatget-node-0.2.2.apk',
          'size': 26000000,
          'browser_download_url': 'https://github.com/$releaseRepository/releases/download/$tag/gatget-node-0.2.2.apk',
        },
        {
          'name': 'gatget-node-0.2.2.apk.sha256',
          'size': 88,
          'browser_download_url':
              'https://github.com/$releaseRepository/releases/download/$tag/gatget-node-0.2.2.apk.sha256',
        },
      ],
};

PackageFacts _facts({
  String id = 'dev.gatget.node',
  int code = 100,
  Set<String> signers = const {_a},
  List<String> history = const [],
}) => PackageFacts(packageName: id, versionCode: code, signers: signers, signerHistory: history);

void main() {
  group('SemVer', () {
    test('parses tags with and without v, pre-release and build', () {
      expect(SemVer.tryParse('v0.2.1').toString(), '0.2.1');
      expect(SemVer.tryParse('1.2.3-beta.2+77').toString(), '1.2.3-beta.2');
      expect(SemVer.tryParse('0.2'), isNull);
      expect(SemVer.tryParse('latest'), isNull);
    });

    test('orders as in Semantic Versioning', () {
      SemVer v(String s) => SemVer.tryParse(s)!;
      expect(v('0.2.10') > v('0.2.9'), isTrue);
      expect(v('1.0.0') > v('1.0.0-rc.1'), isTrue);
      expect(v('1.0.0-beta.11') > v('1.0.0-beta.2'), isTrue);
      expect(v('1.0.0-beta') > v('1.0.0-alpha.1'), isTrue);
      expect(v('0.2.1+5'), v('0.2.1+9'));
    });
  });

  group('GithubRelease', () {
    test('finds the APK and its checksum file', () {
      final r = GithubRelease.fromJson(_releaseJson())!;
      expect(r.version.toString(), '0.2.2');
      expect(r.apk!.name, 'gatget-node-0.2.2.apk');
      expect(r.checksum!.name, 'gatget-node-0.2.2.apk.sha256');
      expect(r.publishedAt, DateTime.utc(2026, 12, 20, 10));
    });

    test('skips drafts, odd tags and assets on foreign hosts', () {
      expect(GithubRelease.fromJson(_releaseJson(draft: true)), isNull);
      expect(GithubRelease.fromJson(_releaseJson(tag: 'nightly')), isNull);
      final foreign = GithubRelease.fromJson(
        _releaseJson(
          assets: [
            {'name': 'x.apk', 'size': 10, 'browser_download_url': 'https://downloads.example.invalid/x.apk'},
          ],
        ),
      )!;
      expect(foreign.apk, isNull);
    });

    test('evaluates against the installed version', () {
      final r = GithubRelease.fromJson(_releaseJson())!;
      expect(evaluateRelease(r, SemVer.tryParse('0.2.1')!), isA<UpdateAvailable>());
      expect(evaluateRelease(r, SemVer.tryParse('0.2.2')!), isA<UpToDate>());
      expect(evaluateRelease(null, SemVer.tryParse('0.2.1')!), isA<NoPublicRelease>());
    });
  });

  group('which release is meant for the installed version', () {
    String? pick(String installed, List<Map<String, dynamic>> releases) =>
        newestFor(SemVer.tryParse(installed)!, releases)?.version.toString();
    final beta = _releaseJson(tag: 'v0.9.0', prerelease: true);

    test('a beta sees pre-releases and final versions, in any order', () {
      expect(pick('0.8.0', [_releaseJson(tag: 'v0.8.0'), beta]), '0.9.0');
      expect(
        pick('0.9.0', [_releaseJson(tag: 'v1.0.0'), _releaseJson(tag: 'v1.0.0-rc.1', prerelease: true), beta]),
        '1.0.0',
      );
      expect(pick('1.0.0-beta.1', [_releaseJson(tag: 'v1.0.0-beta.2', prerelease: true)]), '1.0.0-beta.2');
    });

    test('a final version sees only final versions', () {
      final next = _releaseJson(tag: 'v1.1.0', prerelease: true);
      expect(pick('1.0.0', [next, _releaseJson(tag: 'v1.0.1'), _releaseJson(tag: 'v1.2.0-beta.1')]), '1.0.1');
      expect(pick('1.0.0', [next]), isNull);
    });

    test('drafts, odd tags and rubbish are passed over', () {
      expect(
        pick('0.8.0', [_releaseJson(tag: 'v0.9.9', draft: true), _releaseJson(tag: 'nightly'), {}, beta]),
        '0.9.0',
      );
      expect(pick('0.8.0', []), isNull);
    });
  });

  test('allows only HTTPS to GitHub hosts without user info', () {
    expect(isAllowedUpdateUri(Uri.parse('https://api.github.com/repos/x')), isTrue);
    expect(isAllowedUpdateUri(Uri.parse('https://release-assets.githubusercontent.com/a')), isTrue);
    expect(isAllowedUpdateUri(Uri.parse('http://api.github.com/repos/x')), isFalse);
    expect(isAllowedUpdateUri(Uri.parse('https://api.github.com:8443/x')), isFalse);
    expect(isAllowedUpdateUri(Uri.parse('https://user:pw@github.com/x')), isFalse);
    expect(isAllowedUpdateUri(Uri.parse('https://github.com.example.invalid/x')), isFalse);
  });

  test('reads sha256sum files', () {
    final digest = 'A' * 64;
    expect(parseSha256File('$digest  gatget-node-0.2.2.apk\n'), 'a' * 64);
    expect(parseSha256File('nope'), isNull);
    expect(parseSha256File(''), isNull);
  });

  test('normalizes certificate digests from Android', () {
    final f = PackageFacts.fromMap({
      'packageName': 'dev.gatget.node',
      'versionCode': 512345,
      'signers': ['AA:11'],
      'history': ['bb22'],
    });
    expect(f.signers, {_a});
    expect(f.signerHistory, [_b]);
    expect(f.versionCode, 512345);
  });

  group('verifyApk', () {
    const sum = 'abc123';

    test('accepts same app id, newer build, same key and matching checksum', () {
      expect(
        verifyApk(installed: _facts(), candidate: _facts(code: 101), expectedSha256: sum, actualSha256: 'ABC123'),
        isEmpty,
      );
    });

    test('accepts a key rotation whose lineage contains the installed key', () {
      final rotated = _facts(code: 101, signers: {_b}, history: [_a, _b]);
      expect(verifyApk(installed: _facts(), candidate: rotated, expectedSha256: sum, actualSha256: sum), isEmpty);
    });

    test('refuses another signing key', () {
      expect(
        verifyApk(
          installed: _facts(),
          candidate: _facts(code: 101, signers: {_b}),
          expectedSha256: sum,
          actualSha256: sum,
        ),
        [ApkProblem.signatureMismatch],
      );
      expect(
        verifyApk(
          installed: _facts(),
          candidate: _facts(code: 101, signers: {_a, _b}),
          expectedSha256: sum,
          actualSha256: sum,
        ),
        [ApkProblem.signatureMismatch],
      );
    });

    test('refuses wrong app id, older builds and checksum problems', () {
      expect(
        verifyApk(
          installed: _facts(),
          candidate: _facts(id: 'other.app', code: 100),
          expectedSha256: null,
          actualSha256: sum,
        ),
        [ApkProblem.checksumMissing, ApkProblem.wrongPackage, ApkProblem.notNewer],
      );
      expect(verifyApk(installed: _facts(), candidate: _facts(code: 101), expectedSha256: 'def', actualSha256: sum), [
        ApkProblem.checksumMismatch,
      ]);
    });

    test('refuses an APK Android cannot read', () {
      expect(verifyApk(installed: _facts(), candidate: null, expectedSha256: sum, actualSha256: sum), [
        ApkProblem.unreadable,
      ]);
      expect(
        verifyApk(
          installed: _facts(),
          candidate: _facts(code: 101, signers: {}),
          expectedSha256: sum,
          actualSha256: sum,
        ),
        [ApkProblem.unreadable],
      );
    });
  });
}
