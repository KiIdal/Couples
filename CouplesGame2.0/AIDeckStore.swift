import Foundation
import Combine

public struct SavedAIDeck: Codable, Identifiable, Equatable {
    public let id: String
    public let deck: DeckDetail
    public let seed: String

    public init(id: String, deck: DeckDetail, seed: String) {
        self.id = id
        self.deck = deck
        self.seed = seed
    }
}

public final class AIDeckStore: ObservableObject {
    @Published private(set) var saved: [SavedAIDeck] = []

    public static let shared = AIDeckStore()

    private let storageURL: URL

    private var cancellables = Set<AnyCancellable>()

    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let folderURL = appSupport.appendingPathComponent("AIDecks", isDirectory: true)

        if !FileManager.default.fileExists(atPath: folderURL.path) {
            try? FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        }

        storageURL = folderURL.appendingPathComponent("ai_decks.json", isDirectory: false)

        load()

        // Save on changes
        $saved
            .dropFirst()
            .sink { [weak self] _ in self?.save() }
            .store(in: &cancellables)
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: storageURL.path),
              let data = try? Data(contentsOf: storageURL),
              let decoded = try? JSONDecoder().decode([SavedAIDeck].self, from: data)
        else {
            saved = []
            return
        }
        saved = decoded
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(saved)
            try data.write(to: storageURL, options: [.atomic])
        } catch {
            // Ignore write errors silently
        }
    }

    public func upsert(_ envelope: AIDeckEnvelope) {
        let deckId = envelope.deck.id
        let newSaved = SavedAIDeck(id: deckId, deck: envelope.deck, seed: envelope.seed)
        if let index = saved.firstIndex(where: { $0.id == deckId }) {
            saved[index] = newSaved
        } else {
            saved.append(newSaved)
        }
    }

    func asDeckModels() -> [(deck: DeckModel, cards: [CardModel])] {
        saved.compactMap { savedDeck in
            mapToModel(deckDetail: savedDeck.deck)
        }
    }

    func model(for id: String) -> (DeckModel, [CardModel])? {
        guard let savedDeck = saved.first(where: { $0.id == id }) else { return nil }
        return mapToModel(deckDetail: savedDeck.deck)
    }

    private func mapToModel(deckDetail: DeckDetail) -> (DeckModel, [CardModel]) {
        let deckId = deckDetail.id
        let vibeOrMode = deckDetail.vibe ?? deckDetail.mode
        let coverURL = deckDetail.cover?.url

        let deckModel = DeckModel(
            id: deckId,
            title: deckDetail.title,
            subtitle: deckDetail.subtitle,
            vibe: vibeOrMode,
            mood: deckDetail.mood,
            category: deckDetail.category,
            cover: coverURL,
            defaultLengthMinutes: deckDetail.defaultLengthMinutes,
            pacingProfile: nil,
            cardIds: nil,
            displayTitle: nil
        )

        let cards: [CardModel] = deckDetail.cards.map { cardDetail in
            CardModel(
                id: cardDetail.id,
                deckId: deckId,
                type: cardDetail.type,
                intensity: cardDetail.intensity,
                tags: cardDetail.tags,
                text: cardDetail.text
            )
        }

        return (deckModel, cards)
    }
}
