import Foundation
import Combine

public enum ScheduleMode: String {
    case interval
    case daily
}

@MainActor
public final class AppSettings: ObservableObject {
    /// Log settings shared with `LogService.shared`, readable from any thread.
    public nonisolated static let sharedLogConfiguration = LogConfiguration()
    public static let shared = AppSettings(logConfiguration: sharedLogConfiguration)

    /// Mirror of `logRetentionDays` and `logDirectoryPath` for `LogService`.
    public nonisolated let logConfiguration: LogConfiguration

    @Published public var checkIntervalMinutes: Int {
        didSet { defaults.set(checkIntervalMinutes, forKey: Keys.checkInterval) }
    }

    @Published public var scheduleMode: ScheduleMode {
        didSet { defaults.set(scheduleMode.rawValue, forKey: Keys.scheduleMode) }
    }

    @Published public var dailyStartHour: Int {
        didSet { defaults.set(dailyStartHour, forKey: Keys.dailyStartHour) }
    }

    @Published public var ignoredPackages: [String] {
        didSet { defaults.set(ignoredPackages, forKey: Keys.ignoredPackages) }
    }

    @Published public var logRetentionDays: Int {
        didSet {
            defaults.set(logRetentionDays, forKey: Keys.logRetentionDays)
            logConfiguration.retentionDays = logRetentionDays
        }
    }

    @Published public var logDirectoryPath: String? {
        didSet {
            defaults.set(logDirectoryPath, forKey: Keys.logDirectoryPath)
            logConfiguration.directoryPath = logDirectoryPath
        }
    }

    /// Whether to ask before a single upgrade or Update All. Defaults to `true`.
    @Published public var confirmBeforeUpgrading: Bool {
        didSet { defaults.set(confirmBeforeUpgrading, forKey: Keys.confirmBeforeUpgrading) }
    }

    private let defaults: UserDefaults

    private enum Keys {
        static let checkInterval = "checkIntervalMinutes"
        static let scheduleMode = "scheduleMode"
        static let dailyStartHour = "dailyStartHour"
        static let ignoredPackages = "ignoredPackages"
        static let logRetentionDays = "logRetentionDays"
        static let logDirectoryPath = "logDirectoryPath"
        static let confirmBeforeUpgrading = "confirmBeforeUpgrading"
    }

    public init(defaults: UserDefaults = .standard, logConfiguration: LogConfiguration = LogConfiguration()) {
        self.defaults = defaults
        self.logConfiguration = logConfiguration

        let storedInterval = defaults.integer(forKey: Keys.checkInterval)
        checkIntervalMinutes = storedInterval > 0 ? storedInterval : 60

        let storedMode = defaults.string(forKey: Keys.scheduleMode)
        scheduleMode = ScheduleMode(rawValue: storedMode ?? "") ?? .interval

        let storedHour = defaults.object(forKey: Keys.dailyStartHour) as? Int
        dailyStartHour = storedHour ?? 9

        ignoredPackages = defaults.stringArray(forKey: Keys.ignoredPackages) ?? []

        let storedRetention = defaults.object(forKey: Keys.logRetentionDays) as? Int
        logRetentionDays = storedRetention ?? 30

        logDirectoryPath = defaults.string(forKey: Keys.logDirectoryPath)

        confirmBeforeUpgrading = defaults.object(forKey: Keys.confirmBeforeUpgrading) as? Bool ?? true
        logConfiguration.retentionDays = logRetentionDays
        logConfiguration.directoryPath = logDirectoryPath
    }
}
