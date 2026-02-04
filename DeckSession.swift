// Persistence for deck sessions and resume state
import Foundation

struct DeckSession: Codable, Equatable {
    let deckId: String
    var currentIndex: Int
    var total: Int
    var startedAt: Date
    var lastUpdated: Date

    var isComplete: Bool { currentIndex >= max(total, 1) }
    var progressFraction: Double { total > 0 ? Double(currentIndex) / Double(total) : 0 }
}

enum SessionStore {
    private static let key = "deckSessionsById"

    private static func loadAll() -> [String: DeckSession] {
        guard let raw = UserDefaults.standard.string(forKey: key),
              let data = raw.data(using: .utf8),
              let dict = try? JSONDecoder().decode([String: DeckSession].self, from: data) else {
            return [:]
        }
        return dict
    }

    private static func saveAll(_ dict: [String: DeckSession]) {
        if let data = try? JSONEncoder().encode(dict),
           let str = String(data: data, encoding: .utf8) {
            UserDefaults.standard.set(str, forKey: key)
        }
    }

    static func activeSession(for deckId: String) -> DeckSession? {
        let all = loadAll()
        guard let s = all[deckId], !s.isComplete else { return nil }
        return s
    }

    static func session(for deckId: String) -> DeckSession? {
        loadAll()[deckId]
    }

    static func updateProgress(deckId: String, currentIndex: Int, total: Int) {
        var all = loadAll()
        let now = Date()
        if var existing = all[deckId] {
            existing.currentIndex = max(0, min(currentIndex, max(total - 1, 0)))
            existing.total = total
            existing.lastUpdated = now
            all[deckId] = existing
        } else {
            let session = DeckSession(deckId: deckId, currentIndex: max(0, min(currentIndex, max(total - 1, 0))), total: total, startedAt: now, lastUpdated: now)
            all[deckId] = session
        }
        saveAll(all)
    }

    static func clear(deckId: String) {
        var all = loadAll()
        all.removeValue(forKey: deckId)
        saveAll(all)
    }

    static func markCompleted(deckId: String, total: Int) {
        var all = loadAll()
        let now = Date()
        all[deckId] = DeckSession(deckId: deckId, currentIndex: total, total: total, startedAt: all[deckId]?.startedAt ?? now, lastUpdated: now)
        saveAll(all)
    }
}
