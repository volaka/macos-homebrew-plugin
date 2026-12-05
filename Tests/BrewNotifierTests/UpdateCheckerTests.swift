import XCTest
@testable import BrewNotifierCore

/// A controllable stand-in for `Task.sleep`: records each requested delay and suspends until the test resumes it.
final class FakeSleeper: @unchecked Sendable {
    private let lock = NSLock()
    private var waiters: [Int: CheckedContinuation<Void, Error>] = [:]
    private var cancelled = Set<Int>()
    private var nextID = 0
    private var delays: [TimeInterval] = []

    var requestedDelays: [TimeInterval] { lock.lock(); defer { lock.unlock() }; return delays }
    var pendingCount: Int { lock.lock(); defer { lock.unlock() }; return waiters.count }

    func sleep(_ seconds: TimeInterval) async throws {
        let id = register(seconds)
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                store(continuation, for: id)
            }
        } onCancel: {
            cancel(id)
        }
    }

    private func register(_ seconds: TimeInterval) -> Int {
        lock.lock()
        defer { lock.unlock() }
        nextID += 1
        delays.append(seconds)
        return nextID
    }

    private func store(_ continuation: CheckedContinuation<Void, Error>, for id: Int) {
        lock.lock()
        let wasCancelled = cancelled.contains(id)
        if !wasCancelled { waiters[id] = continuation }
        lock.unlock()
        if wasCancelled { continuation.resume(throwing: CancellationError()) }
    }

    private func cancel(_ id: Int) {
        lock.lock()
        cancelled.insert(id)
        let waiter = waiters.removeValue(forKey: id)
        lock.unlock()
        waiter?.resume(throwing: CancellationError())
    }

    /// Lets the oldest pending wait finish normally.
    func fire() {
        lock.lock()
        let key = waiters.keys.min()
        let waiter = key.flatMap { waiters.removeValue(forKey: $0) }
        lock.unlock()
        waiter?.resume()
    }
}

final class MutableClock: @unchecked Sendable {
    private let lock = NSLock()
    private var current: Date
    init(_ date: Date) { current = date }
    var date: Date {
        get { lock.lock(); defer { lock.unlock() }; return current }
        set { lock.lock(); current = newValue; lock.unlock() }
    }
}

@MainActor
final class UpdateCheckerTests: XCTestCase {
    private let fixedNow = Date(timeIntervalSince1970: 1_800_000_000)
    private let outdatedJSON = """
    {"formulae":[{"name":"git","installed_versions":["1"],"current_version":"2"},
    {"name":"wget","installed_versions":["1"],"current_version":"2"}],
    "casks":[{"name":"iterm2","installed_versions":["1"],"current_version":"2"}]}
    """
    private var checkers: [UpdateChecker] = []

    override func tearDown() async throws {
        checkers.forEach { $0.stop() }
        checkers = []
    }

    private func makeSettings() -> AppSettings {
        AppSettings(defaults: UserDefaults(suiteName: "UpdateCheckerTests-\(UUID().uuidString)")!)
    }

    private func makeChecker(
        _ brew: FakeBrew,
        settings: AppSettings,
        sleeper: FakeSleeper = FakeSleeper(),
        clock: MutableClock? = nil
    ) -> UpdateChecker {
        let clock = clock ?? MutableClock(fixedNow)
        let checker = UpdateChecker(
            service: brew.brewService,
            logger: brew.logger,
            settings: settings,
            sleep: { try await sleeper.sleep($0) },
            now: { clock.date }
        )
        checkers.append(checker)
        return checker
    }

    private func sample() throws -> (formulae: [BrewPackage], casks: [BrewCask]) {
        let response = try JSONDecoder().decode(BrewOutdatedResponse.self, from: Data(outdatedJSON.utf8))
        return (response.formulae, response.casks)
    }

    private func waitUntil(_ message: String, _ condition: () -> Bool) async {
        let deadline = Date().addingTimeInterval(5)
        while !condition() && Date() < deadline { try? await Task.sleep(nanoseconds: 10_000_000) }
        XCTAssertTrue(condition(), message)
    }

