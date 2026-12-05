# BrewNotifier

A macOS menu bar app that tracks outdated Homebrew packages and lets you upgrade them without leaving the menu bar.

**[User documentation](https://volaka.github.io/macos-homebrew-plugin/)**: tutorial, how-to guides, reference and explanation.

## Screenshots

| Menu bar | Main menu | Package list |
|---|---|---|
| ![Top bar](images/top-bar.png) | ![Main menu](images/main-menu.png) | ![Menu with submenu](images/main-menu-with-submenu.png) |

## Features

- **Badge count** on the menu bar icon showing how many packages can be upgraded (pinned and ignored ones are not counted; ` !` means the last check failed)
- **Package list** with formulae and casks grouped separately, showing installed → latest version
- **Pinned packages** shown as disabled rows marked `(pinned)`
- **Search** to filter packages by name, live as you type
- **Menu states**: **Checking…**, **Check failed. See Settings**, **All packages up to date** (only after a successful check) and a **Last checked** time
- **Check Now** opens a popup with live `brew outdated` output and a summary when done
- **Upgrade individual packages** with `brew upgrade --formula|--cask <name>` and live output
- **Update All (N)** upgrades only the listed packages by name (not ignored, not pinned), formulae first and then casks
- **Confirmation** before an upgrade, with a **Don't ask again** box (**Ask before upgrading** in Settings)
- **Auto-refresh** after any upgrade completes
- **Scheduled checks**, either every N minutes or daily at a set hour, with an overdue check run when the Mac wakes
- **Ignored packages**, hidden immediately when you change the list in Settings
- **Quit protection**: quitting during an upgrade asks first, then stops `brew`
- **About BrewNotifier** and `BrewNotifier --version`

See the [CHANGELOG](CHANGELOG.md) for what changed in each release.

## Requirements

- macOS 13 (Ventura) or later
- [Homebrew](https://brew.sh) installed

## Install

```bash
brew install volaka/tap/brewnotifier
brew services start volaka/tap/brewnotifier
```

Homebrew builds the app on your Mac with `scripts/build-app.sh`, so Xcode is required.

## Build & Run

```bash
swift build
.build/debug/BrewNotifier
```

## Test

```bash
swift test
```

## Run at Login

### Option A — `just serve-release` (recommended)

Builds a release binary, assembles the `.app` bundle, installs it to `/Applications`, and registers a LaunchAgent so BrewNotifier starts automatically at login:

```bash
just serve-release
```

To stop and unregister:

```bash
just unserve
```

### Option B — Manual LaunchAgent setup

If you already have the app installed at `/Applications/BrewNotifier.app`:

```bash
mkdir -p ~/Library/LaunchAgents
cat > ~/Library/LaunchAgents/com.volaka.BrewNotifier.plist << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.volaka.BrewNotifier</string>
    <key>ProgramArguments</key>
    <array>
        <string>/Applications/BrewNotifier.app/Contents/MacOS/BrewNotifier</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <false/>
    <key>StandardOutPath</key>
    <string>/Users/YOUR_USERNAME/Library/Logs/BrewNotifier/launchagent.log</string>
    <key>StandardErrorPath</key>
    <string>/Users/YOUR_USERNAME/Library/Logs/BrewNotifier/launchagent.log</string>
</dict>
</plist>
EOF

launchctl load ~/Library/LaunchAgents/com.volaka.BrewNotifier.plist
```

Replace `YOUR_USERNAME` with your macOS username. To disable:

```bash
launchctl unload ~/Library/LaunchAgents/com.volaka.BrewNotifier.plist
```

## Project Structure

```
Sources/
  BrewNotifierCore/        # Library: business logic, testable
    AppSettings.swift      # UserDefaults-backed settings
    BrewLock.swift         # One brew operation at a time
    BrewService.swift      # Runs brew outdated --json=v2
    DailySchedule.swift    # Wall-clock daily schedule helper
    LogService.swift       # Daily activity log
    MenuState.swift        # Menu titles, badge, Update All plan, confirmation text
    Models.swift           # BrewPackage, BrewCask, PackageKind, PackageMenuInfo
    ProcessRunner.swift    # Subprocess output streaming and cancellation
    UpdateChecker.swift    # Scheduler, check state, ignore list filtering
    UpgradeService.swift   # Runs brew upgrade --formula|--cask <names>
    Version.swift          # AppVersion.current, set by `just bump`
  BrewNotifier/            # Executable: AppKit UI
    App.swift              # Entry point, --version, wake and quit handling
    StatusBarController.swift
    StatusBarController+Actions.swift
    CheckNowWindowController.swift
    UpgradeWindowController.swift
    SettingsView.swift
    Info.plist
Tests/
  BrewNotifierTests/       # Unit tests
packaging/
  AppIcon.icns             # App icon
scripts/
  build-app.sh             # Assembles and ad-hoc signs BrewNotifier.app
  make-icon.swift          # Draws the icon (just icon)
  com.volaka.BrewNotifier.plist.template
```

## Releasing

`just bump X.Y.Z` sets the version in `Info.plist` and `Version.swift`. Add a `## [X.Y.Z]`
section to `CHANGELOG.md`, merge to `main`, then `just release X.Y.Z` tags, publishes the
GitHub release and updates the Homebrew tap.

The documentation site is published by `just release` as its last step, so edits to `docs/` on
`main` appear with the next release. To publish them sooner, run `gh workflow run docs.yml --ref main`.
To preview it locally:

```sh
python3 -m venv .venv && .venv/bin/pip install -r requirements-docs.txt
.venv/bin/zensical serve
```

## Settings

Open Settings from the menu bar (⌘,):

- **Mode**: every interval (every N minutes) or once daily
- **Check every**: 15 minutes, 30 minutes, 1 hour, 2 hours or 6 hours (interval mode)
- **Start at**: hour of day for daily checks (for example 9 AM)
- **Ignored Packages**: names hidden from the list, applied immediately
- **Ask before upgrading**: confirm before an upgrade or Update All (on by default; key `confirmBeforeUpgrading`)
- **Logs**: retention in days and **Open in Finder**
- **Check Now**: run a check without a window
