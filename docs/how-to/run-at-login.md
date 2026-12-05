# Run BrewNotifier at login

## Use `just` (recommended)

From your copy of the source:

```bash
just serve-release
```

This builds a release version, replaces `/Applications/BrewNotifier.app`, installs a
LaunchAgent and starts the app.

## Set up the LaunchAgent by hand

Use this if `BrewNotifier.app` is already in `/Applications`. Run these from the source folder:

```bash
mkdir -p ~/Library/LaunchAgents ~/Library/Logs/BrewNotifier
sed "s|__HOME__|$HOME|g" scripts/com.volaka.BrewNotifier.plist.template \
  > ~/Library/LaunchAgents/com.volaka.BrewNotifier.plist
launchctl load ~/Library/LaunchAgents/com.volaka.BrewNotifier.plist
```

## Start it again after quitting

**Quit** stops the app until your next login. To start it sooner:

```bash
launchctl start com.volaka.BrewNotifier
```

## Stop it starting at login

```bash
just unserve
rm ~/Library/LaunchAgents/com.volaka.BrewNotifier.plist
```

!!! warning "Remove the file too"
    `just unserve` stops the app and unloads the LaunchAgent for the current session, but
    leaves the file in place. Without the `rm`, the app starts again at your next login.