    func testOverlappingChecksRunBrewOnce() async throws {
        let brew = try FakeBrew("echo run >> runs\nsleep 0.5\necho '\(emptyOutdatedJSON)'")
        let checker = makeChecker(brew, settings: makeSettings())
        checker.checkNow()
        checker.checkNow()
        try await Task.sleep(nanoseconds: 2_000_000_000)
        XCTAssertEqual(brew.contents("runs"), "run\n")
        XCTAssertFalse(checker.isChecking)
    }

    func testIntervalModeRequestsConfiguredMinutes() async throws {
        let brew = try FakeBrew("echo '\(emptyOutdatedJSON)'")
        let settings = makeSettings()
        settings.scheduleMode = .interval
        settings.checkIntervalMinutes = 15
        let sleeper = FakeSleeper()
        let checker = makeChecker(brew, settings: settings, sleeper: sleeper)
        checker.start()
        await waitUntil("a wait is requested") { sleeper.pendingCount == 1 }
        XCTAssertEqual(sleeper.requestedDelays, [900])
    }

    func testDailyModeRequestsDelayFromInjectedNow() async throws {
        let brew = try FakeBrew("echo '\(emptyOutdatedJSON)'")
        let settings = makeSettings()
        settings.scheduleMode = .daily
        settings.dailyStartHour = 9
        let sleeper = FakeSleeper()
        let checker = makeChecker(brew, settings: settings, sleeper: sleeper)
        checker.start()
        await waitUntil("a wait is requested") { sleeper.pendingCount == 1 }
        let expected = DailySchedule.secondsUntilNextFire(targetHour: 9, from: fixedNow)
        XCTAssertEqual(sleeper.requestedDelays, [expected])
    }

    func testRescheduleLeavesExactlyOnePendingWait() async throws {
        let brew = try FakeBrew("echo '\(emptyOutdatedJSON)'")
        let settings = makeSettings()
        settings.scheduleMode = .daily
        let sleeper = FakeSleeper()
        let checker = makeChecker(brew, settings: settings, sleeper: sleeper)
        checker.start()
        await waitUntil("first wait") { sleeper.pendingCount == 1 }
        settings.dailyStartHour = 14
        checker.reschedule()
        await waitUntil("second wait requested") { sleeper.requestedDelays.count == 2 }
        await waitUntil("old wait cancelled") { sleeper.pendingCount == 1 }
        checker.reschedule()
        checker.reschedule()
        await waitUntil("settled") { sleeper.pendingCount == 1 && sleeper.requestedDelays.count >= 3 }
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertEqual(sleeper.pendingCount, 1)
        let expected = DailySchedule.secondsUntilNextFire(targetHour: 14, from: fixedNow)
        XCTAssertEqual(sleeper.requestedDelays[1], expected)
    }

    func testFiringTheWaitRunsACheckAndSchedulesTheNext() async throws {
        let brew = try FakeBrew("echo run >> runs\necho '\(emptyOutdatedJSON)'")
        let sleeper = FakeSleeper()
        let checker = makeChecker(brew, settings: makeSettings(), sleeper: sleeper)
        checker.reschedule()
        await waitUntil("first wait") { sleeper.pendingCount == 1 }
        XCTAssertEqual(brew.contents("runs"), "")
        sleeper.fire()
        await waitUntil("check ran") { checker.lastCheckedAt != nil }
        await waitUntil("next wait") { sleeper.pendingCount == 1 && sleeper.requestedDelays.count == 2 }
        XCTAssertEqual(brew.contents("runs"), "run\n")
    }

    func testChangingIgnoreListRefiltersWithoutRunningBrew() throws {
        let brew = try FakeBrew("echo run >> runs\necho '\(emptyOutdatedJSON)'")
        let settings = makeSettings()
        let checker = makeChecker(brew, settings: settings)
        let result = try sample()
        checker.updateResults(formulae: result.formulae, casks: result.casks)
        XCTAssertEqual(checker.outdatedFormulae.map(\.name), ["git", "wget"])
        settings.ignoredPackages = ["git", "iterm2"]
        XCTAssertEqual(checker.outdatedFormulae.map(\.name), ["wget"])
        XCTAssertTrue(checker.outdatedCasks.isEmpty)
        settings.ignoredPackages = []
        XCTAssertEqual(checker.outdatedFormulae.map(\.name), ["git", "wget"])
        XCTAssertEqual(checker.outdatedCasks.map(\.name), ["iterm2"])
        XCTAssertFalse(brew.exists("runs"))
    }

