# Release and signing

Reasons: [ADR 0010](adr/0010-release-signing.md) (version codes, release
workflow), [ADR 0012](adr/0012-permanent-release-key.md) (the permanent
release key) and [ADR 0013](adr/0013-protected-release-path.md) (release
signing only on a separate, protected path).

## Version codes

Both workflows compute `versionCode` = minutes since 2026-01-01 UTC at build
time. Every newer build has a higher code than every older one, whether it
came from CI or from a release, so it can be installed over it. The
application ID `dev.gatget.node` never changes.

## Signing at a glance

- **Development builds** (`ci.yml`: every push, every branch, agent branches included; artifact `gatget-node-<version>-<sha>`) are signed **only with the transitional test key**. It comes from the branch's Actions cache `android-debug-keystore-v1`, is never generated, and is checked against `android/test-cert.sha256`. Existing test installs therefore keep updating. `ci.yml` never reads a release signing secret.
- **Public releases** are signed with the **permanent release key** (RSA 4096, PKCS12, alias `gatget`), and only by `release.yml`:
  - started by hand (`workflow_dispatch`), never by a push or a tag;
  - running in the GitHub environment **`release`**, whose secrets no other workflow can read. With required reviewers on it, every run waits for an explicit approval before the key is exposed;
  - in two jobs: the checks run without secrets or write access; the job with the key then builds exactly the checked commit, without caches. All actions are pinned to a commit;
  - only for a tag that matches `pubspec.yaml` and lies on the default branch, confirmed by typing the tag twice;
  - the result is a **draft** release; the owner publishes it.
- `tool/release/build_signed_apk.sh` decodes the key into a private temporary directory only inside that step, deletes it afterwards (also on failure), checks the key against the pin in `android/release-cert.sha256` before building and verifies the APK's certificate after building.
- Artifacts and releases contain only the APK and its `.sha256` file.
- **Current state:** the release key is not set up yet (owner decision, 2026-12). Until it is, only test-key builds exist. Test installs update from build to build as long as the test key's cache entry lives (it is evicted after 7 days without a CI run on the branch).
- **Switching a phone** from a test build to the first release build needs one reinstall (different signer). Test builds and release builds cannot update each other.

## Going public: checklist for the owner

Nothing of this is automated. Do it in this order.

**Before the repository becomes public**

1. Decide on the open points: license (Apache-2.0), application ID (`dev.gatget.node`, final after the first release) and the wording in `TRADEMARKS.md`.
2. Do the manual tests in [testing.md](testing.md), "Before the first public release".
3. Set up the release key, the protected environment and the pin (next section).
4. **Remove the test signing key from the reach of others.** In a public repository anybody can open a pull request against any branch and read that branch's caches. Actions → *Caches* → delete every `android-debug-keystore-v1`, in all branches. From then on test installs cannot be updated any more: they need one reinstall with the first release. CI notices this and only checks that the app builds.
5. Look through what becomes visible with the repository: old workflow runs with their logs and APKs, branches, issues. Delete old runs and artifacts you do not want to show.
6. Merge the release state into `main`. `main` must hold `LICENSE` and `.github/workflows/release.yml`; before that, GitHub shows no license and offers no *Release* workflow.
7. Settings → Rules → Rulesets: protect `main` (pull request and the check "Format · Analyze · Test" required, no force push) and the tags `v*` (only you may create, move or delete them).
8. Settings → Actions → General: *Require approval for all external contributors*; workflow permissions *Read repository contents*.

**The switch**

9. Settings → General → *Change visibility* → public.
10. Settings → Advanced Security: turn on *Private vulnerability reporting* (`SECURITY.md` points to it), secret scanning with push protection and Dependabot alerts.
11. Publish the release (section "Publishing a release"). Use a plain tag such as `v0.7.0` and mark it as beta in the title. **Do not tick "pre-release"**: the update check in the app does not see pre-releases.
12. Install the APK from the release page on a phone, then check Settings → Updates.

## Setting up the release key (later, once)

Only when the owner decides to. Nothing here runs automatically, and no
agent or CI job can do it.

