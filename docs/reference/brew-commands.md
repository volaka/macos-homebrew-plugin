# Homebrew commands

BrewNotifier does its work by running your installed `brew`.

| Action | Command |
|---|---|
| Any check | `brew outdated --json=v2` |
| Clicking a package | `brew upgrade <name>` |
| **Update All** | `brew upgrade` |

## Which `brew` is used

The first that exists of:

1. `/opt/homebrew/bin/brew` (default on Apple silicon)
2. `/usr/local/bin/brew` (default on Intel)

## Homebrew behaviour that applies

- Homebrew may update itself before a check or upgrade.
- Upgrades may include related packages and a cleanup of old versions.
- Pinned packages are not upgraded.
- Some casks are only reported as outdated with greedy mode. See
  [Include self-updating casks](../how-to/troubleshoot.md#include-self-updating-casks).
- Settings in Homebrew's `brew.env` files apply. Variables exported in your shell profile
  do not reach an app started at login.

These behaviours belong to Homebrew and can change between its versions. See `man brew`.
