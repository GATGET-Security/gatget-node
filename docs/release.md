# Release and signing

Reasons: [ADR 0010](adr/0010-release-signing.md) (version codes, release
workflow), [ADR 0012](adr/0012-permanent-release-key.md) (the permanent
release key), [ADR 0013](adr/0013-protected-release-path.md) (release
signing only on a separate, protected path),
[ADR 0026](adr/0026-going-public.md) (order of going public),
[ADR 0027](adr/0027-release-without-a-tag.md) (no tag made by hand) and
[ADR 0030](adr/0030-betas-are-pre-releases.md) (betas are pre-releases).

## Version codes

`release.yml` computes `versionCode` = minutes since 2026-01-01 UTC at build
time. Every newer release therefore has a higher code than every older one and
installs over it. The application ID `dev.gatget.node` never changes.

## Signing at a glance

- **Public releases** are signed with the **permanent release key** (RSA 4096, PKCS12, alias `gatget`), and only by `release.yml`:
  - started by hand (`workflow_dispatch`), never by a push or a tag;
  - running in the GitHub environment **`release`**, whose secrets no other workflow can read. Every run waits for the owner's approval before the key is exposed;
  - in two jobs: the checks run without secrets or write access; the job with the key then builds exactly the checked commit, without caches. All actions are pinned to a commit;
  - only for the commit `main` has at the start, with the version from `pubspec.yaml` entered by hand;
  - the result is a **draft** release without a tag. When the owner publishes it, GitHub makes the tag at that commit.
- `tool/release/build_signed_apk.sh` decodes the key into a private temporary directory only inside that step, deletes it afterwards (also on failure), checks the key against the pin in `android/release-cert.sha256` before building and verifies the APK's certificate after building.
- Releases contain only the APK and its `.sha256` file.
- **CI** (`ci.yml`) builds an APK for every push to prove that it builds, with a key made up for that run, and offers it to nobody.
- **Test builds up to 0.8.0** were signed with a test key that is no longer used ([ADR 0026](adr/0026-going-public.md)). A phone with one needs one reinstall for the first release.

## Going public: checklist for the owner

Steps 1 to 5 while the repository is private, the others right afterwards.
GitHub Free offers protected environments and rulesets only for public
repositories, so the signing secrets come last. Nothing here runs by itself,
and no agent or CI job can do steps 1, 3 and 5 to 7.

