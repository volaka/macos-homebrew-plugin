# BrewNotifier

BrewNotifier is a macOS menu bar app that shows which Homebrew formulae and casks are
outdated, and lets you upgrade them from the menu.

![BrewNotifier menu with the list of outdated packages](images/main-menu-with-submenu.png){ width="520" }

## What it does

- Shows the number of available updates next to a mug icon in the menu bar
- Lists formulae and casks with their installed and latest versions
- Shows pinned packages as disabled rows, and leaves them out of the count
- Filters the list as you type
- Upgrades one package, or everything listed, with live `brew` output
- Asks before upgrading, unless you turn that off
- Checks every few minutes or hours, or once a day, and catches up after your Mac wakes
- Shows when the last check succeeded
- Hides packages you choose to ignore, straight away
- Keeps a daily log of checks and upgrades

## Requirements

- macOS 13 (Ventura) or later
- [Homebrew](https://brew.sh) in its standard location (`/opt/homebrew` or `/usr/local`)
- [Xcode](https://developer.apple.com/xcode/), because Homebrew builds the app on your Mac

## Install

```bash
brew install volaka/tap/brewnotifier
brew services start volaka/tap/brewnotifier
```

There is no prebuilt download. Homebrew builds the app with `scripts/build-app.sh`. The [tutorial](tutorials/first-upgrade.md) walks you through these steps.

## Where to go

| If you want to… | Read |
|---|---|
| Learn the app from the beginning | [Tutorial](tutorials/first-upgrade.md) |
| Get a specific job done | [How-to guides](how-to/run-at-login.md) |
| Look up a menu item, setting, file or message | [Reference](reference/menu.md) |
| Understand why it behaves as it does | [Explanation](explanation/checking-and-scheduling.md) |
