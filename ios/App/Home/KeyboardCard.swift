import SwiftUI

struct KeyboardCard: View {
    var works: Bool
    @Environment(\.openURL) private var openURL

    var body: some View {
        Card(title: works ? "In any app" : "Turn on the keyboard") {
            if works {
                step(1, "Type in Roman on Apple's keyboard")
                step(2, "Hold the globe and choose Badlo")
                step(3, "English replaces it. Open Badlo again to undo")
            } else {
                step(1, "Open Settings, then Keyboards")
                step(2, "Turn on Badlo")
                step(3, "Turn on Allow Full Access, so it can reach the internet")
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(WideButton())
            }
        }
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(number, format: .number).fontWeight(.semibold).foregroundStyle(Tone.sky).monospacedDigit()
            Text(text)
        }
        .accessibilityElement(children: .combine)
    }
}
