# Error messages

| Message | Cause | What to do |
|---|---|---|
| `Homebrew not found. Please install it at https://brew.sh` | No `brew` at either [standard path](brew-commands.md#which-brew-is-used) | [Check your installation](../how-to/troubleshoot.md#homebrew-not-found) |
| `brew failed: …` | `brew outdated` exited with an error | [Diagnose the failure](../how-to/troubleshoot.md#a-check-or-upgrade-fails) |
| `Upgrade failed: …` | A `brew upgrade` step exited with an error. For **Update All**, the first failure is shown after the other step has run | [Diagnose the failure](../how-to/troubleshoot.md#a-check-or-upgrade-fails) |
| `Failed to parse brew output: …` | BrewNotifier could not read Homebrew's reply | Run `brew update`, retry, and report an issue if it persists |

The text after `brew failed:` or `Upgrade failed:` is the first `Error:` line from Homebrew,
otherwise its last line of error output, or `exit status N` if it printed none. The full output
is in the window's output area and, for logged events, in the [log](../how-to/read-logs.md).

## Where errors appear

| Source | Shown in |
|---|---|
| Check window or upgrade window | That window's status line |
| Launch, scheduled or Settings check | Bottom of the Settings window, the menu (see [Menu and windows](menu.md#menu)) and the log |
| Check window failure | That window, and the bottom of the Settings window |

A failed check leaves the previous list in place. If no check has succeeded yet, the menu says
**Check failed. See Settings** and the badge shows ` !`. A failure from the menu's
**Check Now** window also appears in Settings. The next check clears the message.

An upgrade you cancel or quit during is logged as `Cancelled`. BrewNotifier sends no system
notifications.
