# Ignore or hold back packages

## Hide a package from BrewNotifier

1. Choose **Settings…** from the mug menu.
2. Under **Ignored Packages**, type the exact name as it appears in the Updates list.
3. Click **Add** or press ++return++.

The package leaves the menu and the count at once. You don't need to run a check.

Names must match exactly, including upper and lower case. Wildcards are not supported.

## Show it again

Click the red minus button beside the name. The package returns to the list at once.

## Stop a package being upgraded

**Update All** upgrades only the packages listed in the menu, so an ignored package is left
alone. Nothing else is protected: Homebrew can still upgrade an ignored package as a
dependency of another, and Terminal commands ignore the list.

To keep a formula at its current version, pin it with Homebrew:

```bash
brew pin <name>
```

Homebrew then skips it during upgrades. Undo with `brew unpin <name>`. BrewNotifier shows a
pinned formula as a disabled row marked **(pinned)**, and leaves it out of the count and
out of **Update All**. Add it to the ignore list too if you don't want to see it at all.
Casks cannot be pinned.

See [What ignoring means](../explanation/ignoring.md) for the reasoning.
