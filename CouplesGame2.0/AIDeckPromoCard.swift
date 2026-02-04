import SwiftUI

struct AIDeckPromoCard: View {
    let vibe: Vibe
    let isLocked: Bool
    let onTap: () -> Void
    let onUpgrade: () -> Void

    @State private var animate = false

    private var accent: Color {
        switch vibe {
        case .warm: return Theme.accentSun
        case .balanced: return Theme.accentPlum
        case .deep: return Theme.accentTwilight
        case .flirty: return Theme.accentSupport
        case .bold: return Theme.accentOrange
        case .spicy: return Theme.accentChili
        }
    }

    private var accentGradient: LinearGradient {
        LinearGradient(
            colors: [accent, accent.opacity(0.6)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    private var needsHighContrastTitle: Bool {
        // Warm (yellow) accent can reduce contrast on bright backgrounds
        return vibe == .warm
    }

    init(vibe: Vibe, isLocked: Bool, onTap: @escaping () -> Void, onUpgrade: @escaping () -> Void) {
        self.vibe = vibe
        self.isLocked = isLocked
        self.onTap = onTap
        self.onUpgrade = onUpgrade
    }

    var body: some View {
        Button {
            if isLocked {
                onUpgrade()
            } else {
                onTap()
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(accentGradient)
                            .frame(width: 30, height: 30)
                        Image(systemName: "wand.and.stars")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 16, height: 16)
                            .foregroundStyle(.white)
                        Circle()
                            .stroke(Color.white.opacity(0.16), lineWidth: 1)
                    }
                    GradientText(text: "AI Deck", gradient: accentGradient, font: .title3.weight(.semibold))
                    Spacer()
                    Group {
                        if isLocked {
                            Label("Premium", systemImage: "lock.fill")
                                .font(.caption.weight(.semibold))
                        } else {
                            Text("New")
                                .font(.caption.weight(.semibold))
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.18))
                    )
                }
                if needsHighContrastTitle {
                    Text("Describe a vibe—get a custom deck in seconds.")
                        .font(Theme.secondaryFont)
                        .foregroundStyle(.primary)
                        .shadow(color: Color.black.opacity(0.25), radius: 1, x: 0, y: 1)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("Describe a vibe—get a custom deck in seconds.")
                        .font(Theme.secondaryFont)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        let models: [ChipModel] = [
                            ChipModel(id: "p1", label: "First date ideas"),
                            ChipModel(id: "p2", label: "Rekindle spark"),
                            ChipModel(id: "p3", label: "Deep talk"),
                            ChipModel(id: "p4", label: "Inside jokes"),
                            ChipModel(id: "p5", label: "Playful dares")
                        ]
                        ForEach(models) { m in
                            ChipPill(model: m, selected: false, height: 30)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                    .padding(.vertical, 2)
                    .contentMargins(.horizontal, 8)
                }
                HStack {
                    Text(isLocked ? "Unlock Premium" : "Create with AI")
                        .font(.body.weight(.semibold))
                        .foregroundColor(.white)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 16)
                        .background(accentGradient.clipShape(Capsule()))
                        .shadow(color: Color.black.opacity(0.25), radius: 10, x: 0, y: 6)
                    Spacer()
                    Text(isLocked ? "Includes AI decks + more" : "Takes ~20s")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .padding(16)
            .glassCard(cornerRadius: Theme.cornerRadiusCard)
            .overlay(
                angularShimmer
                    .opacity(0.18)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous))
                    .allowsHitTesting(false)
            )
            .overlay(
                noiseOverlay
                    .opacity(0.05)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous))
                    .allowsHitTesting(false)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous)
                    .stroke(accent.opacity(0.25))
                    .shadow(color: accent.opacity(0.25), radius: 18, x: 0, y: 10)
            )
            .contentShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous))
        }
        .buttonStyle(.plain)
        .onAppear {
            animate.toggle()
        }
    }

    private var angularShimmer: some View {
        AngularGradient(
            colors: [accent.opacity(0.6), .clear, accent.opacity(0.35), .clear, accent.opacity(0.6)],
            center: .center,
            angle: .degrees(animate ? 360 : 0)
        )
        .animation(.linear(duration: 8).repeatForever(autoreverses: true), value: animate)
    }

    private var noiseOverlay: some View {
        Canvas { ctx, size in
            let count = 50
            for _ in 0..<count {
                let x = CGFloat.random(in: 0...size.width)
                let y = CGFloat.random(in: 0...size.height)
                let rect = CGRect(x: x, y: y, width: 1, height: 1)
                ctx.fill(Path(ellipseIn: rect), with: .color(Color.white.opacity(0.06)))
            }
        }
    }

    private struct GradientText: View {
        let text: String
        let gradient: LinearGradient
        let font: Font

        var body: some View {
            Text(text)
                .font(font)
                .foregroundColor(.clear)
                .overlay(
                    gradient.mask(
                        Text(text)
                            .font(font)
                    )
                )
        }
    }
}

