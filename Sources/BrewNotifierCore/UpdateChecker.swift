import Foundation
import Combine

@MainActor
public final class UpdateChecker: ObservableObject {
    @Published public private(set) var outdatedFormulae: [BrewPackage] = []
    @Published public private(set) var outdatedCasks: [BrewCask] = []
    @Published public private(set) var lastError: String?
    @Published public private(set) var isChecking = false

    public var totalCount: Int { outdatedFormulae.count + outdatedCasks.count }

    private let service: BrewService
    private let logger: LogService
    private var timer: Timer?
    public var settings: AppSettings { AppSettings.shared }

    public init(service: BrewService = BrewService(), logger: LogService = .shared) {
        self.service = service
        self.logger = logger
    }

    public func start() {
        scheduleTimer()
        Task { await check() }
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
    }

    public func checkNow() {
        Task { await check() }
    }

    /// Called by CheckNowWindowController after it completes a check.
    public func updateResults(formulae: [BrewPackage], casks: [BrewCask]) {
        outdatedFormulae = formulae
        outdatedCasks = casks
    }

    public func reschedule() {
        stop()
        scheduleTimer()
    }

    // MARK: - Private

    private func scheduleTimer() {
        switch settings.scheduleMode {
        case .interval:
            let interval = TimeInterval(settings.checkIntervalMinutes * 60)
            timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
                Task { await self?.check() }
            }
        case .daily:
            scheduleDailyTimer()
        }
    }

    private func scheduleDailyTimer() {
        let delay = DailySchedule.secondsUntilNextFire(targetHour: settings.dailyStartHour)
        timer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            Task {
                await self?.check()
                await self?.scheduleDailyTimer()
            }
        }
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
            let ignored = Set(settings.ignoredPackages)
            outdatedFormulae = result.formulae.filter { !ignored.contains($0.name) }
            outdatedCasks = result.casks.filter { !ignored.contains($0.name) }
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
