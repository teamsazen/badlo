import SwiftUI

/// The same conversion as in the keyboard, on a field inside the app.
struct TryCard: View {
    @State private var draft = Draft()
    @State private var model = ConversionModel()
    @FocusState private var isTyping: Bool

    var body: some View {
        Card(title: "Try it") {
            TextField("Type in Roman Urdu", text: $draft.text, axis: .vertical)
                .lineLimit(2...6)
                .focused($isTyping)
                .padding(14)
                .background(Tone.raised, in: .rect(cornerRadius: 14))
                .disabled(isBusy)
                .accessibilityIdentifier("try")
            if case .failed(let reason) = model.phase {
                Text(reason).font(.footnote).foregroundStyle(Tone.sky)
            }
            HStack(spacing: 10) {
                Button(action: convert) {
                    HStack(spacing: 10) {
                        Group {
                            if isBusy { WorkingMark() } else { SwapMark() }
                        }
                        .frame(width: 20, height: 20)
                        Text("Badlo")
                    }
                }
                .buttonStyle(WideButton())
                .accessibilityIdentifier("convert")
                .disabled(draft.text.isEmpty || isBusy)
                Button("Undo", systemImage: "arrow.uturn.backward", action: model.undo).disabled(!model.canUndo)
                Button("Redo", systemImage: "arrow.uturn.forward", action: model.redo).disabled(!model.canRedo)
            }
            .labelStyle(.iconOnly)
            .buttonStyle(RoundButton())
        }
        .sensoryFeedback(.success, trigger: model.phase) { _, new in new == .converted }
        .onAppear { model.field = draft }
    }

    private var isBusy: Bool { [.reading, .working].contains(model.phase) }

    private func convert() {
        isTyping = false
        model.convertNow()
    }
}

private struct RoundButton: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(isEnabled ? Tone.text : Tone.muted.opacity(0.5))
            .frame(width: 52, height: 52)
            .background(Tone.raised, in: .rect(cornerRadius: 16))
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

/// Text inside the app, edited the same way the keyboard edits other apps.
@MainActor @Observable
final class Draft: EditableField {
    var text = ""
    var before: String { text }
    var after: String { "" }
    var selection: String { "" }
    func moveCursor(by characters: Int) {}
    func insert(_ new: String) { text += new }
    func deleteBackward() { if !text.isEmpty { text.removeLast() } }
}
