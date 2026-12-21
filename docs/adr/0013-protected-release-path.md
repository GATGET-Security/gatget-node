# 0013 – Release signing only on a separate, protected path

**Status:** Accepted · **Date:** 2026-12 · Supersedes the "one key signs every APK" part of [0012](0012-permanent-release-key.md)

## Context

ADR 0012 planned to sign every APK, CI builds included, with the permanent
release key, stored as repository secrets. That puts the key within reach of
every workflow run, including runs on agent branches, and makes ordinary
development builds depend on it.

The owner decided on 2026-12-21:
- set up the permanent release key later, not now;
- keep development builds and agent branches free of any dependence on it;
- prepare a separately protected path that signs only explicitly approved builds;
- meanwhile keep existing test installs updatable with the old test key while it exists;
- export, create, upload or rotate no keys and change no secrets.

## Decision

- **Development builds** (`ci.yml`, all branches) are signed only with the transitional test key from the branch's Actions cache, verified against `android/test-cert.sha256`. `ci.yml` references no signing secret. If the cache entry is gone, the build fails instead of creating a new key, because a new key would break updates silently.
- **Release builds** come only from `release.yml`:
  - `workflow_dispatch` only (no tag or push trigger), with the tag entered twice;
  - job environment `release`; the four signing secrets are environment secrets there, so other workflows cannot read them. The owner configures required reviewers and restricts the environment to the default branch and `v*` tags;
  - the tag must match `pubspec.yaml` and be on the default branch; the key must match `android/release-cert.sha256`; `apksigner` must confirm a non-debug signature with that certificate;
  - the result is a draft release that the owner publishes.
- `tool/release/set_github_secrets.sh` writes environment secrets and refuses to run if the environment does not exist.
- Key properties and the creation script stay as in ADR 0012.

## Consequences

- No CI or agent run can sign with the release key, and none needs it.
- Test builds and release builds have different signers: moving a phone from one to the other needs one reinstall. Within each track, updates work.
- The test key's cache entry expires after 7 days without a CI run on the branch. Until the release key exists, that is the main risk to update continuity; it is listed as validation debt.
- Required reviewers for environments in private repositories depend on the GitHub plan. Without them, the environment's branch and tag rules and the manual dispatch with confirmation still apply.
