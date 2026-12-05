import XCTest
@testable import BrewNotifierCore

@MainActor
final class UpdateCheckerTests: XCTestCase {

    func testOverlappingChecksRunBrewOnce() async throws {
        let brew = try FakeBrew("echo run >> runs\nsleep 0.5\necho '\(emptyOutdatedJSON)'")
        let checker = UpdateChecker(service: brew.brewService, logger: brew.logger)
        checker.checkNow()
        checker.checkNow()
        try await Task.sleep(nanoseconds: 2_000_000_000)
        XCTAssertEqual(brew.contents("runs"), "run\n")
        XCTAssertFalse(checker.isChecking)
    }
}
