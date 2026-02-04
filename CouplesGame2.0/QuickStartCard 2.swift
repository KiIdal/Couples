import SwiftUI

struct QuickStartCard: View {
    let deck: DeckModel
    let vibeMode: VibeMode
    let mood: Vibe
    var onStart: () -> Void

    private var tint: Color {
        switch vibeMode {
        case .connect:
            switch mood {
            case .warm: return Theme.accentSun
            case .balanced: return Theme.accentPlum
            case .deep: return Theme.accentTwilight
            default: return Theme.accent
            }
        case .play:
            switch mood {
            case .flirty: return Theme.accentSupport
            case .bold: return Theme.accentOrange
            case .spicy: return Theme.accentChili
            default: return Theme.accent
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles").font(.subheadline).foregroundStyle(.secondary)
                Text("Quick Start").font(.title3.weight(.semibold)).foregroundColor(.primary)
                Spacer()
            }

            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(deck.title ?? deck.gridTitle)
                        .font(Theme.sectionFont)
                        .foregroundColor(.primary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Text(deck.subtitle ?? (vibeMode == .connect ? "A gentle check‑in to reconnect." : "Flirty prompts to spark laughs."))
                        .font(Theme.secondaryFont)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .truncationMode(.tail)
                    HStack(spacing: 10) {
                        if let m = deck.defaultLengthMinutes { MetaPill(text: "\(m) min", systemImage: "clock", font: .caption.weight(.semibold)) }
                        MetaPill(text: "2\u{00A0}players", systemImage: "person.2", font: .caption.weight(.semibold))
                        if let moodStr = deck.mood { MetaPill(text: moodStr.capitalized, systemImage: "sparkles", font: .caption.weight(.semibold)) }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onStart()
                }) {
                    Image(systemName: "play.fill")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(LinearGradient(colors: [tint, tint.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(Circle())
                        .shadow(color: Color.black.opacity(0.25), radius: 10, x: 0, y: 6)
                }
                .buttonStyle(.plain)
                .contentShape(Circle())
            }
        }
        .padding(16)
        .liquidGlass(.card, radius: Theme.cornerRadiusCard)
    }
}

struct QuickStartCard_DeckVariant: View {
    let deck: DeckModel
    let vibeMode: VibeMode
    let mood: Vibe
    var onStart: () -> Void

    private var tint: Color {
        switch vibeMode {
        case .connect:
            switch mood {
            case .warm: return Theme.accentSun
            case .balanced: return Theme.accentPlum
            case .deep: return Theme.accentTwilight
            default: return Theme.accent
            }
        case .play:
            switch mood {
            case .flirty: return Theme.accentSupport
            case .bold: return Theme.accentOrange
            case .spicy: return Theme.accentChili
            default: return Theme.accent
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles").font(.subheadline).foregroundStyle(.secondary)
                Text("Quick Start").font(.title3.weight(.semibold)).foregroundColor(.primary)
                Spacer()
            }

            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(deck.title ?? deck.gridTitle)
                        .font(Theme.sectionFont)
                        .foregroundColor(.primary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Text(deck.subtitle ?? (vibeMode == .connect ? "A gentle check‑in to reconnect." : "Flirty prompts to spark laughs."))
                        .font(Theme.secondaryFont)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .truncationMode(.tail)
                    HStack(spacing: 10) {
                        if let m = deck.defaultLengthMinutes { MetaPill(text: "\(m) min", systemImage: "clock", font: .caption.weight(.semibold)) }
                        MetaPill(text: "2\u{00A0}players", systemImage: "person.2", font: .caption.weight(.semibold))
                        if let moodStr = deck.mood { MetaPill(text: moodStr.capitalized, systemImage: "sparkles", font: .caption.weight(.semibold)) }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onStart()
                }) {
                    Image(systemName: "play.fill")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(LinearGradient(colors: [tint, tint.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(Circle())
                        .shadow(color: Color.black.opacity(0.25), radius: 10, x: 0, y: 6)
                }
                .buttonStyle(.plain)
                .contentShape(Circle())
            }
        }
        .padding(16)
        .liquidGlass(.card, radius: Theme.cornerRadiusCard)
    }
}
