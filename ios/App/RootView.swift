import SwiftUI

/// The splash continues from the launch screen: the arrows swap once, then the cover parts the way they point.
struct RootView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turn = 0.0
    @State private var parted = false
    @State private var isCovered = true

    var body: some View {
        ZStack {
            HomeView(isShown: parted)
            if isCovered {
                GeometryReader { screen in
                    ZStack {
                        cover(.top, in: screen.size)
                        cover(.bottom, in: screen.size)
                    }
                }
                .ignoresSafeArea()
                .accessibilityHidden(true)
            }
        }
        .background(Tone.ink)
        .task {
            if reduceMotion {
                withAnimation(.easeOut(duration: 0.3)) { parted = true } completion: { isCovered = false }
                return
            }
            withAnimation(.easeInOut(duration: 0.7)) { turn = 1 }
            try? await Task.sleep(for: .milliseconds(620))
            withAnimation(.timingCurve(0.75, 0, 0.2, 1, duration: 0.8)) { parted = true } completion: { isCovered = false }
        }
    }

    private func cover(_ half: VerticalAlignment, in size: CGSize) -> some View {
        let away = half == .top ? size.width : -size.width
        return Tone.blue
            .overlay { SwapMark(phase: turn).frame(width: 96, height: 96).foregroundStyle(.white) }
            .mask(alignment: half == .top ? .top : .bottom) {
                Rectangle().frame(height: size.height / 2 + (half == .top ? 0.5 : 0))
            }
            .offset(x: parted && !reduceMotion ? away : 0)
            .opacity(parted && reduceMotion ? 0 : 1)
    }
}
