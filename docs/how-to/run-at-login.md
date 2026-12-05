# Run BrewNotifier at login

## Installed with Homebrew

Start the app and register it to start at login:

```bash
brew services start volaka/tap/brewnotifier
```

**Quit** stops the app until your next login. To start it again sooner:

```bash
brew services restart volaka/tap/brewnotifier
```

To stop it and no longer start it at login:

```bash
brew services stop volaka/tap/brewnotifier
```

## Built from source

Use these instead if you work from a copy of the source. Don't use both methods, or two
copies will run.

From the source folder:

```bash
just serve-release
```

This needs [`just`](https://github.com/casey/just). It builds a release version with `scripts/build-app.sh`, replaces
`/Applications/BrewNotifier.app`, installs a LaunchAgent and starts the app.

If `BrewNotifier.app` is already in `/Applications`, you can set up the LaunchAgent by hand:

```bash
mkdir -p ~/Library/LaunchAgents ~/Library/Logs/BrewNotifier
sed "s|__HOME__|$HOME|g" scripts/com.volaka.BrewNotifier.plist.template \
  > ~/Library/LaunchAgents/com.volaka.BrewNotifier.plist
launchctl load ~/Library/LaunchAgents/com.volaka.BrewNotifier.plist
```

To start it again after quitting:

```bash
launchctl start com.volaka.BrewNotifier
```

To stop it starting at login:

```bash
just unserve
rm ~/Library/LaunchAgents/com.volaka.BrewNotifier.plist
```

!!! warning "Remove the file too"
    `just unserve` stops the app and unloads the LaunchAgent for the current session, but
    leaves the file in place. Without the `rm`, the app starts again at your next login.
