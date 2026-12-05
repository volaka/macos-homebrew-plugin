# Install and run your first upgrade

In this tutorial you will build BrewNotifier, install it, check for updates and upgrade
one package. By the end the app will be running in your menu bar and starting at login.

## Before you start

You need macOS 13 or later and [Homebrew](https://brew.sh). Open Terminal and confirm Homebrew works:

```bash
brew --version
```

## 1. Install the build tools

If you don't have Xcode or its Command Line Tools, install the tools:

```bash
xcode-select --install
```

Check that Swift is version 5.9 or later, then install [`just`](https://github.com/casey/just),
which runs the project's install script:

```bash
swift --version
brew install just
```

## 2. Download the source

```bash
git clone https://github.com/volaka/macos-homebrew-plugin.git
cd macos-homebrew-plugin
```

## 3. Build and install

```bash
just serve-release
```

The first build takes a little while. When it finishes you will see:

```text
BrewNotifier registered as login item and started.
```

The app is now in `/Applications`, running, and set to start whenever you log in.

## 4. Find the mug

Look at the right side of your menu bar for a mug icon. BrewNotifier has no Dock icon
and no main window; everything happens from this icon.

It checks for updates as soon as it starts. When updates exist, a number appears beside the mug:

![Mug icon with the number 7](../images/top-bar.png){ width="80" }

## 5. Check for updates yourself

Click the mug and choose **Check Now**. A window shows messages from Homebrew while it
works, then either **Found N updates** or **All packages up to date**. Click **Done**.

![BrewNotifier main menu](../images/main-menu.png){ width="360" }

## 6. Upgrade one package

Open the mug menu and point to **Updates (N)**.

![Updates submenu listing outdated formulae](../images/main-menu-with-submenu.png){ width="520" }

Choose a small package you are happy to upgrade. **Clicking a package starts the upgrade
immediately**, without asking you to confirm.

A window titled **Upgrading _name_** shows the live output. Wait for **Updated to _version_**,
then click **Done**. BrewNotifier checks again, and the number beside the mug is updated.

If the menu says **All packages up to date**, there is nothing to upgrade yet. Come back
to this step when a number appears.

## What you learned

You installed BrewNotifier, ran a check and upgraded a package. Next, you might:

- [Change how often it checks](../how-to/change-schedule.md)
- [Hide packages you don't want to hear about](../how-to/ignore-packages.md)
- [Read how checking works](../explanation/checking-and-scheduling.md)
