import SwiftUI

struct EndgameRecommendation {
    let id: String
    let title: String
    let subtitle: String
    let duration: String
    let mood: String?
}

struct EndgameOverlayView: View {
    let deckTitle: String?
    let recommendation: EndgameRecommendation
    let subtitle: String?
    let showsRestart: Bool

    var onPlayAnother: (() -> Void)? = nil
    var onRestart: (() -> Void)? = nil
    var onDone: (() -> Void)? = nil
    var onToggleFavorite: ((Bool) -> Void)? = nil
    var onRecommendationTapped: (() -> Void)? = nil

    init(
        deckTitle: String?,
        recommendation: EndgameRecommendation,
        subtitle: String? = nil,
        showsRestart: Bool = true,
        onPlayAnother: (() -> Void)? = nil,
        onRestart: (() -> Void)? = nil,
        onDone: (() -> Void)? = nil,
        onToggleFavorite: ((Bool) -> Void)? = nil,
        onRecommendationTapped: (() -> Void)? = nil
    ) {
        self.deckTitle = deckTitle
        self.recommendation = recommendation
        self.subtitle = subtitle
        self.showsRestart = showsRestart
        self.onPlayAnother = onPlayAnother
        self.onRestart = onRestart
        self.onDone = onDone
        self.onToggleFavorite = onToggleFavorite
        self.onRecommendationTapped = onRecommendationTapped
    }

    @State private var isFavorited: Bool = false
    @State private var showBurst: Bool = true
    @State private var tileAppear: Bool = false
    @State private var favPulse: Bool = false

    var body: some View {
        VStack(spacing: 16) {
            // Celebration header
            CelebrationHeader(deckTitle: deckTitle, microline: microline, showBurst: $showBurst)
                .padding(.bottom, 2)

            Text("Up next")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary.opacity(0.95))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 2)

            // Recommendation tile
            Button {
                onPlayAnother?()
                onRecommendationTapped?()
            } label: {
                RecommendedTile(recommendation: recommendation)
            }
            .buttonStyle(.plain)
            .contentShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous))
            .opacity(tileAppear ? 1 : 0)
            .offset(y: tileAppear ? 0 : 8)
            .animation(.easeOut(duration: 0.25), value: tileAppear)
            .padding(.vertical, 2)

            // Primary CTA: Play another
            Button {
                onPlayAnother?()
            } label: {
                VStack(spacing: 2) {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                            .font(.headline.weight(.semibold))
                        Text("Play next")
                            .font(.headline.weight(.semibold))
                    }
                    Text("\(recommendation.title) • \(recommendation.duration)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryGlassCTA(height: 52))
            .padding(.bottom, -8)

            // Removed redundant "Up next" text line here

            // Secondary actions row
            HStack(spacing: 12) {
                // Save chip (toggle)
                Button {
                    isFavorited.toggle()
                    onToggleFavorite?(isFavorited)
                    favPulse = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { favPulse = false }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: isFavorited ? "heart.fill" : "heart")
                            .font(.caption.weight(.semibold))
                        Text(isFavorited ? "Saved" : "Save")
                            .font(.caption.weight(.semibold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule(style: .continuous)
                            .glassEffect(.regular, in: .capsule)
                            .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))
                    )
                    .contentShape(Capsule())
                    .shadow(color: Color.black.opacity(0.06), radius: 6, y: 2)
                }
                .buttonStyle(.plain)
                .hoverEffect(.highlight)
                .scaleEffect(favPulse ? 1.05 : 1.0)
                .animation(.spring(response: 0.22, dampingFraction: 0.6), value: favPulse)

                Spacer()

                // Done as text-style with chevron and hover
                Button {
                    onDone?()
                } label: {
                    HStack(spacing: 4) {
                        Text("Done")
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                    }
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.primary.opacity(0.92))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .hoverEffect(.highlight)
            }

            // Quaternary: Restart (smaller)
            if showsRestart, onRestart != nil {
                Button(action: { onRestart?() }) {
                    Label("Restart", systemImage: "arrow.clockwise")
                        .labelStyle(.titleAndIcon)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        .frame(maxWidth: 420)
        .glassEffect(.regular, in: .rect(cornerRadius: Theme.cornerRadiusCard))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        )
        .padding(.horizontal, 20)
        .accessibilityAddTraits(.isModal)
        .onAppear {
            // Confetti/sparkle burst quick fade <800ms, tile appear animation
            showBurst = true
            withAnimation(.easeOut(duration: 0.25)) { tileAppear = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                withAnimation(.easeOut(duration: 0.2)) { showBurst = false }
            }
        }
    }

    private var microline: String {
        // Prefer provided subtitle if available, else default message
        if let subtitle = subtitle, !subtitle.isEmpty {
            return subtitle
        }
        return "Nice. Keep the momentum."
    }
}

private struct CelebrationHeader: View {
    let deckTitle: String?
    let microline: String
    @Binding var showBurst: Bool
    @State private var glow: Bool = false

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                if showBurst {
                    SparkleBurst()
                        .transition(.opacity)
                }
                Text("🎉")
                    .font(.system(size: 36))
                    .opacity(showBurst ? 1 : 0.9)
            }
            .frame(height: 50)

            Text("Deck complete")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            if let deckTitle, !deckTitle.isEmpty {
                Text(deckTitle)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            Text(microline)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 2)
        }
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.06))
                .blur(radius: 18)
                .opacity(glow ? 1 : 0)
        )
        .onAppear {
            glow = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                withAnimation(.easeOut(duration: 0.25)) { glow = false }
            }
        }
    }
}

private struct RecommendedTile: View {
    let recommendation: EndgameRecommendation

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            // Leading icon / badge
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.12))
                Image(systemName: "sparkles")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.primary)
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 4) {
                Text(recommendation.title)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(recommendation.subtitle)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Chip(text: recommendation.duration)
                    if let mood = recommendation.mood { Chip(text: mood) }
                }
                .padding(.top, 2)
            }

            Spacer()
        }
        .padding(14)
        .glassEffect(.regular, in: .rect(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 6, y: 3)
    }
}

private struct Chip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(.primary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.white.opacity(0.12), in: Capsule())
    }
}

private struct SparkleBurst: View {
    @State private var anim: Bool = false

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                let angle = Double(i) / 8.0 * 360.0
                Circle()
                    .fill(Color.white.opacity(0.9))
                    .frame(width: 3, height: 3)
                    .offset(x: anim ? CGFloat.random(in: -26...26) : 0,
                            y: anim ? CGFloat.random(in: -18...18) : 0)
                    .scaleEffect(anim ? 1.0 : 0.2)
                    .opacity(anim ? 0 : 1)
                    .rotationEffect(.degrees(angle))
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) { anim = true }
        }
    }
}

#Preview {
    ZStack {
        Color.blue.opacity(0.2).ignoresSafeArea()
        EndgameOverlayView(
            deckTitle: "Gratitude Ping",
            recommendation: EndgameRecommendation(id: "micro_check_in", title: "Micro Check-In", subtitle: "Quick reset", duration: "4 min", mood: "Balanced"),
            onPlayAnother: {},
            onRestart: {},
            onDone: {},
            onToggleFavorite: { _ in },
            onRecommendationTapped: {}
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .padding()
    }
}

