# Changelog

All notable changes to BrewNotifier are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.2.0]

### Changed
- Checking for updates no longer hangs when `brew` prints a large amount of output.
- Failures show the real error message from `brew` instead of a generic one.
- Cancel now stops the running `brew` process.
- Only one `brew` operation runs at a time.
- Upgrade output is streamed to the progress window one whole line at a time.
- Dependabot configuration and CI permissions were fixed.

## [0.1.0]

First tagged version.

### Added
- Menu bar app that shows outdated Homebrew formulae and casks.
- Search field in the menu to filter packages.
- Upgrade a single package or all packages, with progress.
- Check schedules: every N minutes or once a day at a set time.
- Ignore list for packages you do not want to be told about.
- Log files in `~/Library/Logs/BrewNotifier`.
- Installation through the `volaka/tap` Homebrew tap.

[Unreleased]: https://github.com/volaka/macos-homebrew-plugin/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/volaka/macos-homebrew-plugin/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/volaka/macos-homebrew-plugin/releases/tag/v0.1.0
