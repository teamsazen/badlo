import SwiftUI

struct PrivacyCard: View {
    var body: some View {
        Card(title: "Nothing is saved") {
            Text("Badlo keeps no messages. When you open it on a field with text, that text goes to the AI you chose, so don't open it on passwords or bank details.")
                .foregroundStyle(Tone.muted)
        }
    }
}
