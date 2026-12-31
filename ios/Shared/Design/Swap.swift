import SwiftUI

/// Old text leaves to the right and new text arrives from the left, like the arrows of the logo.
struct Swap: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .offset(x: phase == .willAppear ? -70 : phase == .didDisappear ? 70 : 0)
            .opacity(phase.isIdentity ? 1 : 0)
            .blur(radius: phase.isIdentity ? 0 : 5)
    }
}

extension Animation {
    static let swap = Animation.timingCurve(0.65, 0, 0.2, 1, duration: 0.6)
}
