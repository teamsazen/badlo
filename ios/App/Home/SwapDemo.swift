import SwiftUI

/// Shows what the app does: a Roman message turns into English, again and again.
struct SwapDemo: View {
    var isRunning: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0

    private static let lines = [
        ("yar kal nahi aa sakta, ammi ki tabiyat theek nahi", "Hey, can't make it tomorrow, mom's not feeling well."),
        ("mene code push kr dia he, review kr k bta dena", "I've pushed the code, can you review it and let me know?"),
        ("bhai kahan ho, kitni dair lage gi", "Where are you bro, how long will it take?"),
    ]
    private var isEnglish: Bool { reduceMotion || step % 2 == 1 }

    var body: some View {
        let line = Self.lines[step / 2 % Self.lines.count]
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Text("Roman").foregroundStyle(isEnglish ? Tone.muted : Tone.text)
                SwapMark(phase: Double(step)).frame(width: 24, height: 24).foregroundStyle(Tone.blue)
                Text("English").foregroundStyle(isEnglish ? Tone.text : Tone.muted)
            }
            .font(.subheadline.weight(.medium))
            ZStack(alignment: .topLeading) {
                // Keeps the height steady while the lines change.
                Text(verbatim: "\n\n").hidden()
                Text(isEnglish ? line.1 : line.0)
                    .fontWeight(isEnglish ? .semibold : .light)
                    .id(step)
                    .transition(Swap())
            }
            .font(.largeTitle)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement()
        .accessibilityLabel("Type in Roman Urdu, send in English")
        .task(id: isRunning) {
            guard isRunning, !reduceMotion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(step % 2 == 0 ? 2.2 : 3))
                guard !Task.isCancelled else { return }
                withAnimation(.swap) { step += 1 }
            }
        }
    }
}
