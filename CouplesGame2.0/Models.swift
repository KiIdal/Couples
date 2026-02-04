import SwiftUI

struct AppContent: Codable, Equatable {
    let schemaVersion: Int
    let contentVersion: Int
    let app: AppInfo?
    let updatedAt: String?
    let taxonomies: TaxonomyGroup?
    let content: AppContentBody
}

struct AppInfo: Codable, Equatable {
    let id: String
    let name: String
    let defaultLocale: String?
}

struct TaxonomyGroup: Codable, Equatable {
    let vibes: [TaxonomyItem]?
    let moods: [TaxonomyItem]?
    let categories: [TaxonomyItem]?
    let topics: [TaxonomyItem]?
    let genders: [TaxonomyItem]?
}

struct TaxonomyItem: Codable, Identifiable, Equatable {
    let id: String
    let label: String
}

struct AppContentBody: Codable, Equatable {
    let promptSets: [PromptSet]?
    let decks: [DeckModel]?
    let cards: [CardModel]?
}

struct PromptSet: Codable, Identifiable, Equatable {
    let id: String
    let type: String?
    let title: String?
    let subtitle: String?
    let vibe: String?
    let mood: String?
    let mode: String?
    let playerConstraints: PlayerConstraints?
    let pacing: Pacing?
    let tags: [String]?
    let items: [WarmUpPrompt]
}

struct PlayerConstraints: Codable, Equatable {
    let min: Int?
    let max: Int?
}

struct Pacing: Codable, Equatable {
    let defaultCount: Int?
    let light: Int?
    let medium: Int?
    let deep: Int?
}

struct WarmUpPrompt: Codable, Identifiable, Equatable {
    let id: String
    let depth: Int?
    let text: String?
    let topics: [String]?
}

struct DeckModel: Identifiable, Codable, Equatable {
    let id: String
    let title: String?
    let subtitle: String?
    let vibe: String?
    let mood: String?
    let category: String?
    let cover: String?
    let defaultLengthMinutes: Int?
    let pacingProfile: PacingProfile?
    let cardIds: [String]?
    let displayTitle: String?
    
    var gridTitle: String { (displayTitle?.isEmpty == false) ? displayTitle! : (title ?? "") }
}

struct PacingProfile: Codable, Equatable {
    let curve: String?
    let distribution30: [String: Int]?
    let intensityCapByMode: [String: Int]?
}

struct CardModel: Identifiable, Codable, Equatable {
    let id: String
    let deckId: String?
    let type: String?
    let intensity: Int?
    let tags: [String]?
    let text: String?
}

// Gender enum
enum Gender: String, CaseIterable, Identifiable, Codable {
    case male, female, nonbinary, other, undisclosed
    var id: String { rawValue }
    var label: String {
        switch self {
        case .male: return "Male"
        case .female: return "Female"
        case .nonbinary: return "Nonbinary"
        case .other: return "Other"
        case .undisclosed: return "Prefer not to say"
        }
    }
}

enum VibeMode: String, CaseIterable, Identifiable {
    case connect
    case play

    var id: String { rawValue }

    var label: String {
        switch self {
        case .connect: return "Connect"
        case .play: return "Play"
        }
    }
}

// Player model
struct Player: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var gender: Gender
    init(id: UUID = UUID(), name: String, gender: Gender = .undisclosed) {
        self.id = id
        self.name = name
        self.gender = gender
    }
}

// Prompt depth enum
enum PromptDepth: Int, Codable, CaseIterable, Identifiable {
    case one = 1, two = 2, three = 3
    var id: Int { rawValue }
    var label: String {
        switch self {
        case .one: return "Warm-Up"
        case .two: return "Curious"
        case .three: return "Deep"
        }
    }
}

