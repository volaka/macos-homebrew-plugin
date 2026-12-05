import AppKit
import SwiftUI
import BrewNotifierCore

extension StatusBarController {
    @objc func statusBarButtonClicked() {
        statusItem.button?.performClick(nil)
    }

    @objc func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    /// Asks before upgrading unless the user chose "Don't ask again". Returns whether to go ahead.
    private func confirmUpgrade(_ text: UpgradeConfirmation) -> Bool {
        let settings = checker.settings
        guard settings.confirmBeforeUpgrading else { return true }
        // An accessory app is not frontmost, so bring it forward or the alert hides behind other windows.
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = text.message
        alert.informativeText = text.detail
        alert.addButton(withTitle: "Upgrade")
        alert.addButton(withTitle: "Cancel")
        alert.showsSuppressionButton = true
        alert.suppressionButton?.title = "Don't ask again"
        let confirmed = alert.runModal() == .alertFirstButtonReturn
        // Only remember "Don't ask again" when the user actually went ahead.
        if confirmed && alert.suppressionButton?.state == .on {
            settings.confirmBeforeUpgrading = false
        }
        return confirmed
    }

    @objc func checkNow() {
        if let existing = checkNowWindowController {
            existing.window?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let windowController = CheckNowWindowController(
            service: BrewService(),
            onComplete: { [weak self] formulae, casks in
                self?.checker.updateResults(formulae: formulae, casks: casks)
            },
            onFailure: { [weak self] message in self?.checker.recordFailure(message) }
        )
        checkNowWindowController = windowController
        windowController.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        windowController.startCheck()
        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: windowController.window,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkNowWindowController = nil }
        }
    }

    @objc func upgradePackage(_ sender: NSMenuItem) {
        guard let info = sender.representedObject as? PackageMenuInfo else { return }
        // Keyed by kind too: a formula and a cask may share a name.
        let windowKey = "\(info.kind.rawValue):\(info.name)"
        if let existing = upgradeWindowControllers[windowKey] {
            existing.window?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let text = UpgradeConfirmation.single(name: info.name, installed: info.installed, current: info.current)
        guard confirmUpgrade(text) else { return }
        let windowController = UpgradeWindowController(
            target: .single(name: info.name, kind: info.kind, from: info.installed, newVersion: info.current),
            onComplete: { [weak self] in self?.checker.checkNow() }
        )
        upgradeWindowControllers[windowKey] = windowController
        windowController.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        windowController.startUpgrade()
        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: windowController.window,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { _ = self?.upgradeWindowControllers.removeValue(forKey: windowKey) }
        }
    }

    @objc func upgradeAll() {
        if let existing = upgradeAllWindowController {
            existing.window?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let plan = UpdateAllPlan(packages: checker.outdatedFormulae + checker.outdatedCasks)
        guard !(plan.formulae.isEmpty && plan.casks.isEmpty) else { return }
        guard confirmUpgrade(UpgradeConfirmation.all(names: plan.formulae + plan.casks)) else { return }
        let windowController = UpgradeWindowController(
            target: .all(formulae: plan.formulae, casks: plan.casks),
            onComplete: { [weak self] in self?.checker.checkNow() }
        )
        upgradeAllWindowController = windowController
        windowController.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        windowController.startUpgrade()
        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: windowController.window,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.upgradeAllWindowController = nil }
        }
    }

    @objc func openSettings() {
        if settingsWindowController == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 400, height: 340),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window.title = "Brew Notifier Settings"
            window.center()
            window.contentView = NSHostingView(rootView: SettingsView(checker: checker))
            settingsWindowController = NSWindowController(window: window)
        }
        settingsWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
