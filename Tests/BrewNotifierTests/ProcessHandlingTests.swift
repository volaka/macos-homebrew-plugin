import XCTest
@testable import BrewNotifierCore

final class ProcessHandlingTests: XCTestCase {

    // MARK: - Large output

    func testFetchCompletesWithOutputLargerThanPipeBuffer() throws {
        let brew = try FakeBrew("""
        printf '{"formulae":['
        awk 'BEGIN {
            entry = "{\\"name\\":\\"p%d\\",\\"installed_versions\\":[\\"1\\"],\\"current_version\\":\\"2\\"}"
            for (i = 0; i < 3000; i++) { if (i) printf ","; printf entry, i }
        }'
        printf '],"casks":[]}'
        """)
        let result = finishes(within: 10) { try await brew.brewService.fetchOutdated() }
        XCTAssertEqual(try result?.get().formulae.count, 3000)
    }

    func testReturnsWhenBackgroundChildKeepsPipeOpen() throws {
        let brew = try FakeBrew("sleep 30 &\necho '\(emptyOutdatedJSON)'")
        let result = finishes(within: 10) { try await brew.brewService.fetchOutdated() }
        XCTAssertNotNil(result)
        XCTAssertNoThrow(try result?.get())
    }

    // MARK: - Error messages

    func testFetchFailureReportsBrewsError() throws {
        let brew = try FakeBrew("echo 'Error: the real reason' >&2; sleep 1; exit 1")
        let result = finishes(within: 10) {
            try await brew.brewService.fetchOutdatedWithProgress { _ in }
        }
        XCTAssertThrowsError(try result?.get()) {
            XCTAssertEqual($0.localizedDescription, "brew failed: Error: the real reason")
        }
    }

    func testUpgradeFailureReportsBrewsError() throws {
        let brew = try FakeBrew("echo 'Error: the real reason' >&2; echo 'trailing hint' >&2; sleep 1; exit 1")
        let result = finishes(within: 10) {
            try await brew.upgradeService.upgradeWithProgress(package: "x") { _ in }
        }
        XCTAssertThrowsError(try result?.get()) {
            XCTAssertEqual($0.localizedDescription, "Upgrade failed: Error: the real reason")
        }
    }

    func testSilentFailureReportsExitStatus() throws {
        let brew = try FakeBrew("exit 7")
        let result = finishes(within: 10) { try await brew.upgradeService.upgradeAllWithProgress { _ in } }
        XCTAssertThrowsError(try result?.get()) {
            XCTAssertEqual($0.localizedDescription, "Upgrade failed: exit status 7")
        }
    }

    // MARK: - Streaming

    func testStreamingKeepsLinesAndCharactersWholeAndDeliversTail() throws {
        let brew = try FakeBrew("""
        printf 'Hel'; sleep 0.3; printf 'lo\\n'
        printf '\\342\\234'; sleep 0.3; printf '\\224 done\\n'
        printf 'no newline at end'
        """)
        let collector = LineCollector()
        let result = finishes(within: 10) {
            try await brew.upgradeService.upgradeAllWithProgress { collector.add($0) }
        }
        XCTAssertNoThrow(try result?.get())
        XCTAssertEqual(collector.lines, ["Hello", "✔ done", "no newline at end"])
    }

    // MARK: - Cancellation

    private func cancelUpgrade(_ brew: FakeBrew, after seconds: Double = 0.7) -> Result<Void, Error>? {
        finishes(within: 20) {
            let task = Task { try await brew.upgradeService.upgradeAllWithProgress { _ in } }
            try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            task.cancel()
            try await task.value
        }
    }

    func testCancelStopsBrewAndItsChildren() throws {
        let brew = try FakeBrew("sh -c 'sleep 3; touch child-finished'\ntouch parent-finished")
        let result = cancelUpgrade(brew)
        XCTAssertThrowsError(try result?.get()) { XCTAssertTrue($0 is CancellationError, "\($0)") }
        Thread.sleep(forTimeInterval: 3.5)
        XCTAssertFalse(brew.exists("child-finished"))
        XCTAssertFalse(brew.exists("parent-finished"))
    }

    func testCancelTerminatesBrewThatIgnoresInterrupt() throws {
        let brew = try FakeBrew("trap '' INT\nsleep 15\ntouch finished")
        let result = cancelUpgrade(brew)
        XCTAssertThrowsError(try result?.get()) { XCTAssertTrue($0 is CancellationError, "\($0)") }
        XCTAssertFalse(brew.exists("finished"))
    }

    // MARK: - One brew operation at a time

    func testBrewOperationsDoNotOverlap() throws {
        let brew = try FakeBrew("""
        mkdir running 2>/dev/null || touch overlapped
        sleep 0.5
        rmdir running 2>/dev/null
        echo '\(emptyOutdatedJSON)'
        """)
        let result = finishes(within: 10) {
            async let upgrade: Void = brew.upgradeService.upgradeAllWithProgress { _ in }
            async let fetch = brew.brewService.fetchOutdated()
            _ = try await (upgrade, fetch)
        }
        XCTAssertNoThrow(try result?.get())
        XCTAssertFalse(brew.exists("overlapped"))
    }

    func testCancellingWaitingOperationNeverStartsIt() throws {
        let first = try FakeBrew("sleep 1.5")
        let second = try FakeBrew("touch started")
        let result = finishes(within: 10) {
            let running = Task { try await first.upgradeService.upgradeAllWithProgress { _ in } }
            try await Task.sleep(nanoseconds: 300_000_000)
            let waiting = Task { try await second.upgradeService.upgradeAllWithProgress { _ in } }
            try await Task.sleep(nanoseconds: 300_000_000)
            waiting.cancel()
            let outcome = await waiting.result
            try await running.value
            return outcome
        }
        let outcome = try XCTUnwrap(result?.get())
        XCTAssertThrowsError(try outcome.get()) { XCTAssertTrue($0 is CancellationError, "\($0)") }
        XCTAssertFalse(second.exists("started"))
    }
}
