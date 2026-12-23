# 0027 – Releases without a tag made by hand

**Status:** Accepted · **Date:** 2026-12 · Supersedes the part of [0013](0013-protected-release-path.md) about the tag

## Context

Until now a release began with a tag pushed from a computer. The owner mostly
works on a phone, where neither git nor the GitHub CLI is at hand. The
protections must stay: rules for `main` and `v*` tags, the protected signing
environment, the owner's approval of each run and of the publication.

What GitHub does (REST documentation, and the CLI's own help):

- A release can name a commit as its target. GitHub makes the tag there if it does not exist yet; if it exists, the target is ignored.
- A draft has no tag; it is made on publication, in the name of the person who publishes.
- The token of a workflow may not name a commit whose `.github/workflows/` differ from those of the default branch.

## Decision

- **The commit is the one `main` had when the run was started** (`github.sha`). GitHub fixes it, both jobs use it, and a rerun keeps it. The owner enters only the version; it must be the one in `pubspec.yaml`.
- **The workflow makes no tag.** The draft names the full commit. Only the owner's publication makes the tag, and the rule for `v*` tags allows that only to administrators; the token of the workflow is not one.
- **An existing tag stops the run,** at the start, before the key is used and before the draft is made. Otherwise GitHub would silently use its commit.
- **Before the key is used** the run also stops if there is a draft or release of this version, or if the workflows on `main` have changed since the start.
- **The draft is read back:** target, files and checksums must be as intended.
- **After the publication** `release-check.yml` looks from outside: a successful release run on `main` must belong to the commit of the tag, and files, checksum and certificate must fit.
- **No stored token.** Only the one GitHub makes for each run; write access has only the job behind the approval.
- **Versions 0.x carry "(beta)" in the title.** They are not marked as pre-releases, which the update check would not see.

The logic is in `tool/release/release.sh`, tested in CI by `test_release.sh`.

Rejected: a workflow that pushes the tag (needs a hole in the rule for tags),
a personal access token or a GitHub App key as a secret (more to protect, and
valid beyond the run), publishing right after the approval (the owner would not
see the result first).

## Consequences

- A release needs a browser only: start, approve, publish.
- The page for editing a draft lets the owner change tag and target. The check afterwards notices a wrong one, but only then.
- If `main` gets other workflows while a run waits for its approval, the run has to be started again.
- The checks after publication may not start by themselves if GitHub does not announce the release to workflows; they can be started by hand.
