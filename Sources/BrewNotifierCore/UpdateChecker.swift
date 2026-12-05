import Foundation
import Combine

@MainActor
public final class UpdateChecker: ObservableObject {
    @Published public private(set) var outdatedFormulae: [BrewPackage] = []
    @Published public private(set) var outdatedCasks: [BrewCask] = []
    @Published public private(set) var lastError: String?
    @Published public private(set) var isChecking = false
    @Published public private(set) var lastCheckedAt: Date?

    public var totalCount: Int { outdatedFormulae.count + outdatedCasks.count }

    public let settings: AppSettings
    private let service: BrewService
    private let logger: LogService
    private let sleep: @Sendable (TimeInterval) async throws -> Void
    private let now: @Sendable () -> Date
    private var loop: Task<Void, Never>?
    private var nextCheckAt: Date?
    private var rawFormulae: [BrewPackage] = []
    private var rawCasks: [BrewCask] = []
    private var ignoreSubscription: AnyCancellable?

    public init(
        service: BrewService = BrewService(),
        logger: LogService = .shared,
        settings: AppSettings = .shared,
        sleep: @escaping @Sendable (TimeInterval) async throws -> Void = UpdateChecker.taskSleep,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.service = service
        self.logger = logger
        self.settings = settings
        self.sleep = sleep
        self.now = now
        // `$ignoredPackages` emits the new value before it is stored, so use the emitted value.
        ignoreSubscription = settings.$ignoredPackages
            .dropFirst()
            .sink { [weak self] ignored in
                MainActor.assumeIsolated { self?.applyIgnoreList(Set(ignored)) }
            }
    }

    public nonisolated static let taskSleep: @Sendable (TimeInterval) async throws -> Void = { seconds in
        try await Task.sleep(nanoseconds: UInt64(max(0, seconds) * 1_000_000_000))
    }

    public func start() {
        reschedule()
        checkNow()
    }

    public func stop() {
        loop?.cancel()
        loop = nil
        nextCheckAt = nil
    }

    public func checkNow() {
        Task { await check() }
    }

    /// Called after a check that ran elsewhere (e.g. the Check Now window) succeeds.
    public func updateResults(formulae: [BrewPackage], casks: [BrewCask]) {
        rawFormulae = formulae
        rawCasks = casks
        applyIgnoreList(Set(settings.ignoredPackages))
        lastError = nil
        lastCheckedAt = now()
    }

    /// Called after a check that ran elsewhere fails.
    public func recordFailure(_ message: String) {
        lastError = message
    }

    /// Cancels the pending wait and starts a new one, so at most one is ever pending.
    public func reschedule() {
        loop?.cancel()
        nextCheckAt = nil
        loop = Task { await runLoop() }
    }

    /// Checks immediately if a scheduled check came due while the Mac slept, then reschedules.
    public func systemDidWake() {
        if let due = nextCheckAt, now() >= due {
            checkNow()
        }
        reschedule()
    }

    // MARK: - Private

    private func runLoop() async {
        while !Task.isCancelled {
            let delay = nextDelay()
            nextCheckAt = now().addingTimeInterval(delay)
            do {
                try await sleep(delay)
            } catch {
                return
            }
            if Task.isCancelled { return }
            checkNow()
        }
    }

    private func nextDelay() -> TimeInterval {
        switch settings.scheduleMode {
        case .interval:
            return TimeInterval(settings.checkIntervalMinutes * 60)
        case .daily:
            return DailySchedule.secondsUntilNextFire(targetHour: settings.dailyStartHour, from: now())
        }
    }

    private func applyIgnoreList(_ ignored: Set<String>) {
        outdatedFormulae = rawFormulae.filter { !ignored.contains($0.name) }
        outdatedCasks = rawCasks.filter { !ignored.contains($0.name) }
    }

    private func check() async {
        // A check that is already running or waiting for its turn will deliver fresh results.
        guard !isChecking else { return }
        isChecking = true
        lastError = nil
        let log = FetchLog(logger: logger)
        do {
            let result = try await service.fetchOutdatedWithProgress(
                onStart: { log.begin() },
                progressHandler: { log.append($0) }
            )
            updateResults(formulae: result.formulae, casks: result.casks)
            let summary = "\(outdatedFormulae.count) formulae outdated, \(outdatedCasks.count) casks outdated"
            log.end(.success(summary))
        } catch {
            lastError = error.localizedDescription
            log.end(.failure(.fetch, error.localizedDescription))
        }
        isChecking = false
    }
}

/// Opens the log entry when `brew` actually starts, so entries of queued operations don't interleave.
private final class FetchLog: @unchecked Sendable {
    private let logger: LogService
    private let lock = NSLock()
    private var handle: EventHandle?

    init(logger: LogService) {
        self.logger = logger
    }

    @discardableResult
    func begin() -> EventHandle {
        lock.lock()
        defer { lock.unlock() }
        let current = handle ?? logger.beginEvent(.fetch)
        handle = current
        return current
    }

    func append(_ line: String) {
        logger.appendLine(line, to: begin())
    }

    func end(_ result: EventResult) {
        logger.endEvent(begin(), result: result)
    }
}
