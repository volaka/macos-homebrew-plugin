import Foundation

public enum EventType: Sendable {
    case fetch
    case upgrade(String, kind: PackageKind? = nil)   // detail e.g. "wget 1.21.3 -> 1.21.4"
    case upgradeAll

    public var label: String {
        switch self {
        case .fetch: return "FETCH"
        case .upgrade: return "UPGRADE"
        case .upgradeAll: return "UPGRADE_ALL"
        }
    }

    var command: String {
        switch self {
        case .fetch: return "brew outdated --json=v2"
        case .upgrade(let detail, let kind):
            let pkg = detail.components(separatedBy: " ").first ?? detail
            return "brew upgrade " + (kind.map { "--\($0.rawValue) " } ?? "") + pkg
        case .upgradeAll: return "brew upgrade"
        }
    }

    var detail: String? {
        if case .upgrade(let detail, _) = self { return detail }
        return nil
    }
}

public enum EventResult: Sendable {
    case success(String)
    case failure(EventType, String)  // originating type + error message
}

public struct EventHandle: Sendable {
    let type: EventType
    let startTime: Date
}

/// Thread-safe copy of the log-related settings, so `LogService` can read them on its private queue
/// while `AppSettings` stays main-actor isolated. `AppSettings` writes to it whenever a value changes.
public final class LogConfiguration: @unchecked Sendable {
    private let lock = NSLock()
    private var storedRetentionDays: Int
    private var storedDirectoryPath: String?

    public init(retentionDays: Int = 30, directoryPath: String? = nil) {
        storedRetentionDays = retentionDays
        storedDirectoryPath = directoryPath
    }

    public var retentionDays: Int {
        get { lock.withLock { storedRetentionDays } }
        set { lock.withLock { storedRetentionDays = newValue } }
    }

    public var directoryPath: String? {
        get { lock.withLock { storedDirectoryPath } }
        set { lock.withLock { storedDirectoryPath = newValue } }
    }
}

// Safe: all mutable work (file I/O, the date formatters) runs on the private serial `queue`;
// the remaining stored properties are immutable `let`s and the configuration is lock-protected.
public final class LogService: @unchecked Sendable {
    public static let shared = LogService()

    private let logDirectory: URL
    private let queue = DispatchQueue(label: "com.volaka.BrewNotifier.LogService")
    private let configuration: LogConfiguration

    private let dayFormatter: DateFormatter = {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt
    }()

    private let timestampFormatter: DateFormatter = {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return fmt
    }()

    private let timeFormatter: DateFormatter = {
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm:ss"
        return fmt
    }()

    private static var defaultLogDirectory: URL {
        FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Logs/BrewNotifier")
    }

    public convenience init() {
        self.init(logDirectory: LogService.defaultLogDirectory)
    }

    public init(logDirectory: URL, configuration: LogConfiguration = AppSettings.sharedLogConfiguration) {
        self.logDirectory = logDirectory
        self.configuration = configuration
    }

    public var resolvedLogDirectory: URL {
        if let custom = configuration.directoryPath {
            return URL(fileURLWithPath: custom)
        }
        return logDirectory
    }

    // MARK: - Public API (fire-and-forget, safe to call from @MainActor)

    @discardableResult
    public func beginEvent(_ type: EventType) -> EventHandle {
        let handle = EventHandle(type: type, startTime: Date())
        queue.async { [weak self] in
            guard let self else { return }
            self.ensureDirectoryExists()
            self.pruneOldFiles()
            var header = "--- \(type.label) \(self.timestamp(handle.startTime))"
            if let detail = type.detail { header += " [\(detail)]" }
            header += " ---"
            self.writeLine(header, eventDate: handle.startTime)
            self.writeLine("Running: \(type.command)", eventDate: handle.startTime)
            self.writeLine("=== Output ===", eventDate: handle.startTime)
        }
        return handle
    }

    public func appendLine(_ line: String, to handle: EventHandle) {
        queue.async { [weak self] in
            self?.writeLine(line, eventDate: handle.startTime)
        }
    }

    public func endEvent(_ handle: EventHandle, result: EventResult) {
        queue.async { [weak self] in
            guard let self else { return }
            let endTime = Date()
            let elapsed = Int(endTime.timeIntervalSince(handle.startTime))
            switch result {
            case .success(let summary):
                self.writeLine("=== Result ===", eventDate: handle.startTime)
                self.writeLine(summary, eventDate: handle.startTime)
                self.writeLine("--- END \(self.timeOnly(endTime)) (\(elapsed)s) ---",
                               eventDate: handle.startTime)
            case .failure(let originType, let message):
                self.writeLine(
                    "--- ERROR \(self.timestamp(endTime)) [during \(originType.label)] ---",
                    eventDate: handle.startTime
                )
                self.writeLine(message, eventDate: handle.startTime)
                self.writeLine("--- END ---", eventDate: handle.startTime)
            }
            self.writeLine("", eventDate: handle.startTime)
        }
    }

    /// Blocks until all queued writes complete. Tests only — accessible via @testable import.
    func sync() {
        queue.sync {}
    }

    // MARK: - Private

    private func ensureDirectoryExists() {
        try? FileManager.default.createDirectory(
            at: resolvedLogDirectory, withIntermediateDirectories: true
        )
    }

    private func pruneOldFiles() {
        guard let cutoff = Calendar.current.date(
            byAdding: .day, value: -(configuration.retentionDays), to: Date()
        ) else { return }

        guard let files = try? FileManager.default.contentsOfDirectory(
            at: resolvedLogDirectory, includingPropertiesForKeys: nil
        ) else { return }

        for url in files {
            let name = url.lastPathComponent
            guard name.hasPrefix("runtime-"), name.hasSuffix(".log") else { continue }
            let dateStr = String(name.dropFirst("runtime-".count).dropLast(".log".count))
            guard let fileDate = dayFormatter.date(from: dateStr), fileDate < cutoff else { continue }
            try? FileManager.default.removeItem(at: url)
        }
    }

    private func writeLine(_ line: String, eventDate: Date) {
        let fileName = "runtime-\(dayFormatter.string(from: eventDate)).log"
        let fileURL = resolvedLogDirectory.appendingPathComponent(fileName)
        let data = Data((line + "\n").utf8)
        if FileManager.default.fileExists(atPath: fileURL.path) {
            if let handle = try? FileHandle(forWritingTo: fileURL) {
                handle.seekToEndOfFile()
                handle.write(data)
                try? handle.close()
            }
        } else {
            try? data.write(to: fileURL)
        }
    }

    private func timestamp(_ date: Date) -> String {
        timestampFormatter.string(from: date)
    }

    private func timeOnly(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }
}
