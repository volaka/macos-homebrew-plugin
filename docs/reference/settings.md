# Settings

## Settings window

| Section | Control | Values | Default |
|---|---|---|---|
| Schedule | **Mode** | Every interval, Once daily | Every interval |
| Schedule | **Check every** (interval mode) | 15 min, 30 min, 1 h, 2 h, 6 h | 1 hour |
| Schedule | **Start at** (daily mode) | Each hour of the day | 9 AM |
| Ignored Packages | name field, **Add**, remove button | Exact package names. Applied at once | Empty |
| Upgrades | **Ask before upgrading** | On, off | On |
| Logs | **Retention** | 1–365 days | 30 days |
| Logs | **Open in Finder** | Opens the log folder | |
| | **Check Now** | Runs a check without opening a window | |

If the last check failed, its error appears in red at the bottom, until the next check starts.

## Preference keys

Domain: `com.volaka.BrewNotifier` for the installed app; `BrewNotifier` for the bare binary.

| Key | Type | Meaning |
|---|---|---|
| `scheduleMode` | string | `interval` or `daily` |
| `checkIntervalMinutes` | integer | Minutes between checks |
| `dailyStartHour` | integer | 0–23, local time |
| `ignoredPackages` | string array | Names to hide |
| `confirmBeforeUpgrading` | boolean | Ask before an upgrade or **Update All**. Default `true` |
| `logRetentionDays` | integer | Days of logs to keep |
| `logDirectoryPath` | string | Custom log folder, full path. Not shown in Settings |

A key is absent until you change that setting, and BrewNotifier uses the default. View your values with:

```bash
defaults read com.volaka.BrewNotifier
```
