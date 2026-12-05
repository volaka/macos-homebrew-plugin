# Upgrade packages

## Upgrade one package

1. Click the mug and point to **Updates (N)**.
2. Click the package.
3. In the alert **Upgrade _name_?**, check the versions and click **Upgrade**.
4. Wait for **Updated to _version_**, then click **Done**.

Homebrew may also upgrade other packages that depend on, or are needed by, the one you chose.

A row ending **(pinned)** is greyed out and cannot be clicked. See
[Ignore or hold back packages](ignore-packages.md#stop-a-package-being-upgraded).

## Find a package in a long list

Click the mug and type in **Search packages…**. The submenu title changes to
**Results (x of y)**. Matching ignores case. The text stays in the box the next time you
open the menu, so clear it to see the full list.

## Upgrade everything

Click the mug and choose **Update All (N)** (++cmd+u++ with the menu open). It is greyed out
when N is 0.

**Update All** upgrades the packages in the list, by name: first the formulae, then the casks.
It leaves out pinned packages, ignored packages and anything else not listed. Search text does
not change what it upgrades.

BrewNotifier first asks **Upgrade N packages?** and lists the first ten names. Click **Upgrade**.

## Stop asking first

Tick **Don't ask again** in the alert and click **Upgrade**. If you click **Cancel**, the
box is not remembered. To bring the alert back, turn on **Ask before upgrading** under
**Upgrades** in **Settings…**.

## Stop an upgrade

Click **Cancel**, or close the window. BrewNotifier interrupts `brew`, and forces it to stop
if it hasn't after a few seconds. It then checks for updates again.

Packages that finished upgrading before you cancelled stay upgraded. If `brew` was stopped
partway through one, retry it, or run `brew doctor` in Terminal.

## Quit during an upgrade

If an upgrade is running, **Quit** asks **An upgrade is in progress. Quit anyway?** Choose
**Quit** to stop `brew` and exit, or **Cancel** to carry on. Quitting stops `brew` in the same way as
**Cancel** does, and can take a few seconds.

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
