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

public final class UpgradeService: Sendable {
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

    /// Runs `brew upgrade --formula|--cask <package>`, streaming stdout+stderr to progressHandler.
    /// `logDetail` is the human-readable string shown in the log header (e.g. "argocd 3.3.2 -> 3.3.3").
    /// `onStart` is called once any other `brew` operation has finished and this one begins.
    public func upgradeWithProgress(
        package: String,
        kind: PackageKind,
        logDetail: String? = nil,
        onStart: (@Sendable () -> Void)? = nil,
        progressHandler: @escaping @Sendable (String) -> Void
    ) async throws {
        try await upgrade(.upgrade(logDetail ?? package, kind: kind),
                          steps: [["upgrade", "--\(kind.rawValue)", package]],
                          onStart: onStart, progressHandler: progressHandler)
    }

    /// Runs `brew upgrade --formula <names>` and then `brew upgrade --cask <names>`, skipping an empty list,
    /// as one operation. Never runs brew when both lists are empty. A failed formula step does not stop the
    /// cask step; its error is thrown at the end. Cancellation stops immediately.
    public func upgradeAllWithProgress(
        formulae: [String],
        casks: [String],
        onStart: (@Sendable () -> Void)? = nil,
        progressHandler: @escaping @Sendable (String) -> Void
    ) async throws {
        var steps: [[String]] = []
        if !formulae.isEmpty { steps.append(["upgrade", "--formula"] + formulae) }
        if !casks.isEmpty { steps.append(["upgrade", "--cask"] + casks) }
        guard !steps.isEmpty else { return }
        try await upgrade(.upgradeAll, steps: steps, onStart: onStart, progressHandler: progressHandler)
    }

    private func upgrade(
        _ eventType: EventType,
        steps: [[String]],
        onStart: (@Sendable () -> Void)?,
        progressHandler: @escaping @Sendable (String) -> Void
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
            try await runSteps(steps, brew: brew, handle: handle, progressHandler: progressHandler)
            logger.endEvent(handle, result: .success("SUCCESS"))
        } catch {
            let message = error is CancellationError ? "Cancelled" : error.localizedDescription
            logger.endEvent(handle, result: .failure(eventType, message))
            await BrewLock.shared.release()
            throw error
        }
        await BrewLock.shared.release()
    }

    /// Runs each step in order. Returns normally only if every step succeeded; otherwise throws the first
    /// failure after the remaining steps have run.
    private func runSteps(
        _ steps: [[String]],
        brew: String,
        handle: EventHandle,
        progressHandler: @escaping @Sendable (String) -> Void
    ) async throws {
        var firstFailure: Error?
        for arguments in steps {
            if steps.count > 1 {
                logger.appendLine("Running: brew \(arguments.joined(separator: " "))", to: handle)
            }
            do {
                let result = try await ProcessRunner.run(
                    executable: brew,
                    arguments: arguments,
                    streamStandardOutput: true
                ) { [logger, handle] line in
                    logger.appendLine(line, to: handle)
                    progressHandler(line)
                }
                if result.status != 0 {
                    throw UpgradeServiceError.executionFailed(result.failureSummary)
                }
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                firstFailure = firstFailure ?? error
            }
        }
        if let firstFailure { throw firstFailure }
    }
}
