import Foundation
import Combine
import SwiftUI

@MainActor
final class ContentStore: ObservableObject {
    enum ContentSource: String {
        case bundled, remoteCached, error
    }

    @Published private(set) var content: AppContent?
    @Published private(set) var contentSource: ContentSource = .bundled
    @Published var errorMessage: String?
    @Published var indexDecks: [DeckModel] = []
    @Published private(set) var deckDetailCache: [String: DeckModel] = [:]
    @Published private(set) var deckCardsCache: [String: [CardModel]] = [:]
    private var didPreloadAll: Bool = false
    
    init() {
        // Kick off preloading as soon as the store is created (app launch)
        Task { [weak self] in
            await self?.preloadAll()
        }
    }

    // MARK: - Loading
    func loadInitial() async {
        print("ContentStore.loadInitial: Starting loadInitial")
        // Try remote cache
        if let data = RemoteContentManager.shared.cachedData() {
            print("ContentStore.loadInitial: Found cached remote data, size: \(data.count) bytes")
            if let loaded = decodeContent(from: data) {
                self.content = loaded
                self.contentSource = .remoteCached
                print("ContentStore.loadInitial: Loaded content from remote cache with \((loaded.content.decks ?? []).count) decks and \((loaded.content.promptSets ?? []).count) promptSets")
                return
            } else {
                print("ContentStore.loadInitial: Failed to decode content from remote cached data")
            }
        } else {
            print("ContentStore.loadInitial: No cached remote data found")
        }
        // Fallback: bundled
        if let bundledURL = Bundle.main.url(forResource: "coupleops_content", withExtension: "json") {
            print("ContentStore.loadInitial: Found bundled content URL: \(bundledURL)")
            if let bundledData = try? Data(contentsOf: bundledURL) {
                print("ContentStore.loadInitial: Loaded bundled data, size: \(bundledData.count) bytes")
                if let loaded = decodeContent(from: bundledData) {
                    self.content = loaded
                    self.contentSource = .bundled
                    print("ContentStore.loadInitial: Loaded content from bundled file with \((loaded.content.decks ?? []).count) decks and \((loaded.content.promptSets ?? []).count) promptSets")
                    return
                } else {
                    print("ContentStore.loadInitial: Failed to decode content from bundled data")
                }
            } else {
                print("ContentStore.loadInitial: Failed to load bundled data from URL")
            }
        } else {
            print("ContentStore.loadInitial: Bundled content file not found")
        }
        // Failure
        self.content = nil
        self.contentSource = .error
        self.errorMessage = "Unable to load content."
        print("ContentStore.loadInitial: Failed to load any content - set error state")
    }

    func refreshRemote(force: Bool = false) async {
        print("ContentStore.refreshRemote: Called with force = \(force)")
        let result = await RemoteContentManager.shared.fetchIfNeeded(force: force)
        print("ContentStore.refreshRemote: fetchIfNeeded returned: \(result)")
        switch result {
        case .success(let fetchResult):
            switch fetchResult {
            case .updated(let data):
                print("ContentStore.refreshRemote: Received .updated with data size: \(data.count) bytes")
                if let stringPreview = String(data: data.prefix(100), encoding: .utf8) {
                    print("ContentStore.refreshRemote: Data preview (first 100 chars): \(stringPreview)")
                } else {
                    print("ContentStore.refreshRemote: Unable to convert data preview to string")
                }
                if let loaded = decodeContent(from: data) {
                    print("ContentStore.refreshRemote: Decoded content with \((loaded.content.decks ?? []).count) decks and \((loaded.content.promptSets ?? []).count) promptSets")
                    withAnimation { // Animate content swap
                        self.content = loaded
                        self.contentSource = .remoteCached
                    }
                } else {
                    print("ContentStore.refreshRemote: Failed to decode content from updated data")
                    if let stringData = String(data: data, encoding: .utf8) {
                        print("ContentStore.refreshRemote: Full data:\n\(stringData)")
                    }
                }
            case .noChange:
                print("ContentStore.refreshRemote: Received .noChange - no update needed")
            }
        case .failure(let error):
            print("ContentStore.refreshRemote: fetchIfNeeded failed with error: \(error)")
            // Network error - keep using whatever we have
        }
    }

    // MARK: - Helpers
    private func decodeContent(from data: Data) -> AppContent? {
        let decoder = JSONDecoder()
        return try? decoder.decode(AppContent.self, from: data)
    }
    
