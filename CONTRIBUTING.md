# Contributing to Pocket Time

[한국어](CONTRIBUTING.ko.md) · **English** · [日本語](CONTRIBUTING.ja.md) · [Back to Pocket Time](README.md)

Reproducing a bug or improving a single translation helps. You can open an issue or a pull request (PR) in English, Korean, or Japanese.

## Help without writing code

- [Search existing issues](https://github.com/h0ng95/pocket-time/issues). If someone reported the same problem, add your reproduction steps or results from another device.
- [Report a bug](https://github.com/h0ng95/pocket-time/issues/new?template=bug.yml) with the app version, OS, display language, steps, and expected and actual results. For Pokémon data corrections, include the game version and a link to your source.
- [Suggest a feature](https://github.com/h0ng95/pocket-time/issues/new?template=feature.yml) by describing when you ran into the problem. Discuss larger changes such as a new AI integration, XP rules, or a save format change before implementing them.

**Issues and PRs are public.** Use invented timestamps and counts to reproduce AI usage problems. Keep real logs, conversations, workplace code, credentials, saves, and backups private. Hide account names and folder paths in screenshots.

## Send your first PR

1. [Fork the repository](https://github.com/h0ng95/pocket-time/fork), clone your fork, and create a branch from the latest `main`. To keep your email private, [configure your GitHub commit address](https://docs.github.com/en/account-and-profile/how-tos/email-preferences/setting-your-commit-email-address) before committing.
2. Keep each PR focused on one change. Preserve placeholders such as `{0}` and `{1}` in [UI translations](lib/messages.dart). See the [localization notes](docs/DEVELOPMENT.md#표시-언어와-번역) or the [synthetic AI usage tests](test/ai_usage_test.dart) for examples.
3. For code, run the checks below and add tests for changed behavior. For UI changes, check all three languages for clipped text. For documentation, preview the pages and test the links.
4. Push your branch to your fork and open a PR against `main` in `h0ng95/pocket-time`. Explain why you made the change, how you verified it, and link any related issues. First-time contributors may need approval before CI runs. The repository owner **@h0ng95** reviews and merges contributions.

## Local checks

Run these commands from the project root with [FVM](https://fvm.app/) and the [pinned Flutter version](.fvmrc). See the [Windows and macOS setup instructions](README.md#run-from-source).

```sh
fvm install
fvm flutter pub get --enforce-lockfile
fvm flutter analyze --no-pub
fvm flutter test --no-pub
```

## Contribution terms

Submit only work you have the right to contribute. You retain your copyright and grant the project and other users permission to modify and share your code and documentation text under the [Pocket Time Noncommercial License](LICENSE).

Include the license and copyright notices when sharing the code, and identify any changes you made.

Noncommercial changes and sharing are welcome. You may use the timer personally at work. Selling the software, earning ad revenue from it, bundling it in commercial products or services, and deploying it as an internal organizational tool are prohibited. Pokémon materials and third-party libraries remain subject to their own terms. Leave out artwork, audio, fonts, and data you lack permission to redistribute.
