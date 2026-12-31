import SwiftUI

struct KeyStyle: ButtonStyle {
    var isWide = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .frame(maxWidth: isWide ? .infinity : 64, minHeight: 48)
            .background(configuration.isPressed ? AnyShapeStyle(.fill) : AnyShapeStyle(.fill.secondary), in: .rect(cornerRadius: 12))
            .foregroundStyle(isEnabled ? .primary : .tertiary)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
            .contentShape(.rect)
    }
}
