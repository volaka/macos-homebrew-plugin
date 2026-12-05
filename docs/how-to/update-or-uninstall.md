# Update or uninstall BrewNotifier

## Update

=== "Homebrew"

    ```bash
    brew update
    brew upgrade volaka/tap/brewnotifier
    brew services restart volaka/tap/brewnotifier
    ```

    BrewNotifier can also list and upgrade itself like any other formula. Run the
    `restart` command afterwards so the new version is the one running. To see which version
    you have, choose **About BrewNotifier** from the menu, or run
    `$(brew --prefix)/opt/brewnotifier/BrewNotifier.app/Contents/MacOS/BrewNotifier --version`.

=== "From source"

    ```bash
    git pull
    just serve-release
    ```

Your settings are kept.

## Uninstall

=== "Homebrew"

    ```bash
    brew services stop volaka/tap/brewnotifier
    brew uninstall volaka/tap/brewnotifier
    brew untap volaka/tap
    ```

=== "From source"

    From the source folder:

    ```bash
    just unserve
    rm ~/Library/LaunchAgents/com.volaka.BrewNotifier.plist
    rm -rf /Applications/BrewNotifier.app
    ```

## Remove settings and logs

Optional, for either method:

```bash
defaults delete com.volaka.BrewNotifier
rm -rf ~/Library/Logs/BrewNotifier
```

If you set a custom log folder, remove its `runtime-*.log` files yourself.

## Move from a source install to Homebrew

Follow the "From source" uninstall steps, then [install with Homebrew](../tutorials/first-upgrade.md).
Keep your settings and logs; the Homebrew version uses the same ones.