You need:
- your own trusted computer
- a JDK 17 or newer (`keytool`)
- the [GitHub CLI](https://cli.github.com) `gh`, logged in (`gh auth login`) with admin rights on the repository
- a password manager
- an encrypted backup medium

The scripts run on macOS, Linux, or Windows with Git Bash / WSL. They never
print the password or the key.

1. **Get the scripts.** No build is needed:

   ```bash
   gh repo clone GATGET-Security/gatget-node gatget-node-signing -- --depth 1
   cd gatget-node-signing
   ```

2. **Create the key** with `tool/release/create_keystore.sh`.
   - Enter a password of at least 16 characters, ideally generated by your password manager. It is asked twice and hidden.
   - The script writes `~/gatget-release/gatget-release.jks` and `~/gatget-release/release-cert.sha256`, and prints the certificate fingerprint.
   - It refuses to write into a git repository or to overwrite an existing key.
   - **Back it up now:** copy `gatget-release.jks` to the encrypted medium, keep the password in the password manager, check the copy with `keytool -list -keystore <copy>` (one entry, `gatget`). If key or password are lost, release installs can never be updated again.

3. **Create the protected environment.** Settings → Environments → *New environment* `release`:
   - *Required reviewers*: yourself (and only people you trust).
   - *Deployment branches and tags*: selected branches and tags → the default branch and the tag pattern `v*`.
   - Do **not** add the signing secrets as repository secrets.

4. **Store the secrets in that environment** with `tool/release/set_github_secrets.sh`.
   - It checks that the environment exists, asks for the password once, checks it against the keystore, shows the fingerprint and asks before uploading.
   - It sets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` and `ANDROID_KEY_ALIAS` as **environment** secrets, through pipes only.

5. **Pin the fingerprint:** commit the 64-character fingerprint (public) as `android/release-cert.sha256` on the default branch. CI builds are not affected; only `release.yml` uses it.

6. **Tidy up:** delete the clone (it holds no secrets) and remove working copies of the keystore you do not need.

### Secrets by hand (without `gh`)

Settings → Environments → `release` → *Add environment secret*:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | the keystore as base64, on one line |
| `ANDROID_KEYSTORE_PASSWORD` | the password |
| `ANDROID_KEY_PASSWORD` | the same password (PKCS12) |
| `ANDROID_KEY_ALIAS` | `gatget` |

To copy the base64 to the clipboard without writing a file, run one of these
commands. Clear the clipboard afterwards.
- macOS: `base64 -i ~/gatget-release/gatget-release.jks | pbcopy`
- Linux: `base64 -w0 ~/gatget-release/gatget-release.jks | wl-copy`, or pipe to `xclip -selection clipboard`
- Windows PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("$HOME\gatget-release\gatget-release.jks")) | Set-Clipboard`

### What protects the key

- **Repository:** `.gitignore` excludes keystores, `key.properties` and base64 files. The scripts refuse to write into a git repository.
- **Separation:** the secrets live only in the `release` environment. `ci.yml`, pull requests and agent branches never reference them, and the environment's branch rules refuse runs from other refs. Required reviewers approve each release run.
- **Logs:** GitHub masks secret values. The scripts print only the public fingerprint, the certificate DN and the versionCode.
- **Artifacts:** only the APK and its checksum are uploaded. There is no key export.
- **CI runner:** the key exists only within the build step, in a directory with mode 0700, and is removed by a trap. Passwords reach Gradle only through the environment of that step.
- **Leaked key:** others could sign APKs that install as updates. Create a new key, publish the new fingerprint, and rotate (APK Signature Scheme v3, `apksigner rotate`) or ask users to reinstall.

### What has been tested

The scripts run in the workflow *Android* with a throw-away key made for that
run: a wrong key is refused before the build, the right one signs the APK, the
certificate is verified, and no key file is left behind. The parts only GitHub
can show are untested until the first run: the approval of the environment and
the draft release.

### If something goes wrong

| Message | Cause and fix |
|---|---|
| `Test signing key missing from the Actions cache` (CI) | The cache entry expired. A new test key would break updates of existing test installs: decide between a one-time reinstall and setting up the release key. |
| `Secret … is not set` (release) | Step 4 is missing or incomplete, or the run is not in the `release` environment. |
| `Cannot open the release key` | Wrong password or alias in the secrets. Run step 4 again. |
| `The key in the secrets … is not the one pinned` | Pin and secrets belong to different keys. Compare the fingerprints. |
| `APK certificate … does not match` | Should not happen. Nothing is uploaded. Report it. |
| Phone: "App not installed" | A build signed with the other key is installed. Uninstall it first. |

## Publishing a release

1. Set `version:` in `pubspec.yaml` (e.g. `0.7.0+1`) and update `CHANGELOG.md` on the default branch.
2. Tag that commit and push the tag: `git tag v0.7.0 && git push origin v0.7.0`. Nothing runs yet.
3. Actions → run *Android* and *Proxmox VE* by hand on `main`; both must be green.
4. Actions → *Release* → *Run workflow*: enter the tag twice. Approve the run when GitHub asks (required reviewers).
5. The workflow builds **only if** the tag matches `pubspec.yaml` and is on the default branch, format, analysis and tests pass, the secrets hold the key pinned in `android/release-cert.sha256`, and `apksigner` verifies a non-debug signature matching the pin.
6. It creates a **draft** release with `gatget-node-<version>.apk` and its `.sha256`; the notes list the APK checksum, the certificate fingerprint and the versionCode. Review it, then publish it yourself. Tags containing `-` become pre-releases.

## In-app update check

Settings → Updates. Off by default.

- It sends one anonymous request to `api.github.com/repos/GATGET-Security/gatget-node/releases/latest`. Pre-releases and drafts are not considered.
- While the repository is private, GitHub answers with 404 and the app says that no public release is visible. No credentials are ever stored in the app.
- Before offering an installation, the app checks:
  - the SHA-256 against `<apk>.sha256`,
  - the app ID,
  - the higher versionCode,
  - the signing certificate.
- Android's installer then asks for confirmation.

Users can verify a download with `sha256sum -c gatget-node-<version>.apk.sha256`.

## Store readiness checklist (future)

- [ ] Release key created, backed up, secrets set and fingerprint pinned (above)
- [ ] Google Play: with Play App Signing, Google signs store builds with its own key, so store installs and sideloaded APKs could not update each other. Decide before the first store release (e.g. register this key as the app signing key).
- [ ] F-Droid metadata (`fastlane/metadata/android/{de,en-US}`)
- [ ] Google Play, VPN: declaration for `VpnService` (remote access to the user's own server), and the use of the VPN in the listing (ADR 0024). The camera needs no declaration, only the privacy policy.
- [ ] Play Store listing, privacy policy URL (the in-app statement exists)
- [ ] iOS: signing, App Store Connect, Face ID string (already in Info.plist)
