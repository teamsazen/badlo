import Foundation

/// One company's API: how to ask, and how to read the answer.
protocol AIService: Sendable {
    func request(for message: String, model: AIModel, key: String) throws -> URLRequest
    func parse(_ data: Data, status: Int) throws -> String
}

extension Provider {
    var service: any AIService { self == .claude ? ClaudeService() : OpenAIService() }
}

/// Sends one message to the chosen model. Plain HTTPS, because neither company has an official Swift SDK.
struct AIClient: Sendable {
    var model: AIModel
    var key: String
    /// Ephemeral: no cache, cookies or anything else on disk.
    var session = URLSession(configuration: .ephemeral)

    @concurrent func english(from message: String) async throws -> String {
        let service = model.provider.service
        let request = try service.request(for: message, model: model, key: key)
        do {
            return try await send(request, to: service)
        } catch ConversionError.busy {
            try await Task.sleep(for: .seconds(1))
            return try await send(request, to: service)
        }
    }

    private func send(_ request: URLRequest, to service: any AIService) async throws -> String {
        let data: Data, response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code != .cancelled {
            throw ConversionError.offline
        }
        let text = try service.parse(data, status: (response as? HTTPURLResponse)?.statusCode ?? 0)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw ConversionError.incomplete }
        return text
    }
}

extension AIService {
    func post(_ body: some Encodable, to address: String, headers: [String: String]) throws -> URLRequest {
        guard let url = URL(string: address) else { throw URLError(.badURL) }
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        for (name, value) in headers { request.setValue(value, forHTTPHeaderField: name) }
        request.httpBody = try JSONEncoder().encode(body)
        return request
    }
}
