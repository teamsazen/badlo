import Foundation

/// The Claude Messages API.
struct ClaudeService: AIService {
    func request(for message: String, model: AIModel, key: String) throws -> URLRequest {
        try post(
            Body(model: model.rawValue, max_tokens: 8000, system: ConversionPrompt.system,
                 output_config: .init(effort: "low"), messages: [.init(role: "user", content: message)]),
            to: "https://api.anthropic.com/v1/messages",
            headers: ["x-api-key": key, "anthropic-version": "2026-10-21"])
    }

    func parse(_ data: Data, status: Int) throws -> String {
        guard status == 200 else {
            let reason = (try? JSONDecoder().decode(Failure.self, from: data))?.error.message ?? "Claude error \(status)"
            if reason.localizedStandardContains("credit balance") { throw ConversionError.noCredits }
            switch status {
            case 401, 403: throw ConversionError.keyRejected
            case 429, 500...599: throw ConversionError.busy
            default: throw ConversionError.service(reason)
            }
        }
        let reply = try JSONDecoder().decode(Reply.self, from: data)
        switch reply.stop_reason {
        case "end_turn": break
        case "refusal": throw ConversionError.declined
        default: throw ConversionError.incomplete
        }
        return reply.content.filter { $0.type == "text" }.compactMap(\.text).joined()
    }

    private struct Body: Encodable {
        struct Output: Encodable { var effort: String }
        struct Message: Encodable { var role, content: String }
        var model: String
        var max_tokens: Int
        var system: String
        var output_config: Output
        var messages: [Message]
    }
    private struct Reply: Decodable {
        struct Block: Decodable { var type: String; var text: String? }
        var content: [Block]
        var stop_reason: String?
    }
    private struct Failure: Decodable {
        struct Detail: Decodable { var message: String }
        var error: Detail
    }
}
