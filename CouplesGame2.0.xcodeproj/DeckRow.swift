import SwiftUI

public struct DeckRow: View {
    let deck: DeckModel
    let vibe: VibeMode
    var onTap: () -> Void
    var onQuickPlay: () -> Void

    public init(deck: DeckModel, vibe: VibeMode, onTap: @escaping () -> Void, onQuickPlay: @escaping () -> Void) {
        self.deck = deck
        self.vibe = vibe
        self.onTap = onTap
        self.onQuickPlay = onQuickPlay
    }

    public var body: some View {
        HStack(spacing: 12) {
            DeckCoverView(deckId: deck.id, corner: 12)
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(deck.title ?? deck.gridTitle)
                    .font(.headline)
                    .lineLimit(1)
                Text(deck.subtitle ?? deck.mood?.capitalized ?? deck.category ?? "")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    if let minutes = deck.defaultLengthMinutes {
                        MetaPill(text: "\(minutes) min", systemImage: "clock", font: .caption.weight(.semibold))
                    }
                    if let mood = deck.mood, !mood.isEmpty {
                        MetaPill(text: mood.capitalized, systemImage: "sparkles", font: .caption.weight(.semibold))
                    }
                }
            }

            Spacer()

            Button(action: onQuickPlay) {
                Image(systemName: "play.fill")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(
                        LinearGradient(colors: [Theme.accent, Theme.accentSupport], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .clipShape(Circle())
                    .shadow(color: Color.black.opacity(0.25), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous)
                .fill(Theme.cardSurface)
                .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
                .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous).stroke(Color.black.opacity(0.06), lineWidth: 1).blendMode(.multiply))
        )
        .contentShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous))
        .onTapGesture { onTap() }
    }
}

#Preview {
    let sample = DeckModel(
        id: "demo",
        title: "New: Cozy Night In",
        subtitle: "Playful prompts for a slow evening",
        vibe: VibeMode.connect.rawValue,
        mood: "warm",
        category: "Foundation",
        cover: nil,
        defaultLengthMinutes: 10,
        pacingProfile: nil,
        cardIds: nil,
        displayTitle: nil
    )
    return ZStack {
        Color.clear.liquidGradientBackground()
        VStack {
            DeckRow(deck: sample, vibe: .connect, onTap: {}, onQuickPlay: {})
                .padding()
        }
    }
}
