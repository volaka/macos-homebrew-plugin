import XCTest
@testable import BrewNotifierCore

private struct StubPackage: BrewPackageProtocol {
    var name: String
    var installedVersions: [String] = ["1.0"]
    var currentVersion: String = "2.0"
    var kind: PackageKind = .formula
    var isPinned: Bool = false
}

final class MenuStateTests: XCTestCase {
    private let when = Date(timeIntervalSince1970: 1_000)

    private func state(_ packages: [StubPackage] = [], query: String = "",
                       checked: Date? = nil, error: String? = nil) -> MenuState {
        MenuState(packages: packages, searchQuery: query, lastCheckedAt: checked, lastError: error)
    }

    func testCheckingBeforeAnyResult() {
        let result = state()
        XCTAssertEqual(result.updatesTitle, "Checking…")
        XCTAssertEqual(result.badgeTitle, "")
        XCTAssertFalse(result.showsPackageList)
    }

    func testFailureWithNothingKnown() {
        let result = state(error: "boom")
        XCTAssertEqual(result.updatesTitle, "Check failed. See Settings")
        XCTAssertEqual(result.badgeTitle, " !")
    }

    func testNeverUpToDateWithoutSuccess() {
        XCTAssertNotEqual(state().updatesTitle, "All packages up to date")
        XCTAssertNotEqual(state(error: "x").updatesTitle, "All packages up to date")
    }

    func testUpToDateAfterSuccessWithEmptyList() {
        let result = state(checked: when)
        XCTAssertEqual(result.updatesTitle, "All packages up to date")
        XCTAssertEqual(result.badgeTitle, "")
        XCTAssertEqual(result.updateAllCount, 0)
    }

    func testFailureAfterEarlierSuccessIsFlagged() {
        XCTAssertTrue(state([StubPackage(name: "wget")], checked: when, error: "boom").lastCheckFailed)
        XCTAssertTrue(state(checked: when, error: "boom").lastCheckFailed)
        XCTAssertFalse(state(checked: when).lastCheckFailed)
        XCTAssertFalse(state(error: "boom").lastCheckFailed, "nothing known yet: the title says so instead")
    }

    func testListTitleAndBadge() {
        let result = state([StubPackage(name: "wget"), StubPackage(name: "git")], checked: when)
        XCTAssertEqual(result.updatesTitle, "Updates (2)")
        XCTAssertEqual(result.badgeTitle, " 2")
        XCTAssertTrue(result.showsPackageList)
    }

    func testListWinsOverErrorWhenResultsKnown() {
        let result = state([StubPackage(name: "wget")], checked: when, error: "later failure")
        XCTAssertEqual(result.updatesTitle, "Updates (1)")
        XCTAssertEqual(result.badgeTitle, " 1")
    }

    func testSearchTitleCountsMatches() {
        let result = state([StubPackage(name: "wget"), StubPackage(name: "git")], query: "GE", checked: when)
        XCTAssertEqual(result.updatesTitle, "Results (1 of 2)")
        XCTAssertEqual(result.updateAllCount, 2)
    }

    func testPinnedExcludedFromBadgeAndUpdateAll() {
        let pkgs = [StubPackage(name: "wget"), StubPackage(name: "node", isPinned: true)]
        let result = state(pkgs, checked: when)
        XCTAssertEqual(result.badgeTitle, " 1")
        XCTAssertEqual(result.updateAllCount, 1)
        XCTAssertEqual(result.updatesTitle, "Updates (2)")
    }

    func testOnlyPinnedMeansNoBadgeAndNoUpdateAll() {
        let result = state([StubPackage(name: "node", isPinned: true)], checked: when)
        XCTAssertEqual(result.badgeTitle, "")
        XCTAssertEqual(result.updateAllCount, 0)
    }

    func testUpdateAllPlanSkipsPinnedAndKeepsKinds() {
        let pkgs = [
            StubPackage(name: "wget"),
            StubPackage(name: "node", isPinned: true),
            StubPackage(name: "firefox", kind: .cask)
        ]
        let plan = UpdateAllPlan(packages: pkgs)
        XCTAssertEqual(plan.formulae, ["wget"])
        XCTAssertEqual(plan.casks, ["firefox"])
        XCTAssertEqual(plan.count, 2)
    }

    func testSameNamedFormulaAndCaskKeepTheirKinds() {
        let pkgs = [StubPackage(name: "docker"), StubPackage(name: "docker", kind: .cask)]
        let plan = UpdateAllPlan(packages: pkgs)
        XCTAssertEqual(plan.formulae, ["docker"])
        XCTAssertEqual(plan.casks, ["docker"])
    }

    @MainActor
    func testIgnoredPackagesNeverReachUpdateAllPlan() throws {
        let defaults = UserDefaults(suiteName: "MenuStateTests-\(UUID().uuidString)")!
        let settings = AppSettings(defaults: defaults)
        settings.ignoredPackages = ["git"]
        let checker = UpdateChecker(settings: settings)
        let json = """
        [{"name":"git","installed_versions":["1"],"current_version":"2"},
         {"name":"wget","installed_versions":["1"],"current_version":"2"}]
        """
        let formulae = try JSONDecoder().decode([BrewPackage].self, from: Data(json.utf8))
        checker.updateResults(formulae: formulae, casks: [])
        let plan = UpdateAllPlan(packages: checker.outdatedFormulae)
        XCTAssertEqual(plan.formulae, ["wget"])
    }

    func testSingleConfirmationText() {
        let text = UpgradeConfirmation.single(name: "wget", installed: "1.21.3", current: "1.21.4")
        XCTAssertEqual(text.message, "Upgrade wget?")
        XCTAssertEqual(text.detail, "1.21.3 → 1.21.4")
    }

    func testAllConfirmationListsUpToTenNames() {
        let names = (1...12).map { "pkg\($0)" }
        let text = UpgradeConfirmation.all(names: names)
        XCTAssertEqual(text.message, "Upgrade 12 packages?")
        XCTAssertTrue(text.detail.contains("pkg10"))
        XCTAssertFalse(text.detail.contains("pkg11"))
        XCTAssertTrue(text.detail.contains("and 2 more"))
    }

    func testAllConfirmationSingularAndNoOverflow() {
        let text = UpgradeConfirmation.all(names: ["a1"])
        XCTAssertEqual(text.message, "Upgrade 1 package?")
        XCTAssertEqual(text.detail, "a1")
    }
}
