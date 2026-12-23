import Foundation

/// One idea, typed into the open notch.
struct Note: Codable, Identifiable, Equatable {
    var id = UUID()
    let text: String
    /// The project you were in when you had it.
    let project: String?
    let date: Date

    /// "14:05" today, "18 Dec" before that.
    func when(now: Date = Clock.now(), calendar: Calendar = .current) -> String {
        calendar.isDate(date, inSameDayAs: now)
            ? date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(Locale(identifier: "en_GB")))
            : date.formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "en_GB")))
    }
}

/// All notes, newest first, in a small JSON file.
@MainActor
final class NoteStore: ObservableObject {
    @Published private(set) var notes: [Note] = []
    /// Nil keeps everything in memory (previews, tests).
    private let file: URL?

    static var defaultFile: URL {
        URL.applicationSupportDirectory.appending(path: "NosyNotch/notes.json")
    }

    init(file: URL?) {
        self.file = file
        guard let file, let data = try? Data(contentsOf: file) else { return }
        do {
            notes = try JSONDecoder().decode([Note].self, from: data)
        } catch {
            // Never write over ideas we couldn't read.
            let aside = file.deletingPathExtension().appendingPathExtension("unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: file, to: aside)
            NSLog("NosyNotch: notes.json was unreadable, moved to \(aside.lastPathComponent)")
        }
    }

    var latest: Note? { notes.first }

    /// False when there is nothing to keep.
    @discardableResult
    func add(_ text: String, project: String?, at date: Date = Clock.now()) -> Bool {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return false }
        notes.insert(Note(text: text, project: project, date: date), at: 0)
        save()
        return true
    }

    func remove(_ id: Note.ID) {
        notes.removeAll { $0.id == id }
        save()
    }

    private func save() {
        guard let file else { return }
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(notes).write(to: file, options: .atomic)
        } catch {
            NSLog("NosyNotch: couldn't save notes: \(error.localizedDescription)")
        }
    }
}
