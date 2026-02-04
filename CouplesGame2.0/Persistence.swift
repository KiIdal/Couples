// Persistence.swift
// Helpers for Warm-Up Quiz (flat file structure)
import Foundation

struct AIDeckBundle: Codable, Equatable, Identifiable {
    var id: String { deck.id }
    let deck: DeckModel
    let cards: [CardModel]
    let prompt: String
}

struct WarmUpPersistence {
    // MARK: - Keys
    static let playersKey = "warmup.players"
    static let favoritesKey = "warmup.favorites"
    // MARK: - AI Decks
    private static let aiDecksKey = "warmup.aiDecks"

    // MARK: - Players
    static func loadPlayers() -> [Player] {
        guard let data = UserDefaults.standard.data(forKey: playersKey) else { return [] }
        return (try? JSONDecoder().decode([Player].self, from: data)) ?? []
    }
    static func savePlayers(_ players: [Player]) {
        if let data = try? JSONEncoder().encode(players) {
            UserDefaults.standard.set(data, forKey: playersKey)
        }
    }
    static func clearPlayers() {
        UserDefaults.standard.removeObject(forKey: playersKey)
    }

    // MARK: - Favorites
    static func loadFavorites() -> [String] {
        UserDefaults.standard.stringArray(forKey: favoritesKey) ?? []
    }
    static func saveFavorites(_ ids: [String]) {
        UserDefaults.standard.set(ids, forKey: favoritesKey)
    }
    static func clearFavorites() {
        UserDefaults.standard.removeObject(forKey: favoritesKey)
    }

    // MARK: - AI Decks
    static func loadAIDecks() -> [AIDeckBundle] {
        guard let data = UserDefaults.standard.data(forKey: aiDecksKey) else { return [] }
        return (try? JSONDecoder().decode([AIDeckBundle].self, from: data)) ?? []
    }

    static func saveAIDecks(_ bundles: [AIDeckBundle]) {
        if let data = try? JSONEncoder().encode(bundles) {
            UserDefaults.standard.set(data, forKey: aiDecksKey)
        }
    }

    static func appendAIDeck(_ bundle: AIDeckBundle) {
        var current = loadAIDecks()
        // Remove any existing with same id then insert at front
        current.removeAll { $0.id == bundle.id }
        current.insert(bundle, at: 0)
        saveAIDecks(current)
    }

    static func removeAIDeck(id: String) {
        var current = loadAIDecks()
        current.removeAll { $0.id == id }
        saveAIDecks(current)
    }

    static func clearAIDecks() {
        UserDefaults.standard.removeObject(forKey: aiDecksKey)
    }
}
