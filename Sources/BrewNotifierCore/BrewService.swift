import Foundation

public enum BrewServiceError: Error, LocalizedError {
    case brewNotFound
    case executionFailed(String)
    case parseError(Error)

    public var errorDescription: String? {
        switch self {
        case .brewNotFound:
            return "Homebrew not found. Please install it at https://brew.sh"
        case .executionFailed(let msg):
            return "brew failed: \(msg)"
        case .parseError(let err):
            return "Failed to parse brew output: \(err.localizedDescription)"
        }
    }
}

public final class BrewService: Sendable {
    private static let brewPaths = [
        "/opt/homebrew/bin/brew",  // Apple Silicon
        "/usr/local/bin/brew"     // Intel
    ]

    // Overrides for testing
    private let brewPathOverride: String?
    private let stubbedOutput: Data?

    public init(brewPathOverride: String? = nil, stubbedOutput: Data? = nil) {
        self.brewPathOverride = brewPathOverride
        self.stubbedOutput = stubbedOutput
    }

    public static func brewPath() -> String? {
        brewPaths.first { FileManager.default.fileExists(atPath: $0) }
    }

    private func resolvedBrewPath() -> String? {
        if let override = brewPathOverride {
            return FileManager.default.fileExists(atPath: override) ? override : nil
        }
        return BrewService.brewPath()
    }

    /// Runs `brew outdated --json=v2` and returns parsed results.
    public func fetchOutdated() async throws -> (formulae: [BrewPackage], casks: [BrewCask]) {
        try await fetchOutdatedWithProgress(progressHandler: nil)
    }

    /// Same as fetchOutdated but streams stderr lines to progressHandler as they arrive.
    /// `onStart` is called once any other `brew` operation has finished and this one begins.
    public func fetchOutdatedWithProgress(
        onStart: (@Sendable () -> Void)? = nil,
        progressHandler: (@Sendable (String) -> Void)?
    ) async throws -> (formulae: [BrewPackage], casks: [BrewCask]) {
        if let stubbed = stubbedOutput {
            return try parse(stubbed)
        }

        guard let brew = resolvedBrewPath() else {
            throw BrewServiceError.brewNotFound
        }

        try await BrewLock.shared.acquire()
        let result: ProcessResult
        do {
            onStart?()
            result = try await ProcessRunner.run(
                executable: brew,
                arguments: ["outdated", "--json=v2"],
                streamStandardOutput: false,
                lineHandler: progressHandler
            )
        } catch {
            await BrewLock.shared.release()
            throw error
        }
        await BrewLock.shared.release()

        guard result.status == 0 else {
            throw BrewServiceError.executionFailed(result.failureSummary)
        }
        return try parse(result.standardOutput)
    }

    private func parse(_ data: Data) throws -> (formulae: [BrewPackage], casks: [BrewCask]) {
        do {
            let response = try JSONDecoder().decode(BrewOutdatedResponse.self, from: data)
            return (response.formulae, response.casks)
        } catch {
            throw BrewServiceError.parseError(error)
        }
    }
}
