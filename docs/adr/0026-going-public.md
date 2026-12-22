# 0026 – Going public: order of the steps, end of the test key

**Status:** Accepted · **Date:** 2026-12 · Supersedes the parts of [0013](0013-protected-release-path.md) about development builds and about when the environment is set up

## Context

The owner decided on 2026-12-22 to make the repository public before the first
release. The free minutes for private repositories are used up, and the
remaining tests on emulators need GitHub Actions.

- GitHub Free offers environments with required reviewers and rulesets only for public repositories. The signing secrets can therefore not be protected before the switch.
- The transitional test key is in the Actions caches. In a public repository anybody can read them through a pull request.

## Decision

- **The key first, its secrets last.** The owner creates and backs up the release key on their own computer while the repository is private. Only its public fingerprint goes into the repository. The secrets are stored after the switch, once the environment is protected. `set_github_secrets.sh` refuses an environment without required reviewers and branch rules.
- **The test key ends.** `ci.yml` no longer restores it, `android/test-cert.sha256` is gone, and the owner deletes all caches before the switch. CI still builds the APK of every push, with a key made up for the run, and offers it to nobody.
- **The protections are a script,** `protect_repository.sh`, so that they are complete and can be checked. The rulesets are in `.github/rulesets/`. It refuses to go on while a cache of the test key is left.
- **`main`** takes changes only through pull requests with a green check, without exceptions. **Tags `v*`** can only be created, moved or deleted by an administrator.

## Consequences

- An installed test build cannot be updated to the first release: it has to be uninstalled once, and its servers entered again.
- Test builds for phones no longer exist. A build for testing on a phone is a pre-release (`v0.9.0-beta.1`) through the release workflow.
- Between the switch and the script, the repository is public without rules. Only people with write access could change it in that time, and there is no secret in it.
