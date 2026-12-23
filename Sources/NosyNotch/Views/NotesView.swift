import AppKit
import SwiftUI

// MARK: - The latest one, in the hover view

/// The newest note as one quiet line; a click opens all of them.
struct LatestNoteRow: View {
    let note: Note
    let count: Int
    let onOpen: () -> Void
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "pencil.line")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(NosyPalette.top)
            Text(note.text)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.75))
                .lineLimit(1)
            Spacer(minLength: 6)
            NoteMeta(note: note)
            if count > 1 {
                Text("\(count)")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1.5)
                    .background(Capsule().fill(.white.opacity(0.12)))
            }
        }
        .padding(.horizontal, 10)
        .frame(height: NotchViewModel.noteRowHeight)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.white.opacity(hovering ? 0.08 : 0)))
        .contentShape(Rectangle())
        .onTapGesture(perform: onOpen)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: hovering)
        .help("All notes")
        .padding(.horizontal, 14)
        .id(note.id)
        .transition(.blurFade)
    }
}

private struct NoteMeta: View {
    let note: Note

    var body: some View {
        Text([note.project, note.when()].compactMap { $0 }.joined(separator: " · "))
            .font(.system(size: 10.5, design: .monospaced))
            .foregroundStyle(.white.opacity(0.4))
            .lineLimit(1)
            .fixedSize()
    }
}

// MARK: - All of them

struct NotesView: View {
    @ObservedObject var model: NotchViewModel
    @ObservedObject var notes: NoteStore

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Notes")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                DismissButton { model.closeNotes() }
            }
            .padding(.horizontal, 10)
            .frame(height: NotchViewModel.notesHeaderHeight)

            if notes.notes.isEmpty {
                Text("No notes yet. Just type.")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.5))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 0) {
                        ForEach(notes.notes) { note in
                            NoteRow(note: note) { notes.remove(note.id) }
                        }
                    }
                    .background(GeometryReader { geo in
                        Color.clear.onChange(of: geo.size.height, initial: true) { _, height in model.notesContentHeight = height }
                    })
                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: notes.notes)
                }
                .frame(height: model.notesListHeight)
            }
        }
        .padding(.horizontal, 14)
    }
}

/// One line; a click unfolds a long note. Hover offers to copy or remove it.
private struct NoteRow: View {
    let note: Note
    let onRemove: () -> Void
    @State private var hovering = false
    @State private var unfolded = false
    @State private var copied = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(note.text)
                .font(.system(size: 12.5))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(unfolded ? nil : 1)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            NoteMeta(note: note)
                .opacity(hovering ? 0 : 1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(minHeight: NotchViewModel.noteRowHeight)
        .overlay(alignment: .topTrailing) {
            if hovering {
                HStack(spacing: 2) {
                    NotchIconButton(systemName: copied ? "checkmark" : "doc.on.doc", help: "Copy") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(note.text, forType: .string)
                        copied = true
                    }
                    NotchIconButton(systemName: "xmark", help: "Remove", action: onRemove)
                }
                .padding(.top, 5)
                .padding(.trailing, 6)
                .transition(.opacity)
            }
        }
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.white.opacity(hovering ? 0.08 : 0)))
        .contentShape(Rectangle())
        .onTapGesture { unfolded.toggle() }
        .onHover { hovering = $0; copied = false }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }
}

// MARK: - Writing

/// The line an idea is typed into. It is there, unseen and focused, the whole time the notch is open – so the very
/// first key (dead keys and input methods included) already lands in it and brings it up.
struct WritingLine: View {
    @ObservedObject var model: NotchViewModel

    var body: some View {
        HStack(spacing: 10) {
            NoteField(model: model)
            if model.noteProject != nil || !model.noteProjects.isEmpty {
                Text(model.noteProject ?? "no project")
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.4))
                    .lineLimit(1)
                    .fixedSize()
                    .id(model.noteProject)
                    .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 5)),
                                            removal: .opacity.combined(with: .offset(y: -5))))
                    .onTapGesture { model.nextNoteProject() }
                    .help("Tab changes the project")
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.noteProject)
        .opacity(model.isWriting ? 1 : 0)
        .blur(radius: model.isWriting ? 0 : 8)
        .animation(model.isWriting ? .easeOut(duration: 0.24) : nil, value: model.isWriting)
        .allowsHitTesting(model.isWriting)
        .accessibilityHidden(!model.isWriting)
    }
}

/// A kept note shrinks up into the camera – the whole confirmation.
struct Swallowed: View {
    let text: String
    @State private var gone = false

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(.white)
            .lineLimit(1)
            .scaleEffect(gone ? 0.25 : 1)
            .blur(radius: gone ? 5 : 0)
            .opacity(gone ? 0 : 1)
            .frame(maxWidth: .infinity, alignment: gone ? .center : .leading)
            .offset(y: gone ? -34 : 0)
            .onAppear { withAnimation(.timingCurve(0.5, 0, 0.3, 1, duration: 0.46)) { gone = true } }
            .allowsHitTesting(false)
    }
}

struct NoteField: NSViewRepresentable {
    @ObservedObject var model: NotchViewModel

    func makeCoordinator() -> Coordinator { Coordinator(model) }

    func makeNSView(context: Context) -> Field {
        let field = Field()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 13, weight: .medium)
        field.textColor = .white
        field.cell?.isScrollable = true
        field.cell?.wraps = false
        field.setAccessibilityLabel("Note")
        field.delegate = context.coordinator
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }

    func updateNSView(_ field: Field, context: Context) {
        let composing = (field.currentEditor() as? NSTextView)?.hasMarkedText() ?? false
        guard field.stringValue != model.draft, !composing else { return }
        field.stringValue = model.draft
        field.currentEditor()?.selectedRange = NSRange(location: (model.draft as NSString).length, length: 0)
    }

    final class Field: NSTextField {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            focus()
        }

        /// Take the keys, with the caret behind what is already there.
        func focus() {
            guard let window, window.makeFirstResponder(self), let editor = currentEditor() as? NSTextView else { return }
            editor.insertionPointColor = NSColor(NosyPalette.top)
            editor.selectedRange = NSRange(location: (stringValue as NSString).length, length: 0)
        }
    }

    @MainActor
    final class Coordinator: NSObject, NSTextFieldDelegate {
        let model: NotchViewModel
        init(_ model: NotchViewModel) { self.model = model }

        func controlTextDidChange(_ note: Notification) {
            guard let field = note.object as? NSTextField else { return }
            model.draft = field.stringValue
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy command: Selector) -> Bool {
            switch command {
            case #selector(NSResponder.insertNewline(_:)): model.keepNote()
            case #selector(NSResponder.cancelOperation(_:)): model.escape()
            case #selector(NSResponder.insertTab(_:)): if model.isWriting { model.nextNoteProject() }
            case #selector(NSResponder.insertBacktab(_:)): break
            default: return false
            }
            return true
        }
    }
}
