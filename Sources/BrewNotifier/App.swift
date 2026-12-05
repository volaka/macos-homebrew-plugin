import AppKit
import SwiftUI
import BrewNotifierCore

@main
struct BrewNotifierApp {
    static func main() {
        if CommandLine.arguments.dropFirst().contains("--version") {
            let info = Bundle.main.infoDictionary
            let version = info?["CFBundleShortVersionString"] as? String ?? AppVersion.current
            print("BrewNotifier \(version)")
            exit(0)
        }
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?
    private var checker = UpdateChecker()
    private var wakeObserver: NSObjectProtocol?
    private var terminationReplied = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon — menu bar only app
        NSApp.setActivationPolicy(.accessory)

        statusBarController = StatusBarController(checker: checker)
        checker.start()
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.checker.systemDidWake() }
        }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let controller = statusBarController else { return .terminateNow }
        if controller.hasRunningOperations {
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = "An upgrade is in progress. Quit anyway?"
            alert.addButton(withTitle: "Quit")
            alert.addButton(withTitle: "Cancel")
            guard alert.runModal() == .alertFirstButtonReturn else { return .terminateCancel }
        }
        Task { @MainActor in
            await controller.cancelAllOperations()
            self.finishTermination()
        }
        // Safety net so a stuck brew process can never keep the app from quitting. Longer than the
        // ProcessRunner's interrupt → terminate → kill escalation (two 5 s grace periods).
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 15_000_000_000)
            self.finishTermination()
        }
        return .terminateLater
    }

    private func finishTermination() {
        guard !terminationReplied else { return }
        terminationReplied = true
        NSApp.reply(toApplicationShouldTerminate: true)
    }

    func applicationWillTerminate(_ notification: Notification) {
        checker.stop()
    }
}
