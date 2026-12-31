import SwiftUI

struct HomeView: View {
    var isShown: Bool
    @Environment(\.scenePhase) private var scenePhase
    @State private var chosen = AIModel.chosen
    @State private var keys = Set(Provider.allCases.filter { APIKey.load($0) != nil })
    @State private var keyboardWorks = AppGroup.keyboardWorks

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header.modifier(Rise(isShown: isShown, order: 0))
                SwapDemo(isRunning: isShown).modifier(Rise(isShown: isShown, order: 1)).padding(.vertical, 20)
                if hasKey {
                    TryCard().modifier(Rise(isShown: isShown, order: 2))
                } else {
                    ModelCard(chosen: $chosen, keys: $keys).modifier(Rise(isShown: isShown, order: 2))
                }
                KeyboardCard(works: keyboardWorks).modifier(Rise(isShown: isShown, order: 3))
                if hasKey {
                    ModelCard(chosen: $chosen, keys: $keys).modifier(Rise(isShown: isShown, order: 4))
                }
                PrivacyCard().modifier(Rise(isShown: isShown, order: 5))
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .animation(.swap, value: hasKey)
        }
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(Tone.text)
        .background(Tone.ink)
        .onChange(of: scenePhase) { keyboardWorks = AppGroup.keyboardWorks }
        .onChange(of: chosen) { AIModel.chosen = chosen }
    }

    private var header: some View {
        HStack(spacing: 10) {
            SwapMark().frame(width: 28, height: 28).foregroundStyle(Tone.blue)
            Text("Badlo").font(.title2.weight(.semibold)).fontWidth(.expanded)
        }
        .padding(.top, 12)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var hasKey: Bool { keys.contains(chosen.provider) }
}

/// Parts of the first screen lift into place one after the other.
private struct Rise: ViewModifier {
    var isShown: Bool
    var order: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(isShown ? 1 : 0)
            .offset(y: isShown || reduceMotion ? 0 : 28)
            .animation(.spring(duration: 0.6, bounce: 0.12).delay(0.3 + Double(order) * 0.07), value: isShown)
    }
}
