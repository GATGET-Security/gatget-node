# 0030 – Betas are pre-releases, and the update check finds them

**Status:** Accepted · **Date:** 2026-12 · Supersedes the last point of the decision in [0027](0027-release-without-a-tag.md) about versions 0.x, and the request named in [0011](0011-update-check-and-key-continuity.md)

## Context

0.8.0 is a beta by its title only. On GitHub it looks like a final version.
The reason was the update check: it asked for `releases/latest`, and GitHub
leaves pre-releases out there.

## Decision

- **Versions 0.x and versions with a label (`1.0.0-beta.1`) are marked as pre-releases on GitHub.** The release script sets the mark, reads it back in the draft and checks it again after the publication.
- **The update check reads the list of releases** (`GET /repos/…/releases`, one anonymous request as before) and takes the highest version that is meant for the installed one:
  - a beta is told about betas and final versions;
  - a final version is told about final versions only.
- **No new setting.** Who installed a beta wants the next one; the switch for the check stays the only one, and stays off by default.

All checks before an installation are unchanged: checksum, app ID, versionCode
and certificate.

Rejected: a choice between "stable" and "beta" in the settings, as long as
there is no stable version to choose.

## Consequences

- **0.8.0 still asks for `releases/latest`** and does not see 0.9.0. Its users have to install 0.9.0 by hand once; from then on the check works again.
- GitHub shows 0.8.0 as "Latest" until the first final version.
- The check sees the 30 newest releases, which is enough as long as only the newest is of interest.
