# Troubleshoot

## The mug icon is missing

- Check that the app is running: `pgrep -x BrewNotifier`. If nothing prints,
  [start it](run-at-login.md).
- On a crowded menu bar, especially on a Mac with a notch, icons can be hidden. Quit some
  other menu bar apps.

## It says "All packages up to date" but Terminal disagrees

1. Look at **Last checked** in the menu. The list is only as new as that time.
2. Choose **Check Now**. If the check fails, the menu says **Check failed. See Settings**
   and Settings shows the error in red.
3. Look at your [ignore list](ignore-packages.md).
4. Casks that update themselves are not listed by default. See below.

## Include self-updating casks

Apps started at login don't read your shell profile, so put Homebrew settings in
Homebrew's own environment file:

```bash
mkdir -p ~/.homebrew
echo 'HOMEBREW_UPGRADE_GREEDY=1' >> ~/.homebrew/brew.env
```

This also affects `brew outdated` and `brew upgrade` in Terminal. If you set
`XDG_CONFIG_HOME`, see `man brew` for the file's location.

## "Homebrew not found"

BrewNotifier looks only for `/opt/homebrew/bin/brew` and `/usr/local/bin/brew`. Run
`which brew`. If it prints another location, BrewNotifier cannot use that installation.

## The menu says "Check failed. See Settings"

No check has succeeded yet, and the last one failed. The badge shows ` !`. Open
**Settings…** to read the error, then see the next section.

If an earlier check succeeded, the old list stays and the row under it reads
**Last check failed. Showing results from** _time_. The error is shown in Settings.

## A check or upgrade fails

1. Read the output in the window, or [the log](read-logs.md).
2. Run the same command in Terminal: `brew outdated` or `brew upgrade <name>`.
3. Run `brew doctor` and fix what it reports.

After an upgrade fails, BrewNotifier checks again, because some packages may have been
upgraded before the failure.
If **Update All** fails for one package, the rest are still attempted.

## A window says "Waiting for another brew operation…"

BrewNotifier is finishing an earlier check or upgrade. It continues by itself. Closing the
waiting window cancels only that one.

## I turned off the upgrade confirmation

In **Settings…**, turn on **Ask before upgrading** under **Upgrades**.

## Another `brew` process is already running

Homebrew locks what it is working on. This can happen while you are using Homebrew in
Terminal. Wait for it to finish, then retry.

## A settings change made with `defaults` has no effect

Quit BrewNotifier before changing values, then start it again. If you run the bare binary
from `.build/`, its settings are in the `BrewNotifier` domain, not `com.volaka.BrewNotifier`.

## Still stuck

[Open an issue](https://github.com/volaka/macos-homebrew-plugin/issues) with your macOS
version, `brew --version` and the relevant log lines. Check them for private information first.
