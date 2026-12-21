# 0017 – Eight languages, translated at build time

**Status:** Accepted · **Date:** 2026-12

## Context

The app was German and English only. More languages were requested: French,
Brazilian Portuguese, Spanish, Russian, simplified Chinese and Indonesian.

## Decision

1. One ARB file per language in `lib/l10n/`, complete at any time. There is
   no translation service at run time.
2. File names use the bare language code. `pt` is Brazilian Portuguese and
   `zh` is simplified Chinese. A system set to another variant (Portugal,
   Taiwan) gets the closest file rather than English.
3. The app follows the system language list; English is used when none of
   the user's languages is supported. A manual choice wins.
4. `test/l10n/translations_test.dart` checks for every language: same keys
   as English, same placeholders, all plural categories of the language, no
   sentence left in English. Layout tests cover the languages with the
   longest texts.
5. English and German are maintained by the project. The other languages
   were machine-assisted and need a review by native speakers.

## Consequences

- A new string must be added in eight files, or the tests fail.
- Texts that come from Proxmox or a managed system (task logs, package
  descriptions, errors) stay in their original language.
