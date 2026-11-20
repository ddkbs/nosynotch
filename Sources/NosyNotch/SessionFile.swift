import Foundation

/// Reading agent transcripts that may be zstd-compressed: newer Codex versions store sessions as
/// `rollout-….jsonl.zst` (also after the hook already reported the plain `.jsonl` path).
enum SessionFile {
    /// `path`, or `path.zst` when only the compressed file exists.
    static func resolve(_ path: String) -> URL? {
        let expanded = (path as NSString).expandingTildeInPath
        let fm = FileManager.default
        if fm.fileExists(atPath: expanded) { return URL(fileURLWithPath: expanded) }
        if fm.fileExists(atPath: expanded + ".zst") { return URL(fileURLWithPath: expanded + ".zst") }
        return nil
    }

    static func isCompressed(_ url: URL) -> Bool { url.pathExtension == "zst" }

    /// A `.jsonl` or `.jsonl.zst` session file.
    static func isSession(_ url: URL) -> Bool {
        url.pathExtension == "jsonl" || url.lastPathComponent.hasSuffix(".jsonl.zst")
    }

    /// The last `bytes` of the file as text, starting at a full line.
    static func tail(of url: URL, bytes: UInt64) -> String? {
        let data: Data
        let cut: Bool
        if isCompressed(url) {
            guard let whole = decompress(url) else { return nil }
            cut = whole.count > Int(bytes)
            data = cut ? whole.suffix(Int(bytes)) : whole
        } else {
            guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
            defer { try? handle.close() }
            let size = (try? handle.seekToEnd()) ?? 0
            cut = size > bytes
            try? handle.seek(toOffset: cut ? size - bytes : 0)
            guard let read = try? handle.readToEnd() else { return nil }
            data = read
        }
        var text = String(decoding: data, as: UTF8.self)
        // Drop the (probably cut) first line when we started in the middle.
        if cut, let newline = text.firstIndex(of: "\n") { text = String(text[text.index(after: newline)...]) }
        return text
    }

    /// Whole file, decompressed. Needs the `zstd` tool (Homebrew); without it compressed files are skipped.
    static func decompress(_ url: URL) -> Data? {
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
        return process.terminationStatus == 0 ? data : nil
    }
}
