# What ignoring means

## A display filter

The ignore list removes names from BrewNotifier's results after Homebrew reports them.
Ignored packages don't appear in the menu or count towards the number. Homebrew itself
knows nothing about the list.

That is why:

- **Update All** passes Homebrew the names of the packages in the list, so it leaves ignored
  ones alone.
- Upgrading another package can still upgrade an ignored one, if Homebrew needs it as a
  dependency.
- Terminal commands are unaffected.
- A change to the list shows at once, because BrewNotifier filters the last result again
  rather than asking Homebrew.

## Ignoring compared with pinning

| | Ignore (BrewNotifier) | Pin (Homebrew) |
|---|---|---|
| Hides it from BrewNotifier | Yes | No |
| Keeps it from being upgraded | Partly: only **Update All** skips it | Yes |
| Affects Terminal | No | Yes |

Use **ignore** for noise you don't want to see, **pin** for a version you need to keep,
and both for a version you need to keep and don't want to be reminded about.

A pinned formula that you don't ignore still appears in the list, greyed out and marked
**(pinned)**. It is left out of the badge count and of **Update All**.

Holding a package back also holds back its fixes, including security fixes, so review
your pins from time to time.
