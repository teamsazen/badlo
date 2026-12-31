import SwiftUI

/// The logo: two arrows passing each other. From `phase` 0 to 1 each arrow leaves on its side and comes back on the other.
struct SwapMark: View, Animatable {
    var phase: Double = 0
    var animatableData: Double {
        get { phase }
        set { phase = newValue }
    }

    var body: some View {
        Arrows(phase: phase)
            .aspectRatio(1, contentMode: .fit)
            .mask {
                LinearGradient(stops: [
                    .init(color: .clear, location: 0), .init(color: .black, location: 0.03),
                    .init(color: .black, location: 0.97), .init(color: .clear, location: 1),
                ], startPoint: .leading, endPoint: .trailing)
            }
            .accessibilityHidden(true)
    }

    private struct Arrows: Shape {
        var phase: Double

        func path(in rect: CGRect) -> Path {
            var top = Path() // on a 640 grid
            top.move(to: CGPoint(x: 60, y: 208))
            top.addLine(to: CGPoint(x: 580, y: 208))
            top.addLine(to: CGPoint(x: 460, y: 88))
            let half = top.strokedPath(StrokeStyle(lineWidth: 80, lineCap: .round, lineJoin: .round))
            let turned = half.applying(CGAffineTransform(translationX: 640, y: 640).rotated(by: .pi))

            let step = (phase - phase.rounded(.down)) * 680
            var all = Path()
            for start in step == 0 ? [0] : [step, step - 680] {
                all.addPath(half, transform: .init(translationX: start, y: 0))
                all.addPath(turned, transform: .init(translationX: -start, y: 0))
            }
            let scale = min(rect.width, rect.height) / 640
            return all.applying(CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: scale, y: scale))
        }
    }
}

/// The logo while Claude is writing: swap, rest, swap.
struct WorkingMark: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            SwapMark().opacity(0.6)
        } else {
            TimelineView(.animation) { time in
                let part = time.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.1) / 1.1
                SwapMark(phase: UnitCurve.easeInOut.value(at: min(1, part / 0.8)))
            }
        }
    }
}
