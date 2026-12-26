# Release and signing

Reasons: [ADR 0010](adr/0010-release-signing.md) (version codes, release
workflow), [ADR 0012](adr/0012-permanent-release-key.md) (the permanent
release key), [ADR 0013](adr/0013-protected-release-path.md) (release
signing only on a separate, protected path),
[ADR 0026](adr/0026-going-public.md) (order of going public),
[ADR 0027](adr/0027-release-without-a-tag.md) (no tag made by hand),
[ADR 0030](adr/0030-betas-are-pre-releases.md) (betas are pre-releases) and
[ADR 0033](adr/0033-automatic-releases.md) (releases without an approval).

## Version codes

`release.yml` computes `versionCode` = minutes since 2026-01-01 UTC at build
time. Every newer release therefore has a higher code than every older one and
installs over it. The application ID `dev.gatget.node` never changes.

## Signing at a glance

- **Public releases** are signed with the **permanent release key** (RSA 4096, PKCS12, alias `gatget`), and only by `release.yml`:
  - started by a new version in `pubspec.yaml` on `main`, or by hand on `main`; never by a tag, another branch or a pull request;
  - for exactly the commit of that push, after all workflows with tests have passed for it in the same run;
  - in separate jobs: the build runs Flutter, Gradle and all packages and has no secrets; the job with the key runs only our scripts, `keytool` and `apksigner`, in the GitHub environment **`release`**, whose secrets GitHub gives to runs of `main` only. No caches, all actions are pinned to a commit;
  - the result is checked as a draft and then published. GitHub makes the tag at that commit.
- `tool/release/sign_apk.sh` decodes the key into a private temporary directory only inside that step, deletes it afterwards (also on failure), checks the key against the pin in `android/release-cert.sha256` before signing and verifies the APK's certificate after signing.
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

