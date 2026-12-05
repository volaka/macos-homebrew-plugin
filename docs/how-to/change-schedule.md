# Change the check schedule

Open the mug menu and choose **Settings…**. Changes under **Schedule** take effect immediately.

## Check every so often

1. Set **Mode** to **Every interval**.
2. In **Check every**, choose 15 minutes, 30 minutes, 1 hour, 2 hours or 6 hours.

## Check once a day

1. Set **Mode** to **Once daily**.
2. In **Start at**, choose an hour.

## Check right now

Changing the schedule does not run a check. It restarts the wait, counting from the change. Either:

- choose **Check Now** in the menu to watch it in a window, or
- click **Check Now** in Settings to run it quietly and record it in the log.

## After your Mac sleeps

A sleeping Mac does not check. When it wakes, BrewNotifier runs a check at once if one came
due while it slept, then starts a new wait. If nothing was due, it just starts a new wait.

## Use an interval the picker doesn't offer

Quit BrewNotifier, set the value in minutes, and start it again:

```bash
defaults write com.volaka.BrewNotifier checkIntervalMinutes -int 720
brew services restart volaka/tap/brewnotifier
```

The picker may appear blank for a custom value. If you built from source, start the app as
described in [Run at login](run-at-login.md#built-from-source).
