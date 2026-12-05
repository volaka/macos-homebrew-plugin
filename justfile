# BrewNotifier justfile
# Usage: just <recipe>

# Show available recipes
default:
    @just --list

# ── Development ────────────────────────────────────────────────────────────────

# Build debug and run the app
dev:
    swift build 2>&1 | tail -5
    @pkill -x BrewNotifier 2>/dev/null || true
    @sleep 0.3
    open .build/debug/BrewNotifier

# Build debug only (no run)
build:
    swift build

# Run tests
test:
    swift test

# Run SwiftLint
lint:
    swiftlint lint --strict

# Build, lint, and test
check: build lint test

# Kill the running app
kill:
    @pkill -x BrewNotifier 2>/dev/null && echo "Stopped BrewNotifier" || echo "Not running"

# ── Release ────────────────────────────────────────────────────────────────────

# Build release binary
build-release:
    swift build -c release

# Usage: just package v1.2.3
# Package a .app bundle (ad-hoc signed, ditto zipped) for a given version
package version:
    #!/usr/bin/env bash
    set -euo pipefail
    scripts/build-app.sh "$PWD/BrewNotifier.app"
    ditto -c -k --sequesterRsrc --keepParent "BrewNotifier.app" "BrewNotifier-{{version}}.zip"
    echo "Packaged: BrewNotifier-{{version}}.zip ($(du -sh BrewNotifier-{{version}}.zip | cut -f1))"

# Build release, install to /Applications, register as login item (runs at every login/reboot)
serve-release:
    #!/usr/bin/env bash
    set -euo pipefail
    PLIST="$HOME/Library/LaunchAgents/com.volaka.BrewNotifier.plist"

    # 1. Build .app bundle
    scripts/build-app.sh "$PWD/BrewNotifier.app"

    # 2. Install to /Applications (replace existing)
    rm -rf /Applications/BrewNotifier.app
    cp -r BrewNotifier.app /Applications/BrewNotifier.app
    echo "Installed: /Applications/BrewNotifier.app"

    # 3. Stop any running instance
    pkill -x BrewNotifier 2>/dev/null || true
    sleep 0.5

    # 4. Write LaunchAgent plist from template (substitute __HOME__ with actual home path)
    mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs/BrewNotifier"
    sed "s|__HOME__|$HOME|g" scripts/com.volaka.BrewNotifier.plist.template > "$PLIST"
    echo "LaunchAgent: $PLIST"

    # 5. Load (or reload) the LaunchAgent and start it now
    launchctl unload "$PLIST" 2>/dev/null || true
    launchctl load "$PLIST"
    launchctl start com.volaka.BrewNotifier
    echo "BrewNotifier registered as login item and started."

# Unregister the login item and stop the app
unserve:
    #!/usr/bin/env bash
    PLIST="$HOME/Library/LaunchAgents/com.volaka.BrewNotifier.plist"
    launchctl unload "$PLIST" 2>/dev/null && echo "LaunchAgent unloaded" || echo "LaunchAgent not loaded"
    pkill -x BrewNotifier 2>/dev/null && echo "Stopped BrewNotifier" || echo "Not running"

# Regenerate packaging/AppIcon.icns from scripts/make-icon.swift
icon:
    swift scripts/make-icon.swift packaging/AppIcon.icns

