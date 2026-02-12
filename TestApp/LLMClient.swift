import Foundation

public struct LLMMessage: Codable {
    public let role: String
    public let content: String
    public init(role: String, content: String) {
        self.role = role; self.content = content
    }
}

enum LLMClientError: Error {
    case missingAPIKey
    case badHTTPStatus(Int, String)
}

final class LLMClient {
    private let apiKey: String
    private let model: String
    private let endpoint: URL
    private let useAuth: Bool

    init(
        apiKey: String,
        model: String = "gpt-4o-mini",
        endpoint: URL = URL(string: "https://api.openai.com/v1/chat/completions")!,
        useAuth: Bool = true
    ) {
        self.apiKey = apiKey
        self.model = model
        self.endpoint = endpoint
        self.useAuth = useAuth
    }

    /// Streama OpenAI-kompatibelt svar (SSE)
    func streamChat(messages: [LLMMessage]) throws -> AsyncThrowingStream<String, Error> {
        if useAuth && apiKey.isEmpty { throw LLMClientError.missingAPIKey }

        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        if useAuth {
            req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }

        struct Body: Codable { let model: String; let messages: [LLMMessage]; let stream: Bool }
        req.httpBody = try JSONEncoder().encode(Body(model: model, messages: messages, stream: true))

        req.httpBody = try JSONEncoder().encode(Body(model: model, messages: messages, stream: true))

        return AsyncThrowingStream { continuation in
            Task {
                do {
                    let (bytes, response) = try await URLSession.shared.bytes(for: req)
                    if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                        var errData = Data()
                        for try await byte in bytes {
                            errData.append(byte)
                        }
                        let errText = String(data: errData, encoding: .utf8) ?? ""
                        continuation.finish(throwing: LLMClientError.badHTTPStatus(http.statusCode, errText))
                        return
                    }


                    for try await line in bytes.lines {
                        guard line.hasPrefix("data:") else { continue }
                        let payload = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
                        if payload == "[DONE]" { break }
                        if let data = payload.data(using: .utf8),
                           let piece = try Self.decodeDelta(data) {
                            continuation.yield(piece)
                        }
                    }
                    continuation.finish()

                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    private static func decodeDelta(_ data: Data) throws -> String? {
        struct Delta: Codable { let content: String? }
        struct Choice: Codable { let delta: Delta? }
        struct Root: Codable { let choices: [Choice] }
        return try JSONDecoder().decode(Root.self, from: data).choices.first?.delta?.content
    }
}
