import Foundation
import XCTest
@testable import BrewNotifierCore

/// A throwaway shell script standing in for `brew`, so tests exercise real process handling.
final class FakeBrew {
    let directory: URL
    let path: String

    init(_ body: String) throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("FakeBrew-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("brew")
        let script = "#!/bin/sh\ncd \"$(dirname \"$0\")\"\n\(body)\n"
        try script.write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
        path = url.path
    }

    deinit { try? FileManager.default.removeItem(at: directory) }

    func exists(_ name: String) -> Bool {
        FileManager.default.fileExists(atPath: directory.appendingPathComponent(name).path)
    }

    func contents(_ name: String) -> String {
        (try? String(contentsOf: directory.appendingPathComponent(name), encoding: .utf8)) ?? ""
    }

    var logger: LogService { LogService(logDirectory: directory.appendingPathComponent("logs")) }

    var upgradeService: UpgradeService { UpgradeService(brewPathOverride: path, logger: logger) }

    var brewService: BrewService { BrewService(brewPathOverride: path) }
}

final class LineCollector: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String] = []
    var lines: [String] { lock.lock(); defer { lock.unlock() }; return storage }
    func add(_ line: String) { lock.lock(); storage.append(line); lock.unlock() }
}

extension XCTestCase {
    /// Runs `operation`, failing instead of hanging the suite if it never returns.
    func finishes<T>(
        within seconds: TimeInterval,
        _ operation: @escaping () async throws -> T
    ) -> Result<T, Error>? {
        let done = expectation(description: "operation finished")
        var result: Result<T, Error>?
        Task.detached {
            do { result = .success(try await operation()) } catch { result = .failure(error) }
            done.fulfill()
        }
        return XCTWaiter().wait(for: [done], timeout: seconds) == .completed ? result : nil
    }
}

extension UpgradeService {
    /// Update All for a single formula, for tests that only care about process handling.
    func upgradeEverything(progressHandler: @escaping (String) -> Void) async throws {
        try await upgradeAllWithProgress(formulae: ["x"], casks: [], onStart: nil, progressHandler: progressHandler)
    }
}

let emptyOutdatedJSON = #"{"formulae":[],"casks":[]}"#
