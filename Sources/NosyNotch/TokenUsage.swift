import Foundation

/// Tokens of one agent: what went in (fresh, read from cache, written to cache) and what came out.
struct TokenTally: Codable, Equatable {
    var input: Double = 0
    var output: Double = 0
    var cacheRead: Double = 0
    var cacheWrite: Double = 0

    var total: Double { input + output + cacheRead + cacheWrite }
    var isEmpty: Bool { total <= 0 }

    static func + (a: TokenTally, b: TokenTally) -> TokenTally {
        TokenTally(input: a.input + b.input, output: a.output + b.output,
                   cacheRead: a.cacheRead + b.cacheRead, cacheWrite: a.cacheWrite + b.cacheWrite)
    }

    static func - (a: TokenTally, b: TokenTally) -> TokenTally {
        TokenTally(input: max(0, a.input - b.input), output: max(0, a.output - b.output),
                   cacheRead: max(0, a.cacheRead - b.cacheRead), cacheWrite: max(0, a.cacheWrite - b.cacheWrite))
    }

    /// "1.2M", "84k", "512".
    static func short(_ value: Double) -> String {
        switch value {
        case 1e9...: return trimmed(value / 1e9) + "B"
        case 1e6...: return trimmed(value / 1e6) + "M"
        case 1e3...: return "\(Int((value / 1e3).rounded()))k"
        default: return "\(Int(value.rounded()))"
        }
    }

    private static func trimmed(_ v: Double) -> String {
        v >= 100 ? "\(Int(v.rounded()))" : String(format: v >= 10 ? "%.0f" : "%.1f", v)
    }
}

/// Today's token use per agent, read from the agents' own transcripts – no API, no account access.
///
/// Claude Code: every assistant line in `<config>/projects/**/*.jsonl` carries `message.usage`; one reply is
/// often logged once per content block with the same usage, so lines are counted once per message id.
/// Codex: `token_count` events in `sessions/YYYY/MM/DD/*.jsonl(.zst)` carry a running `total_token_usage`;
/// today's share of a file is its last total minus the last total from before midnight.
@MainActor
final class TokenStore: ObservableObject {
    @Published private(set) var today: [Agent: TokenTally] = [:]

    var onChange: (() -> Void)?

    private let reader = DispatchQueue(label: "dev.davidkubus.nosynotch.tokens", qos: .utility)
    private var scanner = TokenScanner()
    private var lastRefresh: Date?
    private var running = false

    /// Agents with tokens today, Claude first.
    var rows: [(agent: Agent, tally: TokenTally)] {
        [Agent.claude, .codex].compactMap { agent in today[agent].flatMap { $0.isEmpty ? nil : (agent, $0) } }
    }

    var total: TokenTally { today.values.reduce(TokenTally(), +) }

    /// Reads what changed since the last call. Cheap to call often: files are read from where it stopped.
    func refresh(minimumInterval: TimeInterval = 20) {
        guard !Clock.isVirtual, !running else { return }
        if let lastRefresh, Date().timeIntervalSince(lastRefresh) < minimumInterval { return }
        running = true
        lastRefresh = Date()
        var scanner = self.scanner
        reader.async { [weak self] in
            let result = scanner.scan(now: Date())
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.scanner = scanner
                self.running = false
                self.set(result)
            }
        }
    }

    /// Also used by the recorder for made-up numbers.
    func set(_ tallies: [Agent: TokenTally]) {
        guard tallies != today else { return }
        today = tallies
        onChange?()
    }
}

/// The file reading behind `TokenStore`, kept free of the main actor so it can run on a background queue.
struct TokenScanner {
    private struct FileState {
        var offset: UInt64 = 0
        var size: UInt64 = 0
        /// Claude: today's sum. Codex: today's share (latest − baseline).
        var tally = TokenTally()
        var codexBaseline: TokenTally?
        var codexLatest: TokenTally?
    }

