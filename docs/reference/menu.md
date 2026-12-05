# Menu and windows

## Menu bar icon

A mug, with an optional badge beside it.

| Badge | Meaning |
|---|---|
| A number | Outdated formulae plus casks, excluding ignored and pinned packages |
| ` !` | The last check failed and there is no list to show |
| None | Nothing to upgrade, or the first check is still running |

## Menu

| Item | Shortcut (menu open) | Action |
|---|---|---|
| **Search packages…** | | Filters the list by name, ignoring case |
| Updates row | | Submenu of outdated packages. Its title is described below |
| **Last checked** _time_ | | Greyed out. Shows when the last successful check finished, or **Last check failed. Showing results from** _time_. Hidden until one succeeds |
| **About BrewNotifier** | | Opens the standard About window with the version |
| **Check Now** | ++cmd+r++ | Opens the check window |
| **Settings…** | ++cmd+comma++ | Opens [Settings](settings.md) |
| **Update All (N)** | ++cmd+u++ | Asks to confirm, then upgrades the listed packages in an upgrade window. Greyed out when N is 0 |
| **Quit** | ++cmd+q++ | Quits the app. Asks first if an upgrade is running |

The time in **Last checked** uses your Mac's short time format.

While a check is running and the menu shows it, **Check Now** is replaced by a progress bar
labelled **Fetching…**.

### The Updates row

| Title | When |
|---|---|
| **Checking…** | No check has finished yet |
| **Check failed. See Settings** | The last check failed and no earlier check succeeded. The badge is ` !` |
| **All packages up to date** | A check succeeded and the list is empty |
| **Updates (N)** | The list has N packages, including pinned ones |
| **Results (x of y)** | Search text is entered. x match, out of y |

**All packages up to date** is never shown before a successful check. If a check fails after an
earlier one succeeded, the old list or **All packages up to date** stays, and the **Last checked**
row changes to **Last check failed. Showing results from** _time_.

**Update All (N)** counts the listed packages that are not pinned, whatever the search text.

## Updates submenu

Packages are grouped under **Formulae (n)** and **Casks (n)**. Each row reads
`name  installed → latest`. If several versions are installed, the first one Homebrew
reports is shown. Clicking a row asks to confirm, then upgrades that package.

A pinned formula has ` (pinned)` after its versions. Its row is greyed out and cannot be clicked.

## Confirmation alert

Shown before a single upgrade and before **Update All**, unless you turned it off.

| Upgrade | Title | Text |
|---|---|---|
| One package | **Upgrade _name_?** | `installed → latest` |
| **Update All** | **Upgrade N packages?** | The first 10 names, then **and M more** |

Buttons: **Upgrade** and **Cancel**. The **Don't ask again** box is saved only if you click
**Upgrade**. It turns off **Ask before upgrading** in [Settings](settings.md).

## Check window

Title: **Checking for Updates**.

| State | Status text | Button |
|---|---|---|
| Queued | Waiting for another brew operation… | Cancel |
| Running | Checking for updates… | Cancel |
| Updates found | Found N updates | Done |
| None found | All packages up to date | Done |
| Failed | An [error message](errors.md) | Close |

## Upgrade window

Title: **Upgrading _name_** or **Upgrading All Packages**.

| State | Status text | Button |
|---|---|---|
| Queued | Waiting for another brew operation… | Cancel |
| Running, one package | name, installed → latest version | Cancel |
| Running, all | Running brew upgrade… | Cancel |
| Succeeded | Updated to _version_, or All packages upgraded | Done |
| Failed | An [error message](errors.md) | Close |

**Cancel** and the close button stop the operation. After an upgrade succeeds, fails or is
cancelled, the list is refreshed. Choosing the same upgrade again while its window is open
brings that window forward.

## Quit alert

If an upgrade is running when you quit, the alert reads **An upgrade is in progress. Quit
anyway?** with **Quit** and **Cancel**. **Quit** stops `brew` and any running check, then exits.
No alert appears if only a check is running.
