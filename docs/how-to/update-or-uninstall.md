# Update or uninstall BrewNotifier

## Update to the latest version

From your copy of the source:

```bash
git pull
just serve-release
```

Your settings are kept.

## Uninstall

1. Stop the app and unload the LaunchAgent (from the source folder):

    ```bash
    just unserve
    ```

2. Remove the LaunchAgent file and the app:

    ```bash
    rm ~/Library/LaunchAgents/com.volaka.BrewNotifier.plist
    rm -rf /Applications/BrewNotifier.app
    ```

3. Optionally remove your settings and logs:

    ```bash
    defaults delete com.volaka.BrewNotifier
    rm -rf ~/Library/Logs/BrewNotifier
    ```

    If you set a custom log folder, remove its `runtime-*.log` files yourself.

Uninstalling BrewNotifier does not change Homebrew or any installed package.
