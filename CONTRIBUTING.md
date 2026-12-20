# Contributing to GATGET Node

Thanks for helping! Bug reports, translations, design feedback and code are
all welcome.

## Getting started

1. Install Flutter 3.50.x (stable) and run `flutter pub get`.
2. Read [AGENTS.md](AGENTS.md). It contains the project rules and all commands.
3. Run `flutter test`. Everything must pass without a Proxmox server.

The demo mode is the fastest way to work on UI. It simulates a realistic
homelab, including tasks, backups and a shell.

## Pull requests

- Keep changes focused, with one topic per PR.
- Run `dart format lib test tool`, `flutter analyze` and `flutter test` before pushing. CI checks the same.
- Add or update tests for logic changes. Add widget tests for new screens.
- Every new user-facing string goes into **both** `lib/l10n/app_en.arb` and `lib/l10n/app_de.arb`. Then run `flutter gen-l10n` and commit the generated files.
- Document significant decisions as an ADR in `docs/adr/`.
- **Never** include real hostnames, IPs, tokens or passwords in code, tests, screenshots or issues.

## Translations

Translations live in `lib/l10n/app_<lang>.arb`. To add a language:

1. Copy `app_en.arb` and translate the values.
2. Keep the placeholders (`{name}`) and ICU plural syntax unchanged.
3. Add the language code to `AppSettings.supportedLanguages`.

## Code of conduct

Be kind and constructive. Harassment of any kind is not tolerated.
