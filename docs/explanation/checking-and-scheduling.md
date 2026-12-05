# How checking works

## A front end to Homebrew

BrewNotifier keeps no package database of its own. A check asks your Homebrew what is
outdated; an upgrade asks Homebrew to upgrade. What counts as outdated, what gets pulled
in as a dependency and what gets cleaned up are all Homebrew's decisions.

## When the list changes

The list is a snapshot from the last successful check. It is refreshed:

- when the app starts
- on your schedule
- when you use either **Check Now**
- after an upgrade started in BrewNotifier finishes, fails or is cancelled
- when your Mac wakes, if a scheduled check came due while it slept

Upgrading in Terminal doesn't notify the app, so the number can lag until the next check.
The menu's **Last checked** row shows how old the list is. If a check fails, the old list
stays and the row says so: **Last check failed. Showing results from** _time_.

Changing the ignore list does not need a check. BrewNotifier keeps Homebrew's full answer and
filters it again at once.

Until the first check succeeds, the menu says **Checking…**, or **Check failed. See Settings**
if it failed. It only says **All packages up to date** after a check has really succeeded.

## The two schedules

**Every interval** counts from the start of the previous scheduled wait, not from when a
check ends, so a slow check does not push the next one back. The first wait begins when the
app starts, and a new one begins when you change the schedule. It suits people who want to
hear about updates soon after they appear.

**Once daily** waits for the chosen hour on your Mac's clock, then sets up the following
day. If that hour has already passed today, the first check is tomorrow.

Neither mode wakes a sleeping Mac. When the Mac wakes, BrewNotifier checks at once if a check
came due during sleep, then starts a fresh wait. Otherwise it only starts a fresh wait.

## The two Check Now buttons

The menu's **Check Now** opens a window so you can watch. It is not logged, but it updates
the list and **Last checked** like any other check. The button in
Settings runs the same kind of check as the schedule: quiet, logged, and with errors shown
in Settings.

## No notifications

Despite the name, BrewNotifier does not post macOS notifications. The number beside the
mug is the signal: visible when you look, never interrupting.
