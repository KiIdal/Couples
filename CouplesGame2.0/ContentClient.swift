import Foundation

// Envelope for index responses that wrap the array
private struct IndexEnvelope: Codable {
    let decks: [DeckSummary]?
    let items: [DeckSummary]?
}

// MARK: - ContentClient

public final class ContentClient {
    public static let shared = ContentClient()

    // Endpoints
    private let baseURL = URL(string: "https://autumn-star-86a9.even-kildal.workers.dev")!
    private var indexURL: URL { baseURL.appendingPathComponent("index.json") }
    private func deckURL(for id: String) -> URL { baseURL.appendingPathComponent("deck").appendingPathComponent(id) }

    // Caches
    private struct CachedIndex { let timestamp: Date; let items: [DeckSummary] }
    private var cachedIndex: CachedIndex?
    private var cachedDecks: [String: DeckDetail] = [:]

    // TTL for index cache (5 minutes)
    private let indexTTL: TimeInterval = 5 * 60

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        return d
    }()

    private init() {}

    // MARK: - Public API

    public func fetchIndex(forceRefresh: Bool = false) async throws -> [DeckSummary] {
        if !forceRefresh, let cached = cachedIndex, Date().timeIntervalSince(cached.timestamp) < indexTTL {
            return cached.items
        }
        var request = URLRequest(url: indexURL)
        request.httpMethod = "GET"
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        // Try decoding a top-level array first
        if let items = try? decoder.decode([DeckSummary].self, from: data) {
            cachedIndex = CachedIndex(timestamp: Date(), items: items)
            return items
        }
        // Fallback to envelope { decks: [...]} or { items: [...] }
        let envelope = try decoder.decode(IndexEnvelope.self, from: data)
        let list = envelope.decks ?? envelope.items ?? []
        cachedIndex = CachedIndex(timestamp: Date(), items: list)
        return list
    }

    public func fetchDeck(deckId: String) async throws -> DeckDetail {
        if let cached = cachedDecks[deckId] { return cached }
        var request = URLRequest(url: deckURL(for: deckId))
        request.httpMethod = "GET"
        print("ContentClient.fetchDeck: GET deck id=\(deckId) url=\(request.url?.absoluteString ?? "?")")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse {
            print("ContentClient.fetchDeck: status=\(http.statusCode) for id=\(deckId)")
        }
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        if http.statusCode == 404 { throw URLError(.fileDoesNotExist) }
        guard (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
        let detail = try decoder.decode(DeckDetail.self, from: data)
        print("ContentClient.fetchDeck: decoded deck id=\(deckId) cards=\(detail.cards.count)")
        if detail.cards.isEmpty {
            if let preview = String(data: data.prefix(200), encoding: .utf8) {
                print("ContentClient.fetchDeck: WARNING empty cards for id=\(deckId). Body preview=\n\(preview)")
            } else {
                print("ContentClient.fetchDeck: WARNING empty cards for id=\(deckId). Unable to preview body")
            }
        }
        cachedDecks[deckId] = detail
        return detail
    }
}
