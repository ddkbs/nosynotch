import XCTest
@testable import NosyNotch

@MainActor
final class NotesTests: XCTestCase {
    private var folder: URL!
    private var file: URL { folder.appending(path: "NosyNotch/notes.json") }

    override func setUp() async throws {
        folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: folder)
    }

    func testNewestFirstAndSurvivesRestart() {
        let store = NoteStore(file: file)
        store.add("first", project: "acme")
        store.add("  second \n", project: nil)
        XCTAssertEqual(store.notes.map(\.text), ["second", "first"])
        let again = NoteStore(file: file)
        XCTAssertEqual(again.notes, store.notes)
        XCTAssertEqual(again.latest?.text, "second")
    }

    func testBlankIsNotANote() {
        let store = NoteStore(file: nil)
        XCTAssertFalse(store.add("  \n", project: nil))
        XCTAssertTrue(store.notes.isEmpty)
    }

    func testRemoveIsSaved() {
        let store = NoteStore(file: file)
        store.add("keep", project: nil)
        store.add("drop", project: nil)
        store.remove(store.notes[0].id)
        XCTAssertEqual(NoteStore(file: file).notes.map(\.text), ["keep"])
    }

    func testUnreadableFileIsMovedAsideNotOverwritten() throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: file)
        let store = NoteStore(file: file)
        store.add("new", project: nil)
        let names = try FileManager.default.contentsOfDirectory(atPath: file.deletingLastPathComponent().path)
        XCTAssertEqual(names.count, 2)
        XCTAssertTrue(names.contains { $0.contains("unreadable") })
    }

    func testTodayShowsTimeOlderShowsDay() {
        let calendar = Calendar.current
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 18))!
        let today = Note(text: "a", project: nil, date: calendar.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 9, minute: 5))!)
        let older = Note(text: "b", project: nil, date: calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 9))!)
        XCTAssertEqual(today.when(now: now), "09:05")
        XCTAssertEqual(older.when(now: now), "18 Dec")
    }
}
