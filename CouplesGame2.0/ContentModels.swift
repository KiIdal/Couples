import Foundation

// MARK: - New endpoint models

public struct DeckCoverInfo: Codable, Equatable {
    public let key: String?
    public let url: String?
    
    public init(key: String? = nil, url: String? = nil) {
        self.key = key
        self.url = url
    }
}

public struct DeckSummary: Codable, Identifiable, Equatable {
    public let id: String
    public let title: String?
    public let subtitle: String?
    public let vibe: String? // connect | play
    public let mood: String? // optional; included when available
    public let category: String?
    public let defaultLengthMinutes: Int?
    public let cover: DeckCoverInfo?
    public let deckUrl: String?
    
    public init(id: String,
                title: String? = nil,
                subtitle: String? = nil,
                vibe: String? = nil,
                mood: String? = nil,
                category: String? = nil,
                defaultLengthMinutes: Int? = nil,
                cover: DeckCoverInfo? = nil,
                deckUrl: String? = nil) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.vibe = vibe
        self.mood = mood
        self.category = category
        self.defaultLengthMinutes = defaultLengthMinutes
        self.cover = cover
        self.deckUrl = deckUrl
    }
}

public struct DeckDetail: Codable, Identifiable, Equatable {
    public let id: String
    public let title: String?
    public let subtitle: String?
    public let vibe: String?
    public let mood: String?
    public let category: String?
    public let defaultLengthMinutes: Int?
    public let cover: DeckCoverInfo?
    public let mode: String? // may duplicate vibe in some payloads
    public let playerConstraints: PlayerConstraintsDTO?
    public let pacingProfile: PacingProfileDTO?
    public let cards: [DeckCard]
    
    public init(id: String,
                title: String? = nil,
                subtitle: String? = nil,
                vibe: String? = nil,
                mood: String? = nil,
                category: String? = nil,
                defaultLengthMinutes: Int? = nil,
                cover: DeckCoverInfo? = nil,
                mode: String? = nil,
                playerConstraints: PlayerConstraintsDTO? = nil,
                pacingProfile: PacingProfileDTO? = nil,
                cards: [DeckCard]) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.vibe = vibe
        self.mood = mood
        self.category = category
        self.defaultLengthMinutes = defaultLengthMinutes
        self.cover = cover
        self.mode = mode
        self.playerConstraints = playerConstraints
        self.pacingProfile = pacingProfile
        self.cards = cards
    }
}

public struct PlayerConstraintsDTO: Codable, Equatable {
    public let min: Int?
    public let max: Int?
    
    public init(min: Int? = nil, max: Int? = nil) {
        self.min = min
        self.max = max
    }
}

public struct PacingProfileDTO: Codable, Equatable {
    public let curve: String?
    public let distribution30: [String: Int]?
    public let intensityCapByMode: [String: Int]?
    
    public init(curve: String? = nil,
                distribution30: [String: Int]? = nil,
                intensityCapByMode: [String: Int]? = nil) {
        self.curve = curve
        self.distribution30 = distribution30
        self.intensityCapByMode = intensityCapByMode
    }
}

public struct DeckCard: Codable, Identifiable, Equatable {
    public let id: String
    public let type: String?
    public let intensity: Int?
    public let tags: [String]?
    public let text: String?
    
    public init(id: String,
                type: String? = nil,
                intensity: Int? = nil,
                tags: [String]? = nil,
                text: String? = nil) {
        self.id = id
        self.type = type
        self.intensity = intensity
        self.tags = tags
        self.text = text
    }
}