    // MARK: - Shared caches accessors
    func cachedDeckDetail(for id: String) -> DeckModel? { deckDetailCache[id] }
    func cachedCards(for id: String) -> [CardModel]? { deckCardsCache[id] }
    
    // MARK: - Cache mutators (public)
    func cacheCards(_ cards: [CardModel], for deckId: String) {
        guard !cards.isEmpty else { return }
        deckCardsCache[deckId] = cards
    }

    // MARK: - New split content (index + deck detail)
    func loadIndex(force: Bool = false) async {
        do {
            let summaries = try await ContentClient.shared.fetchIndex(forceRefresh: force)
            let mapped: [DeckModel] = summaries.map { s in
                DeckModel(
                    id: s.id,
                    title: s.title,
                    subtitle: s.subtitle,
                    vibe: s.vibe,
                    mood: s.mood,
                    category: s.category,
                    cover: s.cover?.url,
                    defaultLengthMinutes: s.defaultLengthMinutes,
                    pacingProfile: nil,
                    cardIds: nil,
                    displayTitle: nil
                )
            }
            await MainActor.run {
                self.indexDecks = mapped
            }
        } catch {
            print("ContentStore.loadIndex error: \(error)")
        }
    }
    func fetchDeckDetail(deckId: String) async throws -> (DeckModel, [CardModel]) {
        let detail = try await ContentClient.shared.fetchDeck(deckId: deckId)
        let deck = DeckModel(
            id: detail.id,
            title: detail.title,
            subtitle: detail.subtitle,
            vibe: detail.vibe ?? detail.mode,
            mood: detail.mood,
            category: detail.category,
            cover: detail.cover?.url,
            defaultLengthMinutes: detail.defaultLengthMinutes,
            pacingProfile: nil,
            cardIds: nil,
            displayTitle: nil
        )
        let cards: [CardModel] = detail.cards.map { c in
            CardModel(id: c.id, deckId: detail.id, type: c.type, intensity: c.intensity, tags: c.tags, text: c.text)
        }
        
        // Populate shared caches (avoid caching empty arrays)
        if !cards.isEmpty {
            self.deckDetailCache[deckId] = deck
            self.deckCardsCache[deckId] = cards
        }
        print("ContentStore.fetchDeckDetail: deckId=\(deckId) cards=\(cards.count) cached=\(!cards.isEmpty)")
        return (deck, cards)
    }
    
    // MARK: - Prefetching
    
    func preloadAll() async {
        if didPreloadAll {
            print("ContentStore.preloadAll: already ran, skipping")
            return
        }
        didPreloadAll = true
        print("ContentStore.preloadAll: starting")

        await loadInitial()
        await refreshRemote(force: false)
        await loadIndex(force: false)

        let deckIDs: [String]
        if !indexDecks.isEmpty {
            deckIDs = indexDecks.map { $0.id }
        } else {
            deckIDs = content?.content.decks?.map { $0.id } ?? []
        }
        print("ContentStore.preloadAll: index has \(deckIDs.count) deck IDs")

        await withTaskGroup(of: Void.self) { group in
            for id in deckIDs {
                group.addTask { [weak self] in
                    guard let self else { return }
                    do {
                        _ = try await self.fetchDeckDetail(deckId: id)
                        print("ContentStore.preloadAll: prefetched deck detail for id=\(id)")
                    } catch {
                        print("ContentStore.preloadAll: FAILED prefetch deck id=\(id) error=\(error)")
                    }
                }
            }

            // Prefetch covers
            let decksForCovers = indexDecks.isEmpty ? (content?.content.decks ?? []) : indexDecks
            for deck in decksForCovers {
                if let coverURL = deck.cover, coverURL.hasPrefix("http") {
                    group.addTask {
                        await self.prefetchImage(urlString: coverURL)
                    }
                }
            }
        }
        print("ContentStore.preloadAll: completed")
    }
    
    private func prefetchImage(urlString: String) async {
        guard let url = URL(string: urlString) else { return }
        let request = URLRequest(url: url)
        if URLCache.shared.cachedResponse(for: request) != nil {
            return
        }
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse,
                  200...299 ~= httpResponse.statusCode else {
                return
            }
            let cachedResponse = CachedURLResponse(response: response, data: data)
            URLCache.shared.storeCachedResponse(cachedResponse, for: request)
        } catch {
            // ignore errors
        }
    }
}

