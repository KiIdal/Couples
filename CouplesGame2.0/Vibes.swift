import Foundation
import Combine

enum Mood: String, Codable, CaseIterable, Identifiable, Equatable {
  case warm, balanced, deep
  case flirty, bold, spicy

  var id: String { rawValue }

  var mode: VibeMode {
    switch self {
      case .warm, .balanced, .deep: return .connect
      case .flirty, .bold, .spicy: return .play
    }
  }

  var label: String {
    switch self {
      case .warm: return "Warm"
      case .balanced: return "Balanced"
      case .deep: return "Deep"
      case .flirty: return "Flirty"
      case .bold: return "Bold"
      case .spicy: return "Spicy"
    }
  }

  var symbol: String {
    switch self {
      case .warm: return "sun.max"
      case .balanced: return "circle.lefthalf.filled"
      case .deep: return "drop"
      case .flirty: return "sparkles"
      case .bold: return "bolt"
      case .spicy: return "flame"
    }
  }

  static func options(for mode: VibeMode) -> [Mood] {
    Mood.allCases.filter { $0.mode == mode }
  }

  init?(backendValue: String) {
    let normalized = backendValue
      .trimmingCharacters(in: .whitespacesAndNewlines)
      .lowercased()
      .replacingOccurrences(of: "-", with: "_")
      .replacingOccurrences(of: " ", with: "_")
    self.init(rawValue: normalized)
  }
}

extension VibeMode {
  var defaultMood: Mood { self == .connect ? .warm : .flirty }
}

final class VibeFilterState: ObservableObject {
  @Published var mode: VibeMode { didSet { syncMoodToMode() } }
  @Published var mood: Mood

  init(mode: VibeMode = .connect, mood: Mood? = nil) {
    self.mode = mode
    self.mood = mood ?? mode.defaultMood
    syncMoodToMode()
  }

  var availableMoods: [Mood] { Mood.options(for: mode) }

  private func syncMoodToMode() {
    if mood.mode != mode { mood = mode.defaultMood }
  }
}

// Temporary alias to ease migration from legacy Vibe enum usages
typealias Vibe = Mood
