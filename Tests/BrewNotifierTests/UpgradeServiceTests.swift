import XCTest
@testable import BrewNotifierCore

final class UpgradeServiceTests: XCTestCase {

    func testUpgradeThrowsWhenBrewNotFound() async throws {
        let service = UpgradeService(brewPathOverride: "/nonexistent/brew")
        do {
            try await service.upgradeWithProgress(package: "git", kind: .formula) { _ in }
            XCTFail("Expected brewNotFound")
        } catch UpgradeServiceError.brewNotFound {
            // pass
        }
    }

    func testUpgradeSucceedsWithStub() async throws {
        let service = UpgradeService(stubbedExitCode: 0, stubbedStderr: "")
        try await service.upgradeWithProgress(package: "git", kind: .formula) { _ in }  // should not throw
    }

    func testUpgradeFailsWithNonZeroExit() async throws {
        let service = UpgradeService(stubbedExitCode: 1, stubbedStderr: "Error: git not installed")
        do {
            try await service.upgradeWithProgress(package: "git", kind: .formula) { _ in }
            XCTFail("Expected executionFailed")
        } catch UpgradeServiceError.executionFailed(let msg) {
            XCTAssertTrue(msg.contains("git not installed"))
        }
    }

    func testErrorDescription() {
        XCTAssertNotNil(UpgradeServiceError.brewNotFound.errorDescription)
        XCTAssertNotNil(UpgradeServiceError.executionFailed("x").errorDescription)
    }

    func testUpgradeWithProgressSucceedsWithStub() async throws {
        let service = UpgradeService(stubbedExitCode: 0)
        let lines = LineCollector()
        try await service.upgradeWithProgress(package: "git", kind: .formula) { line in
            lines.add(line)
        }
        // Stubbed path — just verify no throw
    }

    func testUpgradeAllWithProgressSucceedsWithStub() async throws {
        let service = UpgradeService(stubbedExitCode: 0)
        try await service.upgradeEverything { _ in }
    }
}

final class UpgradeArgumentsTests: XCTestCase {
    private let recorder = #"echo "$@" >> args"#

    private func upgradeAll(
        _ brew: FakeBrew, formulae: [String], casks: [String]
    ) -> Result<Void, Error>? {
        finishes(within: 10) {
            try await brew.upgradeService.upgradeAllWithProgress(
                formulae: formulae, casks: casks, onStart: nil) { _ in }
        }
    }

    func testSingleFormulaUsesFormulaFlag() throws {
        let brew = try FakeBrew(recorder)
        let result = finishes(within: 10) {
            try await brew.upgradeService.upgradeWithProgress(package: "node", kind: .formula) { _ in }
        }
        XCTAssertNoThrow(try result?.get())
        XCTAssertEqual(brew.contents("args"), "upgrade --formula node\n")
    }

    func testSingleCaskUsesCaskFlag() throws {
        let brew = try FakeBrew(recorder)
        let result = finishes(within: 10) {
            try await brew.upgradeService.upgradeWithProgress(package: "firefox", kind: .cask) { _ in }
        }
        XCTAssertNoThrow(try result?.get())
        XCTAssertEqual(brew.contents("args"), "upgrade --cask firefox\n")
    }

    func testUpdateAllRunsFormulaeThenCasksByName() throws {
        let brew = try FakeBrew(recorder)
        XCTAssertNoThrow(try upgradeAll(brew, formulae: ["git", "wget"], casks: ["wget", "firefox"])?.get())
        XCTAssertEqual(brew.contents("args"), "upgrade --formula git wget\nupgrade --cask wget firefox\n")
    }

    func testUpdateAllWithFormulaeOnlySkipsCaskStep() throws {
        let brew = try FakeBrew(recorder)
        XCTAssertNoThrow(try upgradeAll(brew, formulae: ["git"], casks: [])?.get())
        XCTAssertEqual(brew.contents("args"), "upgrade --formula git\n")
    }

    func testUpdateAllWithCasksOnlySkipsFormulaStep() throws {
        let brew = try FakeBrew(recorder)
        XCTAssertNoThrow(try upgradeAll(brew, formulae: [], casks: ["firefox"])?.get())
        XCTAssertEqual(brew.contents("args"), "upgrade --cask firefox\n")
    }

    func testUpdateAllWithEmptyListsNeverRunsBrew() throws {
        let brew = try FakeBrew(recorder)
        XCTAssertNoThrow(try upgradeAll(brew, formulae: [], casks: [])?.get())
        XCTAssertFalse(brew.exists("args"))
    }

    func testFormulaFailureStillRunsCasksThenThrows() throws {
        let brew = try FakeBrew("""
        \(recorder)
        case "$*" in *--formula*) echo 'Error: formula broke' >&2; exit 1;; esac
        """)
        let result = upgradeAll(brew, formulae: ["git"], casks: ["firefox"])
        XCTAssertThrowsError(try result?.get()) {
            XCTAssertEqual($0.localizedDescription, "Upgrade failed: Error: formula broke")
        }
        XCTAssertEqual(brew.contents("args"), "upgrade --formula git\nupgrade --cask firefox\n")
    }

    func testUpdateAllWritesOneLogEvent() throws {
        let brew = try FakeBrew(recorder)
        let logger = brew.logger
        let service = UpgradeService(brewPathOverride: brew.path, logger: logger)
        let result = finishes(within: 10) {
            try await service.upgradeAllWithProgress(formulae: ["git"], casks: ["firefox"], onStart: nil) { _ in }
        }
        XCTAssertNoThrow(try result?.get())
        logger.sync()
        let logs = brew.directory.appendingPathComponent("logs")
        let files = try FileManager.default.contentsOfDirectory(atPath: logs.path)
        let text = try String(contentsOf: logs.appendingPathComponent(try XCTUnwrap(files.first)), encoding: .utf8)
        XCTAssertEqual(text.components(separatedBy: "--- UPGRADE_ALL ").count - 1, 1)
    }
}