6. **Turn on the protections:** `tool/release/protect_repository.sh`. What it sets, and how to do the same in the browser, is in [Settings on GitHub](#settings-on-github).
7. **Store the signing secrets:** `tool/release/set_github_secrets.sh`. It asks for the password once, checks it against the keystore, shows the fingerprint and asks before uploading. It refuses an unprotected environment.
8. **Tests:** the workflows *CI*, *Android*, *Remote access*, *Proxmox VE*, *Docker*, *SFTP* and *Shares* must be green for the code of the release. A result counts as long as nothing it tests has changed since.
9. **Publish the release** (section "Publishing a release"), from here on in a browser.
10. Install the APK from the release page on a phone (uninstall a test build first), then check Settings → App updates.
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
- **Separation:** the secrets live only in the `release` environment. `ci.yml`, pull requests and agent branches never reference them, and the environment's branch rules refuse runs from other refs. `check_workflows.py` finds a workflow that uses them by mistake. The build, which runs foreign code, never sees them.
- **Logs:** GitHub masks secret values. The scripts print only the public fingerprint, the certificate DN and the versionCode.
- **Artifacts:** the release gets only the APK and its checksum. Between the jobs lies the APK with a debug signature, for one day; Android refuses it as an update. There is no key export.
- **CI runner:** the key exists only within the signing step, in a directory with mode 0700, and is removed by a trap. Passwords reach `keytool` and `apksigner` only through the environment of that step.
- **Leaked key:** others could sign APKs that install as updates. Create a new key, publish the new fingerprint, and rotate (APK Signature Scheme v3, `apksigner rotate`) or ask users to reinstall.

### What has been tested

The scripts run in the workflow *Android* with a throw-away key made for that
run: a wrong key is refused, the right one signs the APK, the certificate is
verified, no key file is left behind, and the app starts on an emulator.
`release.sh` with every reason to stop, and `check_workflows.py`, run against an
imitation of GitHub with every push (`tool/release/test_release.sh`).

### If something goes wrong

| Message | Cause and fix |
|---|---|
| `Secret … is not set` (release) | Step 7 is missing or incomplete, or the run is not in the `release` environment. |
| `Cannot open the release key` | Wrong password or alias in the secrets. Run step 7 again. |
| `The key in the secrets … is not the one pinned` | Pin and secrets belong to different keys. Compare the fingerprints. |
| `APK certificate … does not match` | Should not happen. Nothing is uploaded. Report it. |
| `The repository is not protected as it has to be` | A setting on GitHub is missing or was loosened; the message names it. See [Settings on GitHub](#settings-on-github), then *Re-run all jobs*. |
| Check *Release process* waits | The pull request changes the release process. The owner looks at it and approves: *Review deployments* → `release-process`. |
| Phone: "App not installed" | A build signed with the other key is installed. Uninstall it first. |

## Settings on GitHub

The automatic releases rely on settings that no workflow and no agent changes.
Each release run looks at them first and stops if one is missing. What it may
not read is marked with \*; `protect_repository.sh --check` shows that too.

**The first time:** steps 1 to 5 in the browser come before the pull request of
the automatic releases (ADR 0033), whose check needs them. Step 6 comes after it
is merged: with the former workflow, a run without the approval would give the
key to the whole build. The script refuses to run before that.

With the command line, on a computer where `gh` is logged in as the owner, from
a fresh clone:

```bash
gh repo clone GATGET-Security/gatget-node && cd gatget-node
tool/release/protect_repository.sh
```

Or in the browser, also on a phone, under
[Settings](https://github.com/GATGET-Security/gatget-node/settings). Keep the
order: the approval of each run goes last, when everything else stands.

1. *Environments* → *New environment* → name `release-process` → tick *Required reviewers*, enter your account → *Save protection rules*. Leave *Prevent self-review* off. No secrets here.
2. *Rules* → *Rulesets* → `main` → *Require status checks to pass* → *Add checks* → `Release process` (source: GitHub Actions) → *Save changes*. The bypass list stays empty\*.
3. *Rules* → *Rulesets* → `release tags`: empty the *Bypass list*\*, untick *Restrict creations*, leave *Restrict updates* and *Restrict deletions* on → *Save changes*.
4. *General* → *Releases* → tick *Enable release immutability*\*.
5. *Environments* → `release` → *Deployment branches and tags*: *Selected branches and tags*. Remove the entry `v*`, so that only the branch `main` is left.
6. Same page: untick *Required reviewers* → *Save protection rules*.

`tool/release/protect_repository.sh --check` shows the state of all of them,
with those for Actions (read-only token, approval of workflows from outside),
private reports and secret scanning.

## Publishing a release

Nobody has to do anything on GitHub ([ADR 0033](adr/0033-automatic-releases.md)).

1. A pull request raises `version:` in `pubspec.yaml` (e.g. `0.9.1+3`; the number after `+` grows too) and puts the version and the date over the section in `CHANGELOG.md`, which becomes the text of the release.
2. When it is merged, *Release* starts by itself for that commit of `main`: settings, all tests, build, signature, draft, publication, a look from outside. It takes about 45 minutes. Without a new version it does nothing.
3. The release is public when the run is green.

**What stops a run:** a missing setting; a tag or release of this version, or a
newer one; no section in the changelog; any failing test; workflows on `main`
that changed since the start; an APK that is not the one that was built, or has
another ID, version or versionCode; a key other than the pinned one; a draft
that GitHub made differently.

**After a failure:** if the cause was outside (a download, an emulator), run the
failed jobs again, within a day (after that the APK is gone: run all jobs again).
Otherwise merge the correction and start *Release* by hand on
`main`. The version stays the same as long as it was not published; the draft of
the failed run is replaced.

**Something is wrong after publishing?** A published version is never changed,
deleted or published again. Correct it and release the next version.

**Betas and final versions.** Versions 0.x and versions such as `1.0.0-beta.1`
are betas: they have "(beta)" in their title and are marked as pre-releases. The
app tells users of a beta about them (ADR 0030), except 0.8.0, which does not see
pre-releases. A final version is refused until `tool/release/channel` says
`stable`. Only the owner decides that, and the check *Release process* asks.

**Changes of the release process** (`.github/`, `tool/release/`,
`android/release-cert.sha256`) wait in their pull request for the owner's
approval in the environment `release-process`. This guards against mistakes, not
against intent: a pull request runs its own copy of that check, so a change of
`release-process.yml` itself deserves a close look
([ADR 0033](adr/0033-automatic-releases.md#consequences)).

## In-app update check

Settings → App updates. Off by default.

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
