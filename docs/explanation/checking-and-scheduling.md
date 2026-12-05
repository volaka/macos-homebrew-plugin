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
- after an upgrade started in BrewNotifier succeeds

Upgrading in Terminal doesn't notify the app, so the number can lag until the next check.
If a check fails, the old list stays. Showing slightly old information is possible, so
use **Check Now** when it matters.

## The two schedules

**Every interval** counts from when the app started or the schedule last changed. It suits
people who want to hear about updates soon after they appear.

**Once daily** waits for the chosen hour on your Mac's clock, then sets up the following
day. If that hour has already passed today, the first check is tomorrow.

Neither mode wakes a sleeping Mac, so a check due during sleep can run late.

## The two Check Now buttons

The menu's **Check Now** opens a window so you can watch. It is not logged. The button in
Settings runs the same kind of check as the schedule: quiet, logged, and with errors shown
in Settings.

## No notifications

Despite the name, BrewNotifier does not post macOS notifications. The number beside the
mug is the signal: visible when you look, never interrupting.