You need:
- your own trusted computer (macOS, Linux, or Windows with Git Bash or WSL)
- a JDK 17 or newer (`keytool`)
- the [GitHub CLI](https://cli.github.com) `gh`, logged in (`gh auth login`) as the owner of the repository
- a password manager and an encrypted backup medium

**Before the repository becomes public**

1. **Create the release key.** The scripts never print the password or the key.

   ```bash
   gh repo clone GATGET-Security/gatget-node gatget-node-signing
   cd gatget-node-signing
   tool/release/create_keystore.sh
   ```

   - Enter a password of at least 16 characters, best made by your password manager. It is asked twice and hidden.
   - The script writes `~/gatget-release/gatget-release.jks` and prints the certificate fingerprint. It refuses to write into a git repository or to overwrite an existing key.
   - **Back it up now:** copy `gatget-release.jks` to the encrypted medium, keep the password in the password manager, and check the copy with `keytool -list -keystore <copy>` (one entry, `gatget`). If key or password are lost, installed apps can never be updated again.
2. **Pin the fingerprint:** the 64 characters (public) go into `android/release-cert.sha256` on `main`.
3. **Delete the caches with the old test key.** In a public repository anybody can read them through a pull request.

   ```bash
   gh cache delete --all --repo GATGET-Security/gatget-node
   gh cache list --repo GATGET-Security/gatget-node      # must list nothing
   ```
4. **Old test APKs and logs** become visible to everybody who is logged in to GitHub. Delete the artifacts you do not want to show:

   ```bash
   ids=$(gh api --paginate repos/GATGET-Security/gatget-node/actions/artifacts --jq '.artifacts[].id')
   for id in $ids; do gh api -X DELETE "repos/GATGET-Security/gatget-node/actions/artifacts/$id"; done
   ```
5. **Switch:** Settings → General → *Change repository visibility* → public.

**Right afterwards**

6. **Turn on the protections:** `tool/release/protect_repository.sh`. It sets and then checks:
   - the environment `release`: every run needs your approval; only `main` and tags `v*`
   - Actions: read-only token; workflows of people from outside wait for approval
   - private vulnerability reports (`SECURITY.md` points there), secret scanning with push protection, Dependabot alerts
   - `main`: only pull requests with a green check, no force push; tags `v*`: only administrators
7. **Store the signing secrets:** `tool/release/set_github_secrets.sh`. It asks for the password once, checks it against the keystore, shows the fingerprint and asks before uploading. It refuses an unprotected environment.
8. **Tests:** the workflows *CI*, *Android*, *Remote access*, *Proxmox VE*, *Docker* and *SFTP* must be green for the code of the release. A result counts as long as nothing it tests has changed since.
9. **Publish the release** (section "Publishing a release"), from here on in a browser.
10. Install the APK from the release page on a phone (uninstall a test build first), then check Settings → Updates.
11. **Tidy up:** delete the clone and working copies of the keystore you do not need.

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
- **Separation:** the secrets live only in the `release` environment. `ci.yml`, pull requests and agent branches never reference them, and the environment's branch rules refuse runs from other refs. You approve each release run.
- **Logs:** GitHub masks secret values. The scripts print only the public fingerprint, the certificate DN and the versionCode.
- **Artifacts:** only the APK and its checksum are uploaded. There is no key export.
- **CI runner:** the key exists only within the build step, in a directory with mode 0700, and is removed by a trap. Passwords reach Gradle only through the environment of that step.
- **Leaked key:** others could sign APKs that install as updates. Create a new key, publish the new fingerprint, and rotate (APK Signature Scheme v3, `apksigner rotate`) or ask users to reinstall.

### What has been tested

The scripts run in the workflow *Android* with a throw-away key made for that
run: a wrong key is refused before the build, the right one signs the APK, the
certificate is verified, and no key file is left behind. The scripts for the
protections and the secrets, and `release.sh` with every reason to stop, run
against an imitation of GitHub's API, the last one with every push
(`tool/release/test_release.sh`). The approval of the environment, the draft and
the tag that its publication makes were first used for 0.8.0.

### If something goes wrong

| Message | Cause and fix |
|---|---|
| `Secret … is not set` (release) | Step 7 is missing or incomplete, or the run is not in the `release` environment. |
| `Cannot open the release key` | Wrong password or alias in the secrets. Run step 7 again. |
| `The key in the secrets … is not the one pinned` | Pin and secrets belong to different keys. Compare the fingerprints. |
| `APK certificate … does not match` | Should not happen. Nothing is uploaded. Report it. |
| Phone: "App not installed" | A build signed with the other key is installed. Uninstall it first. |

## Publishing a release

Works in the browser of a phone, on github.com. No git, no command line, no tag
made by hand ([ADR 0027](adr/0027-release-without-a-tag.md)).

**Before**

1. `version:` in `pubspec.yaml` (e.g. `0.8.0+1`) and the section in `CHANGELOG.md`, which becomes the text of the release, are on `main`. Put the date into the title of the section.
2. *CI*, *Android*, *Remote access*, *Proxmox VE*, *Docker* and *SFTP* are green for this code (step 8 above).

**The release**

3. **Start:** Actions → *Release* → *Run workflow*. Leave the branch at `main`, enter the version (e.g. `0.8.0`), *Run workflow*. The run is from now on about the commit `main` has at this moment; its page shows it.
4. **Approve:** after about 10 minutes of checks the run waits for you (notification, or the page of the run): *Review deployments* → tick `release` → *Approve and deploy*. The GitHub app can do this too. Only now the key is used.
5. **Look at the draft:** Releases → *GATGET Node …* with the label *Draft* → pencil. Compare the certificate fingerprint in the text with the one you noted when you made the key. **Leave tag, target and the box "pre-release" as they are.**
6. **Publish:** *Publish release*. GitHub now makes the tag `v…` at the checked commit, in your name.
7. **Check:** Actions → *Release check* must turn green. It proves that the tag is at the commit that was checked and signed, that files, checksum and signature fit, and that a beta is marked as a pre-release. If it did not start by itself, start it by hand with the version.

**What stops a run:** another branch than `main`; a version other than the one in
`pubspec.yaml`; no section in the changelog; a tag, a draft or a release of this
version that exists already; failing checks or tests; workflows on `main` that
changed since the start; a key other than the one pinned in
`android/release-cert.sha256`; an APK whose certificate does not match.

**Not happy with the draft?** Merge the correction, delete the draft on the page
Releases (pencil or bin; it has no tag, so nothing else has to be cleaned up) and
start again with the same version. A run refuses to continue while the old draft
is there, so the two cannot be mixed up. The new APK has a higher versionCode
and installs over the old one, if you tried that.

**Something is wrong after publishing?** Delete the release and its tag, raise the
version and release again. Do not reuse a version that somebody may have
installed.

Versions 0.x and versions such as `1.0.0-beta.1` are betas: they have "(beta)" in
their title and are marked as pre-releases. The app tells users of a beta about
them (ADR 0030), except 0.8.0, which does not see pre-releases yet.

Optional: Settings → General → *Releases* → immutable releases. GitHub then lets
nobody change the files and the tag of a published release.

## In-app update check

Settings → Updates. Off by default.

- It sends one anonymous request to `api.github.com/repos/GATGET-Security/gatget-node/releases`. An installed beta (0.x or with a label) is told about pre-releases and final versions, a final version only about final ones. Drafts are never considered.
- While the repository is private, GitHub answers with 404 and the app says that no public release is visible. No credentials are ever stored in the app.
- Before offering an installation, the app checks:
  - the SHA-256 against `<apk>.sha256`,
  - the app ID,
  - the higher versionCode,
  - the signing certificate.
- Android's installer then asks for confirmation.

Users can verify a download with `sha256sum -c gatget-node-<version>.apk.sha256`.

## Store readiness checklist (future)

- [ ] Google Play: with Play App Signing, Google signs store builds with its own key, so store installs and sideloaded APKs could not update each other. Decide before the first store release (e.g. register this key as the app signing key).
- [ ] F-Droid metadata (`fastlane/metadata/android/{de,en-US}`)
- [ ] Google Play, VPN: declaration for `VpnService` (remote access to the user's own server), and the use of the VPN in the listing (ADR 0024). The camera needs no declaration, only the privacy policy.
- [ ] Play Store listing, privacy policy URL (the in-app statement exists)
- [ ] iOS: signing, App Store Connect, Face ID string (already in Info.plist)
