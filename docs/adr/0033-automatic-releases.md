# 0033 – Releases without a manual approval

**Status:** Accepted · **Date:** 2026-12 · Supersedes the approval, the manual start and the manual publication in [0013](0013-protected-release-path.md) and [0027](0027-release-without-a-tag.md)

## Context

The owner decided on 2026-12-24 that development runs on its own up to the
publication: finished blocks are tested, merged and released without waiting
for a tap. Only a final version and changes of the release process itself stay
the owner's decision.

Until now two taps stood between a mistake and the users: the approval of the
signing job and the publication of the draft. What they really checked was that
the tests are green, the commit is the right one and the files fit. A machine
does that better. What they also did was to keep code from `main` away from the
key until somebody had looked. That needs a replacement.

Found while looking at it:

- The key was in the environment of the whole build. Gradle, Flutter and every package that runs code while building could have read it.
- The environment `release` also accepted tags `v*`. Only the rule that tags are made by administrators kept a changed workflow on a tag away from the key.
- GitHub gives a workflow's token no way around a rule that forbids making tags, so with that rule no workflow can publish.
- `pull_request_target`, which would run a check with the rules of `main`, is blocked by default in public repositories since December 2026, for good reasons.

## Decision

- **A new version in `pubspec.yaml` on `main` is the release order.** `release.yml` starts with that push (or by hand, on `main` only) and does nothing if the version is released.
- **All workflows with tests run inside the release run, for exactly its commit.** One red job, and nothing is signed.
- **Building and signing are separate jobs.** The build has no secrets. The job with the key does not run Flutter, Gradle or packages: only GitHub's checkout, our scripts, `keytool` and `apksigner`. It takes the APK into a directory of its own, outside of the checkout, by the checksum of the build job and checks application ID, version and versionCode.
- **Only runs of `main` get the key,** not tags, not other branches, not pull requests. `main` takes changes only through pull requests with green checks, without exceptions.
- **The run checks these settings itself** before it signs, twice. If somebody loosens them, releases stop.
- **Changes of the release process wait for the owner:** a pull request that touches `.github/`, `tool/release/` or the pinned certificate needs a tap in the environment `release-process`, which has no secrets. The check is required for `main`.
- **`check_workflows.py` runs with every push** and allows only what it lists: events, rights, environments, pinned actions, and exactly the commands of the job with the key.
- **Published releases are never changed.** Tags `v*` can be moved or deleted by nobody, and immutable releases lock the files. A mistake gets a new version. Making a tag is no longer forbidden: it gives access to nothing any more, and a tag that exists stops the release.
- **Betas only,** until the owner changes `tool/release/channel` to `stable`, which is part of the release process.
- **No new token.** One job may write contents, with the token of the run, as before.

Rejected: a personal access token or a deploy key that may make tags (more to
protect, valid beyond the run); an exception from the rules for GitHub's own
app (every workflow would have it); a required review for every pull request
(there is one account, and nobody can approve their own).

## Consequences

- **What is on `main` with a new version reaches users of the beta without anybody looking.** Android still asks each of them before it installs. The tests are now the only thing between a mistake and them.
- **Whoever may merge controls the releases, and that is the owner's account.** Agents work with it. The approval for the release process and `check_workflows.py` stop mistakes, not intent: a pull request runs its own copy of both, so one that rewrites them could pass, and a stolen account can approve anyway. People from outside cannot merge, and their pull requests never get secrets. A real barrier would be a second account that has to approve, or signing in a repository that only the owner can write to.
- A package can still put something bad into the APK while building; it cannot get the key any more. Packages are pinned by `pubspec.lock`, additions need a reason (ADR 0004).
- A release takes as long as the slowest tests, about 45 minutes, and an unreliable test holds it up. Failed jobs can be run again.
- The owner has to change some settings once ([release.md](../release.md#settings-on-github)).
