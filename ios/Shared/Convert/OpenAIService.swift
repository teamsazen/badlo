import Foundation

/// The OpenAI Responses API. `store: false` asks OpenAI not to keep the conversation for later requests.
struct OpenAIService: AIService {
    func request(for message: String, model: AIModel, key: String) throws -> URLRequest {
        try post(
            Body(model: model.rawValue, instructions: ConversionPrompt.system, input: message,
                 max_output_tokens: 8000, reasoning: .init(effort: "low"), store: false),
            to: "https://api.openai.com/v1/responses",
            headers: ["Authorization": "Bearer \(key)"])
    }

    func parse(_ data: Data, status: Int) throws -> String {
        guard status == 200 else {
            let error = (try? JSONDecoder().decode(Failure.self, from: data))?.error
            let code = error?.code ?? ""
            switch status {
            case 401: throw ConversionError.keyRejected
            case 429 where error?.type == "insufficient_quota" || code == "credit_balance_exhausted"
                || code.hasSuffix("spend_limit_exceeded") || code.hasSuffix("usage_limit_exceeded"):
                throw ConversionError.noCredits
            case 429, 500...599: throw ConversionError.busy
            default: throw ConversionError.service(error?.message ?? "OpenAI error \(status)")
            }
        }
        let reply = try JSONDecoder().decode(Reply.self, from: data)
        let parts = reply.output.filter { $0.type == "message" }.flatMap { $0.content ?? [] }
        if parts.contains(where: { $0.type == "refusal" }) || reply.incomplete_details?.reason == "content_filter" {
            throw ConversionError.declined
        }
        guard reply.status == "completed" else { throw ConversionError.incomplete }
        return parts.filter { $0.type == "output_text" }.compactMap(\.text).joined()
    }

    private struct Body: Encodable {
        struct Reasoning: Encodable { var effort: String }
        var model, instructions, input: String
        var max_output_tokens: Int
        var reasoning: Reasoning
        var store: Bool
    }
    private struct Reply: Decodable {
        struct Item: Decodable { var type: String; var content: [Part]? }
        struct Part: Decodable { var type: String; var text: String? }
        struct Incomplete: Decodable { var reason: String? }
        var status: String?
        var output: [Item]
        var incomplete_details: Incomplete?
    }
    private struct Failure: Decodable {
        struct Detail: Decodable { var message: String; var type, code: String? }
        var error: Detail
    }
}
