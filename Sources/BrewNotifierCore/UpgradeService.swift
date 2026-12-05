import Foundation

public enum UpgradeServiceError: Error, LocalizedError {
    case brewNotFound
    case executionFailed(String)

    public var errorDescription: String? {
        switch self {
        case .brewNotFound:
            return "Homebrew not found. Please install it at https://brew.sh"
        case .executionFailed(let msg):
            return "Upgrade failed: \(msg)"
        }
    }
}

public final class UpgradeService {
    private let brewPathOverride: String?
    private let stubbedExitCode: Int32?
    private let stubbedStderr: String?
    private let logger: LogService

    public init(
        brewPathOverride: String? = nil,
        stubbedExitCode: Int32? = nil,
        stubbedStderr: String? = nil,
        logger: LogService = .shared
    ) {
        self.brewPathOverride = brewPathOverride
        self.stubbedExitCode = stubbedExitCode
        self.stubbedStderr = stubbedStderr
        self.logger = logger
    }

    private func resolvedBrewPath() -> String? {
        if let override = brewPathOverride {
            return FileManager.default.fileExists(atPath: override) ? override : nil
        }
        return BrewService.brewPath()
    }

    /// Runs `brew upgrade <package>`, streaming stdout+stderr to progressHandler.
    /// `logDetail` is the human-readable string shown in the log header (e.g. "argocd 3.3.2 -> 3.3.3").
    /// `onStart` is called once any other `brew` operation has finished and this one begins.
    public func upgradeWithProgress(
        package: String,
        logDetail: String? = nil,
        onStart: (@Sendable () -> Void)? = nil,
        progressHandler: @escaping (String) -> Void
    ) async throws {
        try await upgrade(.upgrade(logDetail ?? package), arguments: ["upgrade", package],
                          onStart: onStart, progressHandler: progressHandler)
    }

    /// Runs `brew upgrade` (all packages), streaming stdout+stderr to progressHandler.
    public func upgradeAllWithProgress(
        onStart: (@Sendable () -> Void)? = nil,
        progressHandler: @escaping (String) -> Void
    ) async throws {
        try await upgrade(.upgradeAll, arguments: ["upgrade"],
                          onStart: onStart, progressHandler: progressHandler)
    }

    private func upgrade(
        _ eventType: EventType,
        arguments: [String],
        onStart: (@Sendable () -> Void)?,
        progressHandler: @escaping (String) -> Void
    ) async throws {
        if let exitCode = stubbedExitCode {
            if exitCode != 0 {
                throw UpgradeServiceError.executionFailed(stubbedStderr ?? "unknown")
            }
            return
        }
        guard let brew = resolvedBrewPath() else {
            throw UpgradeServiceError.brewNotFound
        }

        try await BrewLock.shared.acquire()
        onStart?()
        let handle = logger.beginEvent(eventType)
        do {
            let result = try await ProcessRunner.run(
                executable: brew,
                arguments: arguments,
                streamStandardOutput: true
            ) { [logger, handle] line in
                logger.appendLine(line, to: handle)
                progressHandler(line)
            }
            guard result.status == 0 else {
                throw UpgradeServiceError.executionFailed(result.failureSummary)
            }
            logger.endEvent(handle, result: .success("SUCCESS"))
        } catch {
            let message = error is CancellationError ? "Cancelled" : error.localizedDescription
            logger.endEvent(handle, result: .failure(eventType, message))
            await BrewLock.shared.release()
            throw error
        }
        await BrewLock.shared.release()
    }
}
