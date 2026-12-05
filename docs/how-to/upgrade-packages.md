# Upgrade packages

## Upgrade one package

1. Click the mug and point to **Updates (N)**.
2. Click the package. The upgrade starts at once.
3. Wait for **Updated to _version_**, then click **Done**.

Homebrew may also upgrade other packages that depend on, or are needed by, the one you chose.

## Find a package in a long list

Click the mug and type in **Search packages…**. The submenu title changes to
**Results (x of y)**. Matching ignores case. The text stays in the box the next time you
open the menu, so clear it to see the full list.

## Upgrade everything

Click the mug and choose **Update All** (++cmd+u++ with the menu open).

!!! warning "Update All includes ignored and filtered-out packages"
    It runs plain `brew upgrade`. Your ignore list and search text do not limit it.
    To hold a package back, [pin it](ignore-packages.md#stop-a-package-being-upgraded).

## Stop an upgrade

The **Cancel** button and the window's close button only close the window. **`brew` keeps
running in the background.** Let it finish; you can follow the result in the
[log](read-logs.md). Don't start another upgrade in the meantime.

## When an upgrade needs your password or input

BrewNotifier cannot send input to `brew`. If a package (often a cask) asks for an
administrator password or an answer, the upgrade cannot complete here. Run it in Terminal:

```bash
brew upgrade <name>
```

Then choose **Check Now** to refresh the list.
