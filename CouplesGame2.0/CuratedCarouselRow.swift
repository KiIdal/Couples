import SwiftUI

struct CuratedCarouselRow: View {
    let selectedVibe: Vibe
    let aiPremiumLocked: Bool
    let continueItem: (deck: DeckModel, current: Int, total: Int)?
    let featuredDeck: DeckModel?

    var onAI: () -> Void
    var onUpgrade: () -> Void
    var onResume: (DeckModel) -> Void
    var onFeatured: (DeckModel) -> Void

    private var cardWidth: CGFloat { 320 }
    private var cardHeight: CGFloat { 176 }
    private var corner: CGFloat { Theme.cornerRadiusCard }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                AIDeckPromoCard(
                    vibe: selectedVibe,
                    isLocked: aiPremiumLocked,
                    onTap: onAI,
                    onUpgrade: onUpgrade
                )
                .frame(width: cardWidth, height: cardHeight)
                .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))

                if let cont = continueItem {
                    ContinueMiniCard(deck: cont.deck, current: cont.current, total: cont.total) {
                        onResume(cont.deck)
                    }
                    .frame(width: cardWidth, height: cardHeight)
                    .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
                }

                if let feature = featuredDeck {
                    FeaturedMiniCard(deck: feature) {
                        onFeatured(feature)
                    }
                    .frame(width: cardWidth, height: cardHeight)
                    .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
                }
            }
            .padding(.horizontal, 18)
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
    }
}

struct ContinueMiniCard: View {
    let deck: DeckModel
    let current: Int
    let total: Int
    var onResume: () -> Void
    
    @State private var progressFill: CGFloat = 0

    var body: some View {
        Button(action: onResume) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: "arrow.clockwise.circle.fill")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                    Text("Continue").font(.headline)
                    Spacer()
                }
                Text(deck.title ?? deck.gridTitle)
                    .font(.subheadline)
                    .lineLimit(1)
                Text("Card \(current)/\(max(total,1))")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                GeometryReader { geo in
                    let w = geo.size.width
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.18))
                        Capsule().fill(Theme.accent.opacity(0.85))
                            .frame(width: w * progressFill)
                    }
                }
                .frame(height: 3)
            }
            .padding(16)
            .liquidGlass(.card, radius: Theme.cornerRadiusCard)
        }
        .buttonStyle(PressEffectStyle())
        .onAppear {
            progressFill = 0
            let computed = CGFloat(Double(current) / Double(max(total, 1)))
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                withAnimation(Motion.progress) { progressFill = computed }
            }
        }
    }
}

private struct FeaturedMiniCard: View {
    let deck: DeckModel
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(LinearGradient(colors: [Theme.accent.opacity(0.35), Theme.accent.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 44, height: 44)
                    .overlay(Image(systemName: "star.fill").foregroundStyle(.white))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Today’s pick")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(deck.title ?? deck.gridTitle)
                        .font(.headline)
                        .lineLimit(2)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            .padding(16)
            .liquidGlass(.card, radius: Theme.cornerRadiusCard)
        }
        .buttonStyle(.plain)
    }
}

private struct PressEffectStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .opacity(configuration.isPressed ? 0.96 : 1.0)
            .animation(Motion.press, value: configuration.isPressed)
    }
}
