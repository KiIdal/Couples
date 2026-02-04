import Foundation

public final class AIDeckService {
    private let baseURL: URL
    private let session: URLSession
    private let jsonEncoder: JSONEncoder
    private let jsonDecoder: JSONDecoder

    public init(baseURL: URL = URL(string: "https://autumn-star-86a9.even-kildal.workers.dev")!) {
        self.baseURL = baseURL
        self.session = .shared
        self.jsonEncoder = JSONEncoder()
        self.jsonDecoder = JSONDecoder()
        // Use default date encoding/decoding strategies
    }

    public func generateDeck(_ request: AIGenerateRequest) async throws -> AIDeckEnvelope {
        try await postJSON(path: "/ai/deck", body: request)
    }

    public func refineDeck(_ request: AIRefineRequest) async throws -> AIDeckEnvelope {
        try await postJSON(path: "/ai/refine", body: request)
    }

    private func postJSON<T: Encodable, R: Decodable>(path: String, body: T) async throws -> R {
        let url = baseURL.appendingPathComponent(path)

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try jsonEncoder.encode(body)
#if DEBUG
        do {
            let dbg = JSONEncoder()
            if #available(iOS 13.0, *) {
                dbg.outputFormatting = [.prettyPrinted, .sortedKeys]
            } else {
                dbg.outputFormatting = [.prettyPrinted]
            }
            let data = try dbg.encode(body)
            if let json = String(data: data, encoding: .utf8) {
                print("[AIDeckService] POST \(path) payload:\n\(json)")
            }
        } catch {
            print("[AIDeckService] Failed to encode debug payload for \(path): \(error)")
        }
#endif

        let (data, response) = try await session.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NSError(domain: "AIDeckService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let preview = String(data: data.prefix(200), encoding: .utf8) ?? "<non-text response>"
            throw NSError(domain: "AIDeckService",
                          code: httpResponse.statusCode,
                          userInfo: [NSLocalizedDescriptionKey: "HTTP \(httpResponse.statusCode): \(preview)"])
        }

        return try jsonDecoder.decode(R.self, from: data)
    }
}

