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

Click **Cancel**, or close the window. BrewNotifier interrupts `brew`, and forces it to stop
if it hasn't after a few seconds. It then checks for updates again.

Packages that finished upgrading before you cancelled stay upgraded. If `brew` was stopped
partway through one, retry it, or run `brew doctor` in Terminal.

## Start several upgrades

BrewNotifier runs one `brew` operation at a time. A second upgrade or check shows
**Waiting for another brew operation…** and starts when the first finishes. Closing a waiting
window removes it from the queue.

## When an upgrade needs your password or input

BrewNotifier cannot send input to `brew`. If a package (often a cask) asks for an
administrator password or an answer, the upgrade cannot complete here. Run it in Terminal:

```bash
brew upgrade <name>
```

Then choose **Check Now** to refresh the list.
