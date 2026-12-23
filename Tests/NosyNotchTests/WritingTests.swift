import AppKit
import SwiftUI
import XCTest
@testable import NosyNotch

/// Typing into the open notch, from the first letter to the kept note.
@MainActor
final class WritingTests: XCTestCase {
    private func makeModel() -> NotchViewModel {
        Preferences.register()
        return NotchViewModel(store: SessionStore(), media: NowPlaying(observeSystem: false), notes: NoteStore(file: nil))
    }

    func testFirstLetterOpensTheLineAndReturnKeepsIt() {
        let model = makeModel()
        model.isHovering = true
        XCTAssertEqual(model.presentation, .expanded)
        model.draft = "n"
        XCTAssertEqual(model.presentation, .note)
        model.draft = "nap"
        model.keepNote()
        XCTAssertEqual(model.notes.latest?.text, "nap")
        XCTAssertEqual(model.draft, "")
        XCTAssertEqual(model.presentation, .expanded)
    }

    func testWalkingAwayKeepsTheIdea() {
        let model = makeModel()
        model.isHovering = true
        model.draft = "half an id"
        model.isHovering = false
        XCTAssertEqual(model.notes.latest?.text, "half an id")
        XCTAssertNotEqual(model.presentation, .note)
    }

    func testEscapeDropsTheDraftThenClosesTheList() {
        let model = makeModel()
        model.isHovering = true
        model.openNotes()
        model.draft = "nope"
        model.escape()
        XCTAssertTrue(model.notes.notes.isEmpty)
        XCTAssertEqual(model.presentation, .notes)
        model.escape()
        XCTAssertEqual(model.presentation, .expanded)
    }

    func testTabWalksThroughProjectsAndNone() {
        let model = makeModel()
        model.store.handle(HookEvent(name: "UserPromptSubmit", sessionID: "a", cwd: "/x/acme", prompt: "go"))
        model.isHovering = true
        model.draft = "x"
        XCTAssertEqual(model.noteProject, "acme")
        model.nextNoteProject()
        XCTAssertNil(model.noteProject)
        model.nextNoteProject()
        XCTAssertEqual(model.noteProject, "acme")
    }

    func testNothingPopsUpOverAHalfTypedIdea() {
        let model = makeModel()
        model.store.onTransition = { model.handle($0) }
        model.store.handle(HookEvent(name: "UserPromptSubmit", sessionID: "a", cwd: "/x/acme"))
        model.isHovering = true
        model.draft = "wait"
        model.store.handle(HookEvent(name: "Stop", sessionID: "a", cwd: "/x/acme"))
        XCTAssertEqual(model.presentation, .note)
        model.keepNote()
        XCTAssertEqual(model.presentation, .celebrating)
    }

    /// Real key events through the real view: the unseen field has to catch the very first one.
    func testKeysReachTheUnseenField() {
        _ = NSApplication.shared
        let model = makeModel()
        model.store.handle(HookEvent(name: "UserPromptSubmit", sessionID: "a", cwd: "/x/acme", prompt: "go"))
        let window = NSWindow(contentRect: NSRect(x: -4000, y: -4000, width: 760, height: 500), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: NotchView(model: model, store: model.store, media: model.media))
        window.orderFrontRegardless()
        defer { window.close() }
        func settle(_ seconds: TimeInterval = 0.1) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
        func press(_ characters: String, code: UInt16 = 0) {
            window.sendEvent(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                              windowNumber: window.windowNumber, context: nil, characters: characters,
                                              charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)!)
            settle()
        }
        model.isHovering = true
        settle(0.6)
        for letter in ["n", "a", "p"] { press(letter) }
        XCTAssertEqual(model.draft, "nap")
        XCTAssertEqual(model.presentation, .note)
        press("\t", code: 48)
        XCTAssertNil(model.noteProject)
        press("\r", code: 36)
        XCTAssertEqual(model.notes.notes.map(\.text), ["nap"])
        // The line is gone, but the next idea lands just the same – and Esc drops it.
        for letter in ["o", "k"] { press(letter) }
        XCTAssertEqual(model.draft, "ok")
        press("\u{1b}", code: 53)
        XCTAssertEqual(model.draft, "")
        XCTAssertEqual(model.notes.notes.count, 1)
        XCTAssertEqual(model.presentation, .expanded)
    }
}
