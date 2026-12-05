# BrewNotifier

BrewNotifier is a macOS menu bar app that shows which Homebrew formulae and casks are
outdated, and lets you upgrade them from the menu.

![BrewNotifier menu with the list of outdated packages](images/main-menu-with-submenu.png){ width="520" }

## What it does

- Shows the number of available updates next to a mug icon in the menu bar
- Lists formulae and casks with their installed and latest versions
- Filters the list as you type
- Upgrades one package or all of them, with live `brew` output
- Checks every few minutes or hours, or once a day
- Hides packages you choose to ignore
- Keeps a daily log of checks and upgrades

## Requirements

- macOS 13 (Ventura) or later
- [Homebrew](https://brew.sh) in its standard location (`/opt/homebrew` or `/usr/local`)
- To build it: Git and Swift 5.9 or later (Xcode or its Command Line Tools)

There is no prebuilt download. You build BrewNotifier from source, which the tutorial walks you through.

## Where to go

| If you want to… | Read |
|---|---|
| Learn the app from the beginning | [Tutorial](tutorials/first-upgrade.md) |
| Get a specific job done | [How-to guides](how-to/run-at-login.md) |
| Look up a menu item, setting, file or message | [Reference](reference/menu.md) |
| Understand why it behaves as it does | [Explanation](explanation/checking-and-scheduling.md) |
