import SwiftUI

struct PrivacyCard: View {
    var hasKey: Bool
    var removeKey: () -> Void
    @State private var isAsking = false

    var body: some View {
        Card(title: "Nothing is saved") {
            Text("Badlo keeps no messages. When you open it on a field with text, that text goes to Claude, so don't open it on passwords or bank details.")
                .foregroundStyle(Tone.muted)
            if hasKey {
                Button("Remove Claude Key", role: .destructive) { isAsking = true }
                    .frame(minHeight: 44)
                    .confirmationDialog("Remove the key from this iPhone?", isPresented: $isAsking, titleVisibility: .visible) {
                        Button("Remove Key", role: .destructive, action: removeKey)
                    }
            }
        }
    }
}
