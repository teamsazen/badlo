import Foundation

enum Provider: String, CaseIterable, Identifiable {
    case claude, openAI

    var id: Self { self }
    var name: String { self == .claude ? "Claude" : "OpenAI" }
    var keyPage: String { self == .claude ? "platform.claude.com" : "platform.openai.com" }
    var keyHint: String { self == .claude ? "sk-ant-…" : "sk-…" }
    var models: [AIModel] { AIModel.allCases.filter { $0.provider == self } }
    var usualModel: AIModel { self == .claude ? .sonnet : .sol }

    /// Stops a key from being sent to the wrong company.
    func accepts(_ key: String) -> Bool { key.hasPrefix("sk-") && key.hasPrefix("sk-ant-") == (self == .claude) }
}

/// The models to choose from. The raw value is the name the API uses.
enum AIModel: String, CaseIterable, Identifiable {
    case opus = "claude-opus-5-6"
    case sonnet = "claude-sonnet-5-6"
    case haiku = "claude-haiku-5-5"
    case astra = "gpt-6.3-astra"
    case sol = "gpt-6.2-sol"
    case terra = "gpt-6.1-terra"
    case luna = "gpt-6-luna"

    var id: Self { self }

    var provider: Provider {
        switch self {
        case .opus, .sonnet, .haiku: .claude
        case .astra, .sol, .terra, .luna: .openAI
        }
    }

    var name: String {
        switch self {
        case .opus: "Opus 5.6"
        case .sonnet: "Sonnet 5.6"
        case .haiku: "Haiku 5.5"
        case .astra: "GPT-6.3 Astra"
        case .sol: "GPT-6.2 Sol"
        case .terra: "GPT-6.1 Terra"
        case .luna: "GPT-6 Luna"
        }
    }

    var note: String {
        switch self {
        case .opus, .astra: String(localized: "Most capable, costs the most")
        case .sonnet, .sol: String(localized: "Good for everyday messages")
        case .terra: String(localized: "Costs less")
        case .haiku, .luna: String(localized: "Costs the least")
        }
    }

    /// Shared with the keyboard.
    static var chosen: AIModel {
        get { AppGroup.defaults?.string(forKey: storageKey).flatMap(AIModel.init) ?? .sonnet }
        set { AppGroup.defaults?.set(newValue.rawValue, forKey: storageKey) }
    }

    private static var storageKey: String {
        #if DEBUG
        if AppGroup.isDemo { return "demoModel" }
        #endif
        return "model"
    }
}
