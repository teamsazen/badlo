import SwiftUI

struct KeyCard: View {
    var saved: () -> Void
    @State private var key = ""
    @State private var failed = false

    var body: some View {
        Card(title: "Add your Claude key") {
            SecureField("sk-ant-…", text: $key)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(14)
                .background(Tone.raised, in: .rect(cornerRadius: 14))
            Button("Save Key", action: save).buttonStyle(WideButton()).disabled(trimmed.isEmpty)
            Text(failed ? "The key could not be saved. Try again." : "Create one at platform.claude.com. It stays in this iPhone's Keychain.")
                .font(.footnote)
                .foregroundStyle(Tone.muted)
        }
    }

    private var trimmed: String { key.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func save() {
        failed = !ClaudeKey.save(trimmed)
        if !failed { saved() }
    }
}
