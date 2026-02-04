import Foundation

public struct AIDeckEnvelope: Codable, Equatable {
    public let schemaVersion: Int
    public let contentVersion: Int
    public let generatedAt: String
    public let draftId: String
    public let seed: String
    public let warnings: [String]?
    public let deck: DeckDetail

    public init(schemaVersion: Int, contentVersion: Int, generatedAt: String, draftId: String, seed: String, warnings: [String]?, deck: DeckDetail) {
        self.schemaVersion = schemaVersion
        self.contentVersion = contentVersion
        self.generatedAt = generatedAt
        self.draftId = draftId
        self.seed = seed
        self.warnings = warnings
        self.deck = deck
    }
}

public struct AIGenerateRequest: Codable {
    public let mode: String
    public let mood: String
    public let minutes: Int
    public let intent: String
    public let players: Int
    public let prompt: String
    public let intensity: Double?

    public init(mode: String, mood: String, minutes: Int, intent: String, players: Int, prompt: String, intensity: Double? = nil) {
        self.mode = mode
        self.mood = mood
        self.minutes = minutes
        self.intent = intent
        self.players = players
        self.prompt = prompt
        self.intensity = intensity
    }
}

public struct AIRefineOp: Codable {
    public let type: String
    public let value: String

    public init(type: String, value: String) {
        self.type = type
        self.value = value
    }
}

public struct AIRefineRequest: Codable {
    public let seed: String
    public let ops: [AIRefineOp]
    public let keepIds: [String]?
    public let deck: DeckDetail

    public init(seed: String, ops: [AIRefineOp], keepIds: [String]?, deck: DeckDetail) {
        self.seed = seed
        self.ops = ops
        self.keepIds = keepIds
        self.deck = deck
    }
}
