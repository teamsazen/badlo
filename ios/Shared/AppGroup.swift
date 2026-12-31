import Foundation

/// What the app and the keyboard share. Messages are never stored here.
enum AppGroup {
    static let id = "group.com.sazen.bolkar"
    static var defaults: UserDefaults? { UserDefaults(suiteName: id) }

    /// Set once the keyboard has opened with Full Access, so the app knows the setup worked.
    static var keyboardWorks: Bool {
        get { defaults?.bool(forKey: "keyboardWorks") ?? false }
        set { if newValue != keyboardWorks { defaults?.set(newValue, forKey: "keyboardWorks") } }
    }

    #if DEBUG
    /// UI tests: a stand-in for the AI, so tests cost nothing and never touch the real keys.
    static var isDemo: Bool {
        get { defaults?.bool(forKey: "demo") ?? false }
        set { defaults?.set(newValue, forKey: "demo") }
    }
    static func trace(_ event: String) {
        guard isDemo, let defaults else { return }
        let time = Date.now.formatted(.dateTime.minute().second().secondFraction(.fractional(3)))
        defaults.set((defaults.stringArray(forKey: "trace") ?? []) + ["\(time) \(event)"], forKey: "trace")
    }
    #endif
}