    func testUpdateResultsAppliesIgnoreListAndSetsLastChecked() throws {
        let brew = try FakeBrew("echo '\(emptyOutdatedJSON)'")
        let settings = makeSettings()
        settings.ignoredPackages = ["wget"]
        let checker = makeChecker(brew, settings: settings)
        XCTAssertNil(checker.lastCheckedAt)
        let result = try sample()
        checker.updateResults(formulae: result.formulae, casks: result.casks)
        XCTAssertEqual(checker.outdatedFormulae.map(\.name), ["git"])
        XCTAssertEqual(checker.lastCheckedAt, fixedNow)
    }

    func testRecordFailureSetsErrorWithoutTouchingLastChecked() throws {
        let brew = try FakeBrew("echo '\(emptyOutdatedJSON)'")
        let checker = makeChecker(brew, settings: makeSettings())
        let result = try sample()
        checker.updateResults(formulae: result.formulae, casks: result.casks)
        checker.recordFailure("boom")
        XCTAssertEqual(checker.lastError, "boom")
        XCTAssertEqual(checker.lastCheckedAt, fixedNow)
    }

    func testLastCheckedAtSetOnSuccessAndUnchangedOnFailure() async throws {
        let brew = try FakeBrew("if [ -f fail ]; then echo nope >&2; exit 1; fi\necho '\(emptyOutdatedJSON)'")
        let clock = MutableClock(fixedNow)
        let checker = makeChecker(brew, settings: makeSettings(), clock: clock)
        checker.checkNow()
        await waitUntil("success recorded") { checker.lastCheckedAt == self.fixedNow && !checker.isChecking }
        XCTAssertNil(checker.lastError)
        FileManager.default.createFile(atPath: brew.directory.appendingPathComponent("fail").path, contents: nil)
        clock.date = fixedNow.addingTimeInterval(600)
        checker.checkNow()
        await waitUntil("failure recorded") { checker.lastError != nil && !checker.isChecking }
        XCTAssertEqual(checker.lastCheckedAt, fixedNow)
    }

    func testSystemDidWakeChecksWhenOverdueAndReschedules() async throws {
        let brew = try FakeBrew("echo run >> runs\necho '\(emptyOutdatedJSON)'")
        let settings = makeSettings()
        settings.checkIntervalMinutes = 60
        let sleeper = FakeSleeper()
        let clock = MutableClock(fixedNow)
        let checker = makeChecker(brew, settings: settings, sleeper: sleeper, clock: clock)
        checker.reschedule()
        await waitUntil("first wait") { sleeper.pendingCount == 1 }
        clock.date = fixedNow.addingTimeInterval(3 * 3600)
        checker.systemDidWake()
        await waitUntil("check ran") { checker.lastCheckedAt == clock.date }
        await waitUntil("rescheduled") { sleeper.requestedDelays.count == 2 && sleeper.pendingCount == 1 }
        XCTAssertEqual(brew.contents("runs"), "run\n")
    }

    func testSystemDidWakeDoesNotCheckWhenNotDue() async throws {
        let brew = try FakeBrew("echo run >> runs\necho '\(emptyOutdatedJSON)'")
        let sleeper = FakeSleeper()
        let clock = MutableClock(fixedNow)
        let checker = makeChecker(brew, settings: makeSettings(), sleeper: sleeper, clock: clock)
        checker.reschedule()
        await waitUntil("first wait") { sleeper.pendingCount == 1 }
        clock.date = fixedNow.addingTimeInterval(60)
        checker.systemDidWake()
        await waitUntil("rescheduled") { sleeper.requestedDelays.count == 2 && sleeper.pendingCount == 1 }
        try await Task.sleep(nanoseconds: 200_000_000)
        XCTAssertFalse(brew.exists("runs"))
        XCTAssertNil(checker.lastCheckedAt)
    }
}