# Usage: just bump 1.2.3
# Set the version in Info.plist and BrewNotifierCore/Version.swift
bump version:
    #!/usr/bin/env bash
    set -euo pipefail
    if ! [[ "{{version}}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        echo "error: version must look like 1.2.3 (no leading v)" >&2
        exit 1
    fi
    plutil -replace CFBundleShortVersionString -string "{{version}}" Sources/BrewNotifier/Info.plist
    sed -i '' -E 's/(current = ")[^"]*(")/\1{{version}}\2/' Sources/BrewNotifierCore/Version.swift
    echo "Version set to {{version}} (add a CHANGELOG section, then commit)"

# Usage: just release 1.2.3 (from a clean main equal to origin/main, after bump)
# Tag, push, create the GitHub release, update the Homebrew tap and publish the docs
release version:
    #!/usr/bin/env bash
    set -euo pipefail
    VERSION="{{version}}"
    TAG="v$VERSION"
    REPO="volaka/macos-homebrew-plugin"
    TAP="git@github.com:volaka/homebrew-tap.git"

    fail() { echo "error: $*" >&2; exit 1; }

    # 1. Guards: nothing is tagged or pushed until all of these pass.
    [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "version must look like 1.2.3 (no leading v)"
    [ "$(git rev-parse --abbrev-ref HEAD)" = "main" ] || fail "not on main"
    [ -z "$(git status --porcelain)" ] || fail "working tree is not clean"
    git fetch origin main --tags --quiet
    [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || fail "main is not equal to origin/main"
    PLIST_VERSION="$(plutil -extract CFBundleShortVersionString raw Sources/BrewNotifier/Info.plist)"
    [ "$PLIST_VERSION" = "$VERSION" ] || fail "Info.plist version is $PLIST_VERSION, expected $VERSION"
    CODE_VERSION="$(sed -nE 's/.*current = "([^"]*)".*/\1/p' Sources/BrewNotifierCore/Version.swift)"
    [ "$CODE_VERSION" = "$VERSION" ] || fail "AppVersion.current is $CODE_VERSION, expected $VERSION"
    grep -q "^## \[$VERSION\]" CHANGELOG.md || fail "CHANGELOG.md has no '## [$VERSION]' section"
    ! git rev-parse -q --verify "refs/tags/$TAG" >/dev/null || fail "tag $TAG already exists"
    command -v gh >/dev/null || fail "gh is not installed"

    # 2. Full check, then tag and push.
    just check
    NOTES="$(mktemp)"
    WORK="$(mktemp -d)"
    trap 'rm -rf "$NOTES" "$WORK"' EXIT
    awk -v v="$VERSION" '
        /^## \[/ { if (found) exit; if (index($0, "## [" v "]") == 1) { found = 1; next } }
        found { print }
    ' CHANGELOG.md > "$NOTES"
    [ -s "$NOTES" ] || fail "CHANGELOG section for $VERSION is empty"
    git tag "$TAG"
    git push origin "$TAG"
    gh release create "$TAG" --repo "$REPO" --title "$TAG" --notes-file "$NOTES"

    # 3. Compute the tarball checksum.
    URL="https://github.com/$REPO/archive/refs/tags/$TAG.tar.gz"
    curl -fsSL "$URL" -o "$WORK/src.tar.gz"
    SHA="$(shasum -a 256 "$WORK/src.tar.gz" | cut -d' ' -f1)"
    echo "sha256: $SHA"

    # 4. Update the formula in the tap.
    git clone --quiet "$TAP" "$WORK/tap"
    FORMULA="$WORK/tap/Formula/brewnotifier.rb"
    sed -i '' -E \
        -e "s|^([[:space:]]{2}url \").*(\")|\1$URL\2|" \
        -e "s|^([[:space:]]{2}sha256 \").*(\")|\1$SHA\2|" \
        "$FORMULA"
    grep -q "$SHA" "$FORMULA" && grep -q "$URL" "$FORMULA" || fail "formula rewrite did not apply"
    git -C "$WORK/tap" commit --quiet -am "brewnotifier $VERSION"
    git -C "$WORK/tap" push --quiet origin HEAD
    echo "Released $TAG and updated the tap."

    # 5. Publish the documentation. The release stands even if this fails.
    gh workflow run docs.yml --repo "$REPO" --ref main \
        || echo "warning: docs not published; run: gh workflow run docs.yml --repo $REPO --ref main" >&2

# Open logs folder in Finder
logs:
    open ~/Library/Logs/BrewNotifier/

# Print today's log
log-today:
    @cat ~/Library/Logs/BrewNotifier/runtime-$(date +%Y-%m-%d).log 2>/dev/null || echo "No log for today yet."
