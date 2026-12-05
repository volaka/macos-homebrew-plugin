# User documentation site (short design, approved 2026-12-05)

**Intent:** complete English documentation for people who want to *use* BrewNotifier,
organised with Diátaxis and served from GitHub Pages.

**Non-goals:** contributor/architecture docs, code changes, publishing without approval.

**Constraints:** no published releases, so installation is from source. Document actual
behaviour, including that Update All upgrades ignored packages and that Cancel does not
stop `brew`.

**Approaches:** MkDocs Material (search, tabs, dark mode; needs an Actions workflow) — chosen.
Jekyll + Just the Docs (closer to native Pages; Ruby preview, more manual navigation).

**Pages:** tutorial (install to first upgrade); how-to (run at login, upgrade, schedule,
ignore, logs, update/uninstall, troubleshoot); reference (menu and shortcuts, settings,
files and logs, brew commands, error messages); explanation (checking and scheduling,
ignoring).

**Also:** pages live in `docs/` (remove it from `.gitignore`), reuse screenshots from
`images/`, link the site from the README, exclude `docs/superpowers/` from the site.
