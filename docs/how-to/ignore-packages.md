# Ignore or hold back packages

## Hide a package from BrewNotifier

1. Choose **Settings…** from the mug menu.
2. Under **Ignored Packages**, type the exact name as it appears in the Updates list.
3. Click **Add** or press ++return++.
4. Click **Check Now** to apply it straight away.

Names must match exactly, including upper and lower case. Wildcards are not supported.

## Show it again

Click the red minus button beside the name, then click **Check Now**.

## Stop a package being upgraded

Ignoring only hides a package. **Update All** still upgrades it. To keep its current
version, pin it with Homebrew:

```bash
brew pin <name>
```

Homebrew then skips it during upgrades. Undo with `brew unpin <name>`. A pinned package
can still appear as outdated, so add it to the ignore list too if you don't want to see it.

See [What ignoring means](../explanation/ignoring.md) for the reasoning.