    private var day: Date?
    private var end = Date.distantFuture
    private var files: [String: FileState] = [:]
    private var seenMessages = Set<String>()

    var claudeRoots: () -> [URL] = { HookInstaller.configDirectories.map { $0.appendingPathComponent("projects", isDirectory: true) } }
    var codexRoot: () -> URL = { HookInstaller.Codex.home.appendingPathComponent("sessions", isDirectory: true) }

    mutating func scan(now: Date) -> [Agent: TokenTally] {
        let start = Calendar.current.startOfDay(for: now)
        end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? now
        if day != start {
            day = start
            files = [:]
            seenMessages = []
        }

        var claude = TokenTally()
        for url in Self.files(under: claudeRoots(), modifiedSince: start, recursive: true)
        where url.pathExtension == "jsonl" {
            claude = claude + readClaude(url, since: start)
        }

        var codex = TokenTally()
        for url in codexFiles(since: start) {
            codex = codex + readCodex(url, since: start)
        }
        return [.claude: claude, .codex: codex]
    }

    // MARK: Claude

    private mutating func readClaude(_ url: URL, since start: Date) -> TokenTally {
        var state = files[url.path] ?? FileState()
        guard let (text, newOffset, size) = Self.readNew(url, from: state.offset, knownSize: state.size) else {
            return state.tally
        }
        for line in text.split(separator: "\n") where line.contains("\"usage\"") && line.contains("\"assistant\"") {
            guard let json = (try? JSONSerialization.jsonObject(with: Data(line.utf8))) as? [String: Any],
                  let stamp = Self.date(json["timestamp"]), stamp >= start, stamp < end,
                  let message = json["message"] as? [String: Any],
                  let usage = message["usage"] as? [String: Any] else { continue }
            let id = (message["id"] as? String).map { $0 + ((json["requestId"] as? String) ?? "") }
            if let id, !seenMessages.insert(id).inserted { continue }
            state.tally = state.tally + TokenTally(input: Self.number(usage["input_tokens"]),
                                                   output: Self.number(usage["output_tokens"]),
                                                   cacheRead: Self.number(usage["cache_read_input_tokens"]),
                                                   cacheWrite: Self.number(usage["cache_creation_input_tokens"]))
        }
        state.offset = newOffset
        state.size = size
        files[url.path] = state
        return state.tally
    }

    // MARK: Codex

    /// Today's folder plus yesterday's (a session started before midnight keeps writing into its old file).
    private func codexFiles(since start: Date) -> [URL] {
        let calendar = Calendar.current
        let days = [start, calendar.date(byAdding: .day, value: -1, to: start) ?? start]
        let folders = days.map { day -> URL in
            let c = calendar.dateComponents([.year, .month, .day], from: day)
            return codexRoot()
                .appendingPathComponent(String(format: "%04d", c.year ?? 0), isDirectory: true)
                .appendingPathComponent(String(format: "%02d", c.month ?? 0), isDirectory: true)
                .appendingPathComponent(String(format: "%02d", c.day ?? 0), isDirectory: true)
        }
        return Self.files(under: folders, modifiedSince: start, recursive: false)
            .filter { $0.pathExtension == "jsonl" || $0.lastPathComponent.hasSuffix(".jsonl.zst") }
    }

