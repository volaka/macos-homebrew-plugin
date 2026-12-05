import AppKit
import BrewNotifierCore

enum UpgradeTarget {
    case single(name: String, kind: PackageKind, from: String, newVersion: String)
    case all(formulae: [String], casks: [String])
}

@MainActor
final class UpgradeWindowController: NSWindowController, NSWindowDelegate {
    private let target: UpgradeTarget
    private let service: UpgradeService
    private let onComplete: (() -> Void)?

    private var spinner: NSProgressIndicator!
    private var logView: NSTextView!
    private var statusLabel: NSTextField!
    private var actionButton: NSButton!
    private var upgradeTask: Task<Void, Never>?
    private var finished = false

    /// True while the brew operation has started and not yet ended (or been cancelled).
    var isOperationRunning: Bool { upgradeTask != nil && !finished }

    /// Cancels the operation and waits until it has stopped.
    func cancelAndWait() async {
        upgradeTask?.cancel()
        await upgradeTask?.value
    }

    init(target: UpgradeTarget,
         service: UpgradeService = UpgradeService(),
         onComplete: (() -> Void)? = nil) {
        self.target = target
        self.service = service
        self.onComplete = onComplete

        let title: String
        switch target {
        case .single(let name, _, _, _): title = "Upgrading \(name)"
        case .all:                    title = "Upgrading All Packages"
        }

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
            styleMask: [.titled, .closable, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.title = title
        panel.isFloatingPanel = true
        panel.center()

        super.init(window: panel)
        panel.delegate = self
        buildUI(panel: panel)
    }

    required init?(coder: NSCoder) { fatalError() }

    private func buildUI(panel: NSPanel) {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false

        spinner = NSProgressIndicator()
        spinner.style = .spinning
        spinner.isIndeterminate = true
        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.startAnimation(nil)

        statusLabel = NSTextField(labelWithString: "Waiting for another brew operation…")
        statusLabel.font = .systemFont(ofSize: 13)
        statusLabel.alignment = .center
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        let scrollView = makeScrollView()

        actionButton = NSButton(title: "Cancel", target: self, action: #selector(cancelOrClose))
        actionButton.bezelStyle = .rounded
        actionButton.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(spinner)
        container.addSubview(statusLabel)
        container.addSubview(scrollView)
        container.addSubview(actionButton)
        panel.contentView = container

        applyConstraints(container: container, scrollView: scrollView)
    }

    private func makeScrollView() -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .bezelBorder
        let textView = NSTextView()
        textView.isEditable = false
        textView.isSelectable = true
        textView.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        textView.backgroundColor = NSColor.textBackgroundColor
        textView.textContainerInset = NSSize(width: 4, height: 4)
        textView.autoresizingMask = [.width]
        scrollView.documentView = textView
        logView = textView
        return scrollView
    }

    private func applyConstraints(container: NSView, scrollView: NSScrollView) {
        NSLayoutConstraint.activate([
            container.widthAnchor.constraint(equalToConstant: 400),
            container.heightAnchor.constraint(equalToConstant: 300),
            spinner.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            spinner.topAnchor.constraint(equalTo: container.topAnchor, constant: 16),
            statusLabel.topAnchor.constraint(equalTo: spinner.bottomAnchor, constant: 8),
            statusLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            statusLabel.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            scrollView.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 8),
            scrollView.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            scrollView.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            scrollView.bottomAnchor.constraint(equalTo: actionButton.topAnchor, constant: -8),
            actionButton.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            actionButton.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -12)
        ])
    }

    private var runningLabel: String {
        switch target {
        case .single(let name, _, let from, let newVersion): return "\(name)  \(from) → \(newVersion)"
        case .all:                                        return "Running brew upgrade…"
        }
    }

    func startUpgrade() {
        let label = runningLabel
        let started: @Sendable () -> Void = {
            DispatchQueue.main.async { self.statusLabel.stringValue = label }
        }
        let progress: @Sendable (String) -> Void = { line in
            DispatchQueue.main.async { self.appendLog(line) }
        }
        upgradeTask = Task {
            defer { finished = true }
            do {
                let successLabel: String
                switch target {
                case .single(let name, let kind, let from, let newVersion):
                    try await service.upgradeWithProgress(
                        package: name,
                        kind: kind,
                        logDetail: "\(name) \(from) -> \(newVersion)",
                        onStart: started,
                        progressHandler: progress
                    )
                    successLabel = "✅ Updated to \(newVersion)"
                case .all(let formulae, let casks):
                    try await service.upgradeAllWithProgress(
                        formulae: formulae,
                        casks: casks,
                        onStart: started,
                        progressHandler: progress
                    )
                    successLabel = "✅ All packages upgraded"
                }
                spinner.stopAnimation(nil)
                spinner.isHidden = true
                statusLabel.stringValue = successLabel
                actionButton.title = "Done"
                onComplete?()
            } catch is CancellationError {
                // The window is already closed. brew may have changed something before stopping.
                onComplete?()
            } catch {
                spinner.stopAnimation(nil)
                spinner.isHidden = true
                statusLabel.stringValue = "❌ \(error.localizedDescription)"
                actionButton.title = "Close"
                // Some packages may have been upgraded before the failure, so refresh the list.
                onComplete?()
            }
        }
    }

    private func appendLog(_ line: String) {
        guard let storage = logView.textStorage else { return }
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .regular),
            .foregroundColor: NSColor.labelColor
        ]
        storage.append(NSAttributedString(string: line + "\n", attributes: attrs))
        logView.scrollToEndOfDocument(nil)
    }

    @objc private func cancelOrClose() {
        close()
    }

    /// Both the Cancel button and the title bar's close button end up here.
    func windowWillClose(_ notification: Notification) {
        upgradeTask?.cancel()
    }
}
