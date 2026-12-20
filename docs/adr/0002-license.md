# 0002 – Apache-2.0 for code, trademarks reserved

**Status:** Accepted, pending confirmation by the project owner · **Date:** 2026-12

## Context

The goal is a long-term public open-source project under the GATGET brand.
It needs to:

- be distributable through Google Play, F-Droid and later the Apple App Store
- allow companies and individuals to contribute
- protect the brand

The considered options:

| License | Pros | Cons |
|---|---|---|
| AGPL-3.0 / GPL-3.0 | Strong copyleft | Friction with the App Store; would invite copying from AGPL clients, which we deliberately avoid |
| MIT | Simplest | No patent grant, no explicit trademark clause |
| **Apache-2.0** | Permissive, explicit patent grant, §6 excludes trademarks, App Store compatible, compatible with all our dependencies (MIT/BSD) | Allows proprietary forks |

## Decision

- **Apache-2.0** for all code.
- The name "GATGET", "GATGET Node" and the logo are reserved trademarks (`TRADEMARKS.md`).
- No code from GPL/AGPL projects may enter the repository.

## Consequences

- Forks must rebrand (new name, icon and application ID).
- If the owner prefers copyleft, switching to MPL-2.0 or GPL-3.0 is still possible while all copyright holders agree. Decide before external contributions arrive.