    private mutating func readCodex(_ url: URL, since start: Date) -> TokenTally {
        var state = files[url.path] ?? FileState()
        let text: String
        if url.pathExtension == "zst" {
            // Compressed files can't be read from the middle: read them whole when they grew.
            let size = Self.size(of: url)
            guard size != state.size, let whole = Self.decompressZstd(url) else { return state.tally }
            state = FileState(size: size)
            text = whole
        } else {
            guard let (chunk, newOffset, size) = Self.readNew(url, from: state.offset, knownSize: state.size) else {
                return state.tally
            }
            text = chunk
            state.offset = newOffset
            state.size = size
        }
        for line in text.split(separator: "\n") where line.contains("\"total_token_usage\"") {
            guard let json = (try? JSONSerialization.jsonObject(with: Data(line.utf8))) as? [String: Any],
                  let stamp = Self.date(json["timestamp"]),
                  let payload = json["payload"] as? [String: Any],
                  let info = payload["info"] as? [String: Any],
                  let total = info["total_token_usage"] as? [String: Any] else { continue }
            // Codex counts cached input inside input_tokens, and reasoning inside output_tokens.
            let cached = Self.number(total["cached_input_tokens"])
            let tally = TokenTally(input: max(0, Self.number(total["input_tokens"]) - cached),
                                   output: Self.number(total["output_tokens"]),
                                   cacheRead: cached,
                                   cacheWrite: Self.number(total["cache_write_input_tokens"]))
            if stamp < start { state.codexBaseline = tally } else if stamp < end { state.codexLatest = tally }
        }
        if let latest = state.codexLatest { state.tally = latest - (state.codexBaseline ?? TokenTally()) }
        files[url.path] = state
        return state.tally
    }

    // MARK: Files

    private static func files(under roots: [URL], modifiedSince start: Date, recursive: Bool) -> [URL] {
        let fm = FileManager.default
        let keys: [URLResourceKey] = [.contentModificationDateKey, .isRegularFileKey]
        var result: [URL] = []
        for root in roots {
            let urls: [URL]
            if recursive {
                guard let walker = fm.enumerator(at: root, includingPropertiesForKeys: keys,
                                                 options: [.skipsHiddenFiles]) else { continue }
                urls = walker.compactMap { $0 as? URL }
            } else {
                urls = (try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: keys,
                                                    options: [.skipsHiddenFiles])) ?? []
            }
            for url in urls {
                guard let values = try? url.resourceValues(forKeys: Set(keys)), values.isRegularFile == true,
                      let modified = values.contentModificationDate, modified >= start else { continue }
                result.append(url)
            }
        }
        return result
    }

    private static func size(of url: URL) -> UInt64 {
        ((try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? NSNumber)?.uint64Value ?? 0
    }

    /// The complete lines written since `offset`, and where to continue next time. Nil when nothing changed.
    private static func readNew(_ url: URL, from offset: UInt64, knownSize: UInt64) -> (String, UInt64, UInt64)? {
        let size = size(of: url)
        if size == knownSize { return nil }
        // A file that shrank was rewritten: start over (its old lines stay counted via the seen ids).
        let start = size < offset ? 0 : offset
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        try? handle.seek(toOffset: start)
        guard let data = try? handle.readToEnd(), !data.isEmpty else { return nil }
        // Stop at the last newline – the line after it may still be half written.
        guard let end = data.lastIndex(of: UInt8(ascii: "\n")) else { return ("", start, size) }
        let complete = data[data.startIndex...end]
        return (String(decoding: complete, as: UTF8.self), start + UInt64(complete.count), size)
    }

    /// Newer Codex versions compress finished sessions. Uses `zstd` if it's installed (Homebrew), else skips them.
    private static func decompressZstd(_ url: URL) -> String? {
        guard let tool = ["/opt/homebrew/bin/zstd", "/usr/local/bin/zstd", "/usr/bin/zstd"]
            .first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else { return nil }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = ["-dcq", url.path]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return process.terminationStatus == 0 ? String(decoding: data, as: UTF8.self) : nil
    }

    // MARK: Values

    private static func number(_ value: Any?) -> Double {
        if let n = value as? NSNumber { return n.doubleValue }
        if let s = value as? String { return Double(s) ?? 0 }
        return 0
    }

    private static let isoFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    private static let iso = ISO8601DateFormatter()

    private static func date(_ value: Any?) -> Date? {
        guard let s = value as? String else { return nil }
        return isoFractional.date(from: s) ?? iso.date(from: s)
    }
}
