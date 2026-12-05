# Files and log format

## Locations

| Path | Contents |
|---|---|
| `$(brew --prefix)/opt/brewnotifier/BrewNotifier.app` | The app, Homebrew install |
| `~/Library/LaunchAgents/sh.brew.brewnotifier.plist` | Starts it at login, Homebrew services |
| `$(brew --prefix)/var/log/brewnotifier.log` | Output of the app process, Homebrew services |
| `/Applications/BrewNotifier.app` | The app, source install |
| `BrewNotifier.app/Contents/Resources/AppIcon.icns` | The app icon |
| `~/Library/LaunchAgents/com.volaka.BrewNotifier.plist` | Starts it at login, source install |
| `~/Library/Logs/BrewNotifier/runtime-YYYY-MM-DD.log` | Daily activity log |
| `~/Library/Logs/BrewNotifier/launchagent.log` | Output of the app process, source install |
| `~/Library/Preferences/com.volaka.BrewNotifier.plist` | [Settings](settings.md#preference-keys) |

## LaunchAgent for source installs

Label `com.volaka.BrewNotifier`. `RunAtLoad` is true and `KeepAlive` is false, so it is not
restarted if it quits.

## What is logged

| Event | Logged as |
|---|---|
| Check at launch, on schedule, from Settings, or after an upgrade | `FETCH` |
| Upgrade of one package | `UPGRADE` |
| Update All | `UPGRADE_ALL`. When both formulae and casks are upgraded, each `brew` command is logged as a `Running:` line |
| Check from the menu's **Check Now** window | Not logged |

An event is filed under the date it started.

## Entry format

```text
--- UPGRADE 2026-03-02 09:15:04 [wget 1.24.5 -> 1.25.0] ---
Running: brew upgrade --formula wget
=== Output ===
...output from brew...
=== Result ===
SUCCESS
--- END 09:15:31 (27s) ---
```

A successful check's result reads `N formulae outdated, M casks outdated`, counted after
ignored packages are removed.

A failed event ends like this instead:

```text
--- ERROR 2026-03-02 09:15:31 [during UPGRADE] ---
Upgrade failed: ...
--- END ---
```

## Retention

When a logged event starts, `runtime-*.log` files older than the retention period are
deleted. The app process logs are not pruned.
