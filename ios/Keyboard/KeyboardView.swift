import SwiftUI

struct KeyboardView: View {
    var model: ConversionModel
    var hasFullAccess: Bool
    var back: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                mark.frame(width: 60, height: 60).foregroundStyle(Tone.blue)
                ZStack {
                    Text(message)
                        .font(.title3.weight(.medium))
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.7)
                        .id(message)
                        .transition(Swap())
                }
                if let action { action.buttonStyle(.bordered).buttonBorderShape(.capsule).tint(Tone.blue) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 20)
            keys
        }
        .padding(8)
        .frame(height: 260)
        .animation(.swap, value: model.phase)
        .sensoryFeedback(trigger: model.phase) { _, new in
            switch new {
            case .converted, .original: .success
            case .failed: .error
            default: nil
            }
        }
    }

    @ViewBuilder private var mark: some View {
        if [.reading, .working].contains(model.phase) { WorkingMark() } else { SwapMark() }
    }

    private var message: String {
        guard hasFullAccess else { return String(localized: "Turn on Allow Full Access in Settings, Apps, Badlo, Keyboards.") }
        return switch model.phase {
        case .idle: String(localized: "Type in Roman first, then come back")
        case .reading: String(localized: "Reading your message")
        case .working: String(localized: "Writing in English")
        case .converted: String(localized: "Now in English")
        case .original: String(localized: "Your own words are back")
        case .failed(let reason): reason
        }
    }

    private var action: Button<Text>? {
        guard hasFullAccess else { return nil }
        return switch model.phase {
        case .idle, .reading, .converted: nil
        case .working: Button("Cancel", action: model.cancel)
        case .original: Button("Write It Again", action: model.convertNow)
        case .failed: Button("Try Again", action: model.convertNow)
        }
    }

    private var keys: some View {
        HStack(spacing: 6) {
            Button("Undo", systemImage: "arrow.uturn.backward", action: model.undo).disabled(!model.canUndo)
            Button("Redo", systemImage: "arrow.uturn.forward", action: model.redo).disabled(!model.canRedo)
            Button("Back to Typing", systemImage: "keyboard", action: back)
                .buttonStyle(KeyStyle(isWide: true))
                .labelStyle(.titleAndIcon)
        }
        .buttonStyle(KeyStyle())
        .labelStyle(.iconOnly)
    }
}
