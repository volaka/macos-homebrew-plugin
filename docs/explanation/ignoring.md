# What ignoring means

## A display filter

The ignore list removes names from BrewNotifier's results after Homebrew reports them.
Ignored packages don't appear in the menu or count towards the number. Homebrew itself
knows nothing about the list.

That is why:

- **Update All** upgrades ignored packages. It runs `brew upgrade` with no list of names.
- Upgrading another package can upgrade an ignored one if Homebrew needs to.
- Terminal commands are unaffected.
- A change to the list shows after the next check.

## Ignoring compared with pinning

| | Ignore (BrewNotifier) | Pin (Homebrew) |
|---|---|---|
| Hides it from BrewNotifier | Yes | No |
| Keeps it from being upgraded | No | Yes |
| Affects Terminal | No | Yes |

Use **ignore** for noise you don't want to see, **pin** for a version you need to keep,
and both for a version you need to keep and don't want to be reminded about.

Holding a package back also holds back its fixes, including security fixes, so review
your pins from time to time.
