import XCTest
@testable import BrewNotifierCore

@MainActor
final class AppSettingsTests: XCTestCase {

    var defaults: UserDefaults!
    var settings: AppSettings!

    override func setUp() async throws {
        try await super.setUp()
        // Use an isolated suite so tests don't pollute real UserDefaults
        defaults = UserDefaults(suiteName: "BrewNotifierTests-\(UUID().uuidString)")!
        settings = AppSettings(defaults: defaults)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: defaults.description)
        try await super.tearDown()
    }

    // MARK: - Defaults

    func testDefaultCheckIntervalIsOneHour() {
        XCTAssertEqual(settings.checkIntervalMinutes, 60)
    }

    func testDefaultScheduleModeIsInterval() {
        XCTAssertEqual(settings.scheduleMode, .interval)
    }

    func testDefaultStartHourIsNine() {
        XCTAssertEqual(settings.dailyStartHour, 9)
    }

    func testDefaultIgnoredPackagesIsEmpty() {
        XCTAssertTrue(settings.ignoredPackages.isEmpty)
    }

    // MARK: - Persistence

    func testCheckIntervalPersists() {
        settings.checkIntervalMinutes = 30
        let settings2 = AppSettings(defaults: defaults)
        XCTAssertEqual(settings2.checkIntervalMinutes, 30)
    }

    func testScheduleModePersists() {
        settings.scheduleMode = .daily
        let settings2 = AppSettings(defaults: defaults)
        XCTAssertEqual(settings2.scheduleMode, .daily)
    }

    func testDailyStartHourPersists() {
        settings.dailyStartHour = 14
        let settings2 = AppSettings(defaults: defaults)
        XCTAssertEqual(settings2.dailyStartHour, 14)
    }

    func testIgnoredPackagesPersist() {
        settings.ignoredPackages = ["git", "curl"]
        let settings2 = AppSettings(defaults: defaults)
        XCTAssertEqual(settings2.ignoredPackages, ["git", "curl"])
    }

    func testDefaultLogRetentionDaysIsThirty() {
        XCTAssertEqual(settings.logRetentionDays, 30)
    }

    func testLogRetentionDaysPersists() {
        settings.logRetentionDays = 7
        let settings2 = AppSettings(defaults: defaults)
        XCTAssertEqual(settings2.logRetentionDays, 7)
    }

    func testDefaultLogDirectoryPathIsNil() {
        XCTAssertNil(settings.logDirectoryPath)
    }

    func testLogDirectoryPathPersists() {
        settings.logDirectoryPath = "/tmp/logs"
        let settings2 = AppSettings(defaults: defaults)
        XCTAssertEqual(settings2.logDirectoryPath, "/tmp/logs")
    }

    func testDefaultConfirmBeforeUpgradingIsTrue() {
        XCTAssertTrue(settings.confirmBeforeUpgrading)
    }

    func testConfirmBeforeUpgradingPersists() {
        settings.confirmBeforeUpgrading = false
        XCTAssertEqual(defaults.object(forKey: "confirmBeforeUpgrading") as? Bool, false)
        let settings2 = AppSettings(defaults: defaults)
        XCTAssertFalse(settings2.confirmBeforeUpgrading)
    }
}
