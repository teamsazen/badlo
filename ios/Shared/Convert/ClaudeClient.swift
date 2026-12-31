import Foundation

/// One request to the Claude Messages API. There is no official Swift SDK, so this is plain HTTPS.
struct ClaudeClient: Sendable {
    var key: String
    /// Ephemeral: no cache, cookies or anything else on disk.
    var session = URLSession(configuration: .ephemeral)
    static let model = "claude-sonnet-5-6"

    @concurrent func english(from message: String) async throws -> String {
        let request = try makeRequest(for: message)
        do {
            return try await send(request)
        } catch ConversionError.busy {
            try await Task.sleep(for: .seconds(1))
            return try await send(request)
        }
    }

    func makeRequest(for message: String) throws -> URLRequest {
        guard let url = URL(string: "https://api.anthropic.com/v1/messages") else { throw URLError(.badURL) }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
        request.httpBody = try JSONEncoder().encode(Body(
            model: Self.model, max_tokens: 8000, system: ConversionPrompt.system,
            output_config: .init(effort: "low"), messages: [.init(role: "user", content: message)]))
        return request
    }

    private func send(_ request: URLRequest) async throws -> String {
        let data: Data, response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code != .cancelled {
            throw ConversionError.offline
        }
        return try Self.parse(data, status: (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    static func parse(_ data: Data, status: Int) throws -> String {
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
        let text = reply.content.filter { $0.type == "text" }.compactMap(\.text).joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw ConversionError.incomplete }
        return text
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
