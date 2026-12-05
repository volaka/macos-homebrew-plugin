# Install and run your first upgrade

In this tutorial you will install BrewNotifier with Homebrew, check for updates and upgrade
one package. By the end the app will be running in your menu bar and starting at login.

## Before you start

You need macOS 13 or later and [Homebrew](https://brew.sh). Open Terminal and confirm Homebrew works:

```bash
brew --version
```

## 1. Install Xcode

Homebrew builds BrewNotifier on your Mac, which needs Xcode. If you don't have it, install it
from the App Store and open it once to finish setting up.

## 2. Install BrewNotifier

```bash
brew install volaka/tap/brewnotifier
```

Use the full name shown. It adds the `volaka/tap` tap and tells Homebrew you trust this
formula from it. The build can take a minute or so.

## 3. Start it

```bash
brew services start volaka/tap/brewnotifier
```

You will see a line beginning `Successfully started`. The app is now running, and will
start whenever you log in.

## 4. Find the mug

Look at the right side of your menu bar for a mug icon. BrewNotifier has no Dock icon
and no main window; everything happens from this icon.

It checks for updates as soon as it starts. While that first check runs, the menu says
**Checking…**. When updates exist, a number appears beside the mug:

![Mug icon with the number 7](../images/top-bar.png){ width="80" }

## 5. Check for updates yourself

Click the mug and choose **Check Now**. A window shows messages from Homebrew while it
works, then either **Found N updates** or **All packages up to date**. Click **Done**. The menu
now shows **Last checked** and the time.

![BrewNotifier main menu](../images/main-menu.png){ width="360" }

## 6. Upgrade one package

Open the mug menu and point to **Updates (N)**.

![Updates submenu listing outdated formulae](../images/main-menu-with-submenu.png){ width="520" }

Choose a small package you are happy to upgrade. A row marked **(pinned)** is greyed out;
Homebrew will not upgrade it.

BrewNotifier asks **Upgrade _name_?** and shows the versions. Click **Upgrade**. (The alert has
a **Don't ask again** box. Leave it off for now. You can change it later under **Upgrades**
in Settings.)

A window titled **Upgrading _name_** shows the live output. Wait for **Updated to _version_**,
then click **Done**. BrewNotifier checks again, and the number beside the mug is updated.

If the menu says **All packages up to date**, there is nothing to upgrade yet. Come back
to this step when a number appears.

## What you learned

You installed BrewNotifier, ran a check and upgraded a package. Next, you might:

- [Change how often it checks](../how-to/change-schedule.md)
- [Hide packages you don't want to hear about](../how-to/ignore-packages.md)
- [Read how checking works](../explanation/checking-and-scheduling.md)
