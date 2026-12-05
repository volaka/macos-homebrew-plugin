# Read the logs

## Open the log folder

In **Settings…**, under **Logs**, click **Open in Finder**. By default the folder is
`~/Library/Logs/BrewNotifier/`.

## Read today's log

```bash
cat ~/Library/Logs/BrewNotifier/runtime-$(date +%Y-%m-%d).log
```

From the source folder, `just log-today` does the same.

## Find failures

```bash
grep -A5 -- '--- ERROR' ~/Library/Logs/BrewNotifier/runtime-*.log
```

The line after `ERROR` summarises the failure. For the full output, read the
`=== Output ===` lines just **above** it. A cancelled upgrade is recorded as `Cancelled`.

## Keep logs longer or shorter

In **Settings…**, adjust **Retention** (1 to 365 days; the default is 30). Older files are
deleted the next time something is logged.

## Save logs somewhere else

There is no control for this in Settings. Quit BrewNotifier, then:

```bash
defaults write com.volaka.BrewNotifier logDirectoryPath "/Users/you/path/to/logs"
```

Use a full path (`~` is not expanded) and start the app again. To go back to the default:

```bash
defaults delete com.volaka.BrewNotifier logDirectoryPath
```

!!! note
    Checks run from the menu's **Check Now** window are not written to the log.
