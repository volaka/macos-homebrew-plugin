# Homebrew commands

BrewNotifier does its work by running your installed `brew`.

| Action | Command |
|---|---|
| Any check | `brew outdated --json=v2` |
| Clicking a formula | `brew upgrade --formula <name>` |
| Clicking a cask | `brew upgrade --cask <name>` |
| **Update All** | `brew upgrade --formula <names…>`, then `brew upgrade --cask <names…>` |

The `--formula` or `--cask` flag means a formula and a cask with the same name are never
confused. **Update All** passes the name of every listed package that is not pinned. A step
with no packages is skipped, and if there are none at all, `brew` is not run. If the formula
step fails, the cask step still runs and the failure is reported at the end.

## Which `brew` is used

The first that exists of:

1. `/opt/homebrew/bin/brew` (default on Apple silicon)
2. `/usr/local/bin/brew` (default on Intel)

## Homebrew behaviour that applies

- Homebrew may update itself before a check or upgrade.
- Upgrades may include related packages and a cleanup of old versions.
- A package can still be upgraded as a dependency of another one, even if you ignore it.
- Pinned formulae are not upgraded. Homebrew reports them as outdated, and BrewNotifier
  shows them as disabled rows.
- Some casks are only reported as outdated with greedy mode. See
  [Include self-updating casks](../how-to/troubleshoot.md#include-self-updating-casks).
- Settings in Homebrew's `brew.env` files apply. Variables exported in your shell profile
  do not reach an app started at login.

These behaviours belong to Homebrew and can change between its versions. See `man brew`.
