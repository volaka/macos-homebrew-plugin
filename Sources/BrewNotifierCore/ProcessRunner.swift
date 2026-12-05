import Foundation

/// Decodes process output as UTF-8, falling back to Latin-1 (which accepts any bytes) for invalid input.
func decodeOutput(_ data: Data) -> String {
    String(bytes: data, encoding: .utf8) ?? String(bytes: data, encoding: .isoLatin1) ?? ""
}

struct ProcessResult {
    let status: Int32
    let standardOutput: Data
    let standardError: Data

    /// The most useful single line explaining a failure.
    var failureSummary: String {
        let lines = decodeOutput(standardError)
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        return lines.first { $0.hasPrefix("Error:") } ?? lines.last ?? "exit status \(status)"
    }
}

/// Runs a subprocess, draining both pipes while it runs so large output cannot block it.
/// Cancelling the calling task interrupts the process and its children.
enum ProcessRunner {
    /// - Parameters:
    ///   - streamStandardOutput: also send stdout lines to `lineHandler`. stderr lines are always sent.
    ///   - lineHandler: called serially, with whole lines; all calls happen before this function returns.
    static func run(
        executable: String,
        arguments: [String],
        streamStandardOutput: Bool,
        lineHandler: ((String) -> Void)?
    ) async throws -> ProcessResult {
        let process = CancellableProcess(executable: executable, arguments: arguments)
        let output = OutputCollector(streamStandardOutput: streamStandardOutput, lineHandler: lineHandler)

        let result: ProcessResult = try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                DispatchQueue.global().async {
                    do {
                        output.attach(to: process.process)
                        try process.start()
                        process.process.waitUntilExit()
                        continuation.resume(returning: output.finish(status: process.process.terminationStatus))
                    } catch {
                        output.detach()
                        continuation.resume(throwing: error)
                    }
                }
            }
        } onCancel: {
            process.cancel()
        }

        if result.status != 0 && process.isCancelled { throw CancellationError() }
        return result
    }
}

private final class CancellableProcess: @unchecked Sendable {
    /// Time allowed after each signal before escalating to the next one.
    private static let gracePeriod: TimeInterval = 5

    let process = Process()
    private let lock = NSLock()
    private var cancelled = false

    var isCancelled: Bool {
        lock.lock()
        defer { lock.unlock() }
        return cancelled
    }

    init(executable: String, arguments: [String]) {
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
    }

    func start() throws {
        lock.lock()
        defer { lock.unlock() }
        if cancelled { throw CancellationError() }
        try process.run()
    }

    func cancel() {
        lock.lock()
        defer { lock.unlock() }
        cancelled = true
        guard process.isRunning else { return }
        let pid = process.processIdentifier
        // Signal the whole group when the child leads one, so its helpers (curl, git…) stop too.
        let target = getpgid(pid) == pid ? -pid : pid
        escalate(target, through: [SIGINT, SIGTERM, SIGKILL])
    }

    private func escalate(_ target: pid_t, through signals: [Int32]) {
        guard let signal = signals.first, kill(target, signal) == 0 else { return }
        DispatchQueue.global().asyncAfter(deadline: .now() + Self.gracePeriod) {
            self.escalate(target, through: Array(signals.dropFirst()))
        }
    }
}

private final class OutputCollector: @unchecked Sendable {
    /// How long to wait for end-of-file after exit, in case a background child still holds a pipe.
    private static let drainTimeout: TimeInterval = 2

    private struct Stream {
        let pipe = Pipe()
        var captured = Data()
        var partialLine = Data()
        var reachedEnd = false
        let isStreamed: Bool
    }

    private let lock = NSLock()
    private let openStreams = DispatchGroup()
    private let lineHandler: ((String) -> Void)?
    private var streams: [Stream]
    private var isFinished = false

    init(streamStandardOutput: Bool, lineHandler: ((String) -> Void)?) {
        self.lineHandler = lineHandler
        streams = [Stream(isStreamed: streamStandardOutput), Stream(isStreamed: true)]
    }

    func attach(to process: Process) {
        process.standardOutput = streams[0].pipe
        process.standardError = streams[1].pipe
        for index in streams.indices {
            openStreams.enter()
            streams[index].pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
                self?.receive(handle.availableData, from: index, handle: handle)
            }
        }
    }

    /// Stops reading when the process never started.
    func detach() {
        for stream in streams {
            stream.pipe.fileHandleForReading.readabilityHandler = nil
        }
    }

    func finish(status: Int32) -> ProcessResult {
        _ = openStreams.wait(timeout: .now() + Self.drainTimeout)
        lock.lock()
        defer { lock.unlock() }
        isFinished = true
        for index in streams.indices {
            streams[index].pipe.fileHandleForReading.readabilityHandler = nil
            emit(streams[index].partialLine, from: index)
            streams[index].partialLine = Data()
        }
        return ProcessResult(status: status,
                             standardOutput: streams[0].captured,
                             standardError: streams[1].captured)
    }

    private func receive(_ data: Data, from index: Int, handle: FileHandle) {
        lock.lock()
        defer { lock.unlock() }
        guard !isFinished, !streams[index].reachedEnd else { return }
        if data.isEmpty {
            streams[index].reachedEnd = true
            handle.readabilityHandler = nil
            openStreams.leave()
            return
        }
        streams[index].captured.append(data)
        // Split on bytes and decode whole lines, so multi-byte characters survive chunk boundaries.
        streams[index].partialLine.append(data)
        while let newline = streams[index].partialLine.firstIndex(of: UInt8(ascii: "\n")) {
            let line = Data(streams[index].partialLine[..<newline])
            streams[index].partialLine = Data(streams[index].partialLine[(newline + 1)...])
            emit(line, from: index)
        }
    }

    private func emit(_ line: Data, from index: Int) {
        guard streams[index].isStreamed, !line.isEmpty else { return }
        lineHandler?(decodeOutput(line))
    }
}
