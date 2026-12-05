import AppKit
import SwiftUI
import Combine
import BrewNotifierCore

@MainActor
final class StatusBarController: NSObject, NSMenuDelegate {
    let statusItem: NSStatusItem
    let checker: UpdateChecker
    var settingsWindowController: NSWindowController?
    var checkNowWindowController: CheckNowWindowController?
    var upgradeAllWindowController: UpgradeWindowController?
    var upgradeWindowControllers: [String: UpgradeWindowController] = [:]
    private var searchQuery: String = ""
    private var cancellables = Set<AnyCancellable>()

    // Stable references — we mutate these instead of swapping statusItem.menu
    private let stableMenu = NSMenu()
    private var searchField: NSSearchField?
    private var updatesMenuItem: NSMenuItem?
    private var lastCheckedMenuItem: NSMenuItem?
    private var updateAllMenuItem: NSMenuItem?
    private var checkNowMenuItem: NSMenuItem?
    private var progressMenuItem: NSMenuItem?
    private var isMenuOpen = false

    init(checker: UpdateChecker) {
        self.checker = checker
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        setupButton()
        buildStableMenu()
        bindChecker()
        refreshMenu()
    }

    // MARK: - Termination

    /// True while any upgrade window's brew operation is still running.
    var hasRunningOperations: Bool {
        upgradeWindowControllers.values.contains { $0.isOperationRunning }
            || upgradeAllWindowController?.isOperationRunning == true
    }

    /// Cancels every upgrade and check task and waits for them to finish.
    func cancelAllOperations() async {
        checker.stop()
        let upgrades = Array(upgradeWindowControllers.values) + [upgradeAllWindowController].compactMap { $0 }
        for controller in upgrades { await controller.cancelAndWait() }
        await checkNowWindowController?.cancelAndWait()
    }

    // MARK: - Setup

    private func setupButton() {
        guard let button = statusItem.button else { return }
        button.image = NSImage(systemSymbolName: "mug", accessibilityDescription: "Brew Notifier")
        button.image?.isTemplate = true
        button.action = #selector(statusBarButtonClicked)
        button.target = self
    }

