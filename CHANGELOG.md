# Changelog

All notable changes to BrewNotifier are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.0] - 2026-12-05

### Added
- Package kinds and pinning. Pinned formulae show as disabled rows marked `(pinned)` and are
  left out of the badge and **Update All**.
- A confirmation alert before upgrading, with **Don't ask again**, and an **Ask before
  upgrading** switch under a new **Upgrades** section in Settings (`confirmBeforeUpgrading`).
- Menu states **Checking…**, **Check failed. See Settings** (with a ` !` badge) and **All
  packages up to date**, a **Last checked** row and an **Update All (N)** item.
- **About BrewNotifier** menu item.
- Overdue checks run when the Mac wakes.
- A prompt when you quit during an upgrade, followed by stopping `brew`.
- App icon.
- `BrewNotifier --version`.
- `scripts/build-app.sh`, used by the Homebrew install, `just serve-release` and `just package`.
- `just bump` and `just release` for versioning and releasing.
- Swift strict concurrency checking on every target.

### Changed
- **Update All** upgrades only the listed packages (not ignored, not pinned), by name, as
  `brew upgrade --formula …` then `brew upgrade --cask …`.
- Single upgrades use `--formula` or `--cask`, so a formula and a cask with the same name are
  never confused.
- The check scheduler was rewritten. Interval waits count from the last scheduled start, and
  changing the schedule always leaves exactly one pending wait.
- Changes to the ignore list apply at once, without a new check.
- Docs and README were brought in line with all of the above.

### Fixed
- The menu no longer says **All packages up to date** before a check has succeeded, or after a
  failed check with no results.
- Quitting during an upgrade no longer leaves `brew` running.
- A failed upgrade now refreshes the list, since some packages may have been upgraded.
- A check that fails after an earlier success is shown in the menu instead of only in Settings.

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

[Unreleased]: https://github.com/volaka/macos-homebrew-plugin/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/volaka/macos-homebrew-plugin/compare/v0.2.0...v1.0.0
[0.2.0]: https://github.com/volaka/macos-homebrew-plugin/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/volaka/macos-homebrew-plugin/releases/tag/v0.1.0
