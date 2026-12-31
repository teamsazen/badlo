import SwiftUI

struct KeyField: View {
    var provider: Provider
    var saved: () -> Void
    @State private var key = ""
    @State private var problem: String?

    var body: some View {
        SecureField(provider.keyHint, text: $key)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .padding(14)
            .background(Tone.raised, in: .rect(cornerRadius: 14))
            .accessibilityLabel("\(provider.name) API key")
        Button("Save Key", action: save).buttonStyle(WideButton()).disabled(trimmed.isEmpty)
        Text(problem ?? String(localized: "Create one at \(provider.keyPage). It stays in this iPhone's Keychain."))
            .font(.footnote)
            .foregroundStyle(problem == nil ? Tone.muted : Tone.sky)
    }

    private var trimmed: String { key.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func save() {
        if !provider.accepts(trimmed) {
            problem = String(localized: "This doesn't look like a key for \(provider.name).")
        } else if APIKey.save(trimmed, for: provider) {
            saved()
        } else {
            problem = String(localized: "The key could not be saved. Try again.")
        }
    }
}