    /// Build the menu skeleton once. We mutate items in place — never swap statusItem.menu.
    private func buildStableMenu() {
        stableMenu.delegate = self

        // Search field row
        let searchItem = NSMenuItem()
        let searchContainer = NSView(frame: NSRect(x: 0, y: 0, width: 240, height: 30))
        let field = NSSearchField(frame: NSRect(x: 10, y: 4, width: 220, height: 22))
        field.placeholderString = "Search packages…"
        field.delegate = self
        searchContainer.addSubview(field)
        searchItem.view = searchContainer
        searchField = field
        stableMenu.addItem(searchItem)
        stableMenu.addItem(.separator())

        // Updates submenu placeholder
        // autoenablesItems=true (default) disables items with action:nil — turn it off on stableMenu
        // so we control enabled state explicitly.
        stableMenu.autoenablesItems = false
        let updatesItem = NSMenuItem(title: "Checking…", action: nil, keyEquivalent: "")
        updatesItem.submenu = NSMenu()
        updatesItem.isEnabled = true
        stableMenu.addItem(updatesItem)
        updatesMenuItem = updatesItem

        let lastCheckedItem = NSMenuItem(title: "Last checked", action: nil, keyEquivalent: "")
        lastCheckedItem.isEnabled = false
        lastCheckedItem.isHidden = true
        stableMenu.addItem(lastCheckedItem)
        lastCheckedMenuItem = lastCheckedItem

        stableMenu.addItem(.separator())

        let aboutItem = NSMenuItem(title: "About BrewNotifier", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        aboutItem.isEnabled = true
        stableMenu.addItem(aboutItem)

        // Check Now / progress (swapped in updateCheckingState)
        let checkItem = NSMenuItem(title: "Check Now", action: #selector(checkNow), keyEquivalent: "r")
        checkItem.target = self
        checkItem.isEnabled = true
        stableMenu.addItem(checkItem)
        checkNowMenuItem = checkItem

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        settingsItem.isEnabled = true
        stableMenu.addItem(settingsItem)

        let updateAllItem = NSMenuItem(title: "Update All (0)", action: #selector(upgradeAll), keyEquivalent: "u")
        updateAllItem.target = self
        updateAllItem.isEnabled = false
        stableMenu.addItem(updateAllItem)
        updateAllMenuItem = updateAllItem

        stableMenu.addItem(.separator())
        stableMenu.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        statusItem.menu = stableMenu
    }

    private func bindChecker() {
        // The publishers emit before the value is stored; receive(on:) defers the refresh until it is.
        checker.$outdatedFormulae
            .combineLatest(checker.$outdatedCasks, checker.$lastCheckedAt, checker.$lastError)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refreshMenu() }
            .store(in: &cancellables)

        checker.$isChecking
            .receive(on: RunLoop.main)
            .sink { [weak self] isChecking in
                self?.updateCheckingState(isChecking)
            }
            .store(in: &cancellables)
    }

    // MARK: - NSMenuDelegate

    func menuWillOpen(_ menu: NSMenu) {
        isMenuOpen = true
        // Set first responder before mutating menu items so AppKit layout doesn't reset focus
        searchField?.stringValue = searchQuery
        if let window = statusItem.button?.window {
            window.makeFirstResponder(searchField)
        }
        // Sync progress bar state in case a check started while menu was closed
        updateCheckingState(checker.isChecking)
    }

    func menuDidClose(_ menu: NSMenu) {
        isMenuOpen = false
    }

    // MARK: - Menu mutation (never swaps statusItem.menu)

    private var allPackages: [any BrewPackageProtocol] {
        checker.outdatedFormulae + checker.outdatedCasks
    }

    func refreshMenu() {
        let state = MenuState(
            packages: allPackages,
            searchQuery: searchQuery,
            lastCheckedAt: checker.lastCheckedAt,
            lastError: checker.lastError
        )
        statusItem.button?.title = state.badgeTitle
        updatesMenuItem?.title = state.updatesTitle
        updateSubmenu(showsList: state.showsPackageList)
        if let checked = checker.lastCheckedAt {
            let time = Self.timeFormatter.string(from: checked)
            lastCheckedMenuItem?.title = state.lastCheckFailed
                ? "Last check failed. Showing results from \(time)"
                : "Last checked \(time)"
            lastCheckedMenuItem?.isHidden = false
        }
        updateAllMenuItem?.title = "Update All (\(state.updateAllCount))"
        updateAllMenuItem?.isEnabled = state.updateAllCount > 0
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter
    }()

    private func updateSubmenu(showsList: Bool) {
        guard let updatesItem = updatesMenuItem else { return }
        guard showsList else {
            updatesItem.submenu = nil
            return
        }
        let formulae = filtered(checker.outdatedFormulae)
        let casks = filtered(checker.outdatedCasks)
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        addPackageItems(formulae, to: submenu, header: "Formulae")
        if !casks.isEmpty && !formulae.isEmpty { submenu.addItem(.separator()) }
        addPackageItems(casks, to: submenu, header: "Casks")
        updatesItem.submenu = submenu
    }

    private func addPackageItems<T: BrewPackageProtocol>(_ packages: [T], to submenu: NSMenu, header: String) {
        guard !packages.isEmpty else { return }
        let headerItem = NSMenuItem(title: "\(header) (\(packages.count))", action: nil, keyEquivalent: "")
        headerItem.isEnabled = false
        submenu.addItem(headerItem)
        for pkg in packages {
            let suffix = pkg.isPinned ? " (pinned)" : ""
            let item = NSMenuItem(
                title: "  \(pkg.name)  \(pkg.installedVersions.first ?? "?") → \(pkg.currentVersion)\(suffix)",
                action: pkg.isPinned ? nil : #selector(upgradePackage(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.isEnabled = !pkg.isPinned
            item.representedObject = PackageMenuInfo(
                name: pkg.name,
                installed: pkg.installedVersions.first ?? "?",
                current: pkg.currentVersion,
                kind: pkg.kind
            )
            submenu.addItem(item)
        }
    }

    private func updateCheckingState(_ isChecking: Bool) {
        // When not checking: always restore Check Now (even if menu is closed) so state is clean.
        // When checking: only show progress bar if menu is currently open (prevents it on launch).
        if !isChecking {
            if let progress = progressMenuItem,
               let pidx = stableMenu.items.firstIndex(of: progress) {
                stableMenu.removeItem(at: pidx)
                stableMenu.insertItem(checkNowMenuItem!, at: pidx)
            }
            progressMenuItem = nil
            return
        }

        guard isMenuOpen else { return }
        guard let checkNowItem = checkNowMenuItem,
              let idx = stableMenu.items.firstIndex(of: checkNowItem) else { return }

        if isChecking {
            // Swap Check Now for a progress bar item
            let progressItem = NSMenuItem()
            let container = NSView(frame: NSRect(x: 0, y: 0, width: 200, height: 22))
            let bar = NSProgressIndicator(frame: NSRect(x: 8, y: 4, width: 120, height: 14))
            bar.style = .bar
            bar.isIndeterminate = true
            bar.startAnimation(nil)
            let label = NSTextField(labelWithString: "Fetching…")
            label.frame = NSRect(x: 136, y: 3, width: 64, height: 16)
            label.font = .systemFont(ofSize: 12)
            label.textColor = .secondaryLabelColor
            container.addSubview(bar)
            container.addSubview(label)
            progressItem.view = container
            stableMenu.removeItem(at: idx)
            stableMenu.insertItem(progressItem, at: idx)
            progressMenuItem = progressItem
        }
    }

    // MARK: - Search

    private func filtered<T: BrewPackageProtocol>(_ packages: [T]) -> [T] {
        guard !searchQuery.isEmpty else { return packages }
        return packages.filter { $0.name.localizedCaseInsensitiveContains(searchQuery) }
    }
}

// MARK: - NSSearchFieldDelegate

extension StatusBarController: NSSearchFieldDelegate {
    func controlTextDidChange(_ obj: Notification) {
        guard let field = obj.object as? NSSearchField else { return }
        searchQuery = field.stringValue
        refreshMenu()
    }
}
