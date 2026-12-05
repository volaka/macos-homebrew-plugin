# Menu and windows

## Menu bar icon

A mug. A number beside it is the count of outdated formulae plus casks, excluding ignored
ones. No number means the list is empty.

## Menu

| Item | Shortcut (menu open) | Action |
|---|---|---|
| **Search packages…** | | Filters the list by name, ignoring case |
| **Updates (N)** | | Submenu of outdated packages |
| **Results (x of y)** | | Replaces **Updates (N)** while search text is entered |
| **All packages up to date** | | Replaces **Updates (N)** when the list is empty |
| **Check Now** | ++cmd+r++ | Opens the check window |
| **Settings…** | ++cmd+comma++ | Opens [Settings](settings.md) |
| **Update All** | ++cmd+u++ | Starts `brew upgrade` in an upgrade window |
| **Quit** | ++cmd+q++ | Quits the app |

While a check is running and the menu shows it, **Check Now** is replaced by a progress bar
labelled **Fetching…**.

## Updates submenu

Packages are grouped under **Formulae (n)** and **Casks (n)**. Each row reads
`name  installed → latest`. If several versions are installed, the first one Homebrew
reports is shown. Clicking a row starts upgrading that package immediately.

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

**Cancel** and the close button stop the operation. After an upgrade succeeds or is
cancelled, the list is refreshed. Choosing the same upgrade again while its window is open
brings that window forward.
