import SwiftUI

// SurfaceStyle helper for reduced transparency fallback
struct SurfaceStyle {
    static func chipFill(reduceTransparency: Bool) -> AnyShapeStyle {
        if reduceTransparency {
            return AnyShapeStyle(Color(.secondarySystemBackground))
        } else {
            return AnyShapeStyle(.ultraThinMaterial)
        }
    }
    
    static func buttonFill(reduceTransparency: Bool) -> AnyShapeStyle {
        if reduceTransparency {
            return AnyShapeStyle(Color(.secondarySystemBackground))
        } else {
            return AnyShapeStyle(.ultraThinMaterial)
        }
    }
}

// Stable hash helper for deterministic seeding (FNV-1a 64-bit).
extension String {
    func stableHash64() -> UInt64 {
        let fnvOffset: UInt64 = 14695981039346656037
        let fnvPrime: UInt64 = 1099511628211
        return unicodeScalars.reduce(fnvOffset) { hash, scalar in
            (hash ^ UInt64(scalar.value)) &* fnvPrime
        }
    }
}

// DeckCoverView: deterministic gradient per deck id, or remote image if provided
struct DeckCoverView: View {
    let deckId: String
    let corner: CGFloat
    var remoteURL: String? = nil
    var showsBorder: Bool = true

    private static let palettes: [[Color]] = [
        // Sand/Peach/Blush
        [Color(red:0.98,green:0.91,blue:0.84), Color(red:0.98,green:0.77,blue:0.67), Color(red:0.96,green:0.86,blue:0.92)],
        // Blush/Lavender/Cream
        [Color(red:0.97,green:0.81,blue:0.81), Color(red:0.94,green:0.88,blue:0.95), Color(red:0.99,green:0.93,blue:0.90)],
        // Plum/Rose/Mist
        [Color(red:0.69,green:0.56,blue:0.67), Color(red:0.91,green:0.68,blue:0.77), Color(red:0.93,green:0.85,blue:0.90)],
        // Coral/Apricot/Pink
        [Color(red:0.98,green:0.72,blue:0.62), Color(red:0.99,green:0.87,blue:0.70), Color(red:0.99,green:0.85,blue:0.85)],
        // Mauve/Lilac/Warm Grey
        [Color(red:0.87,green:0.79,blue:0.89), Color(red:0.94,green:0.89,blue:0.92), Color(red:0.79,green:0.74,blue:0.72)],
        // Rose/Shell/Champagne
        [Color(red:0.96,green:0.84,blue:0.85), Color(red:0.99,green:0.93,blue:0.90), Color(red:0.98,green:0.96,blue:0.91)]
    ]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let remoteURL, !remoteURL.isEmpty {
                    if remoteURL.lowercased().hasPrefix("http") {
                        if let url = URL(string: remoteURL) {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFill()
                                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                                        .clipped()
                                case .failure(_):
                                    fallbackGradient
                                        .frame(width: geo.size.width, height: geo.size.height)
                                        .clipped()
                                case .empty:
                                    fallbackGradient
                                        .opacity(0.6)
                                        .frame(width: geo.size.width, height: geo.size.height)
                                        .clipped()
                                @unknown default:
                                    fallbackGradient
                                        .frame(width: geo.size.width, height: geo.size.height)
                                        .clipped()
                                }
                            }
                        } else {
                            // Invalid URL string -> fallback gradient
                            fallbackGradient
                                .frame(width: geo.size.width, height: geo.size.height)
                                .clipped()
                        }
                    } else {
                        // Treat as asset name
                        Image(remoteURL)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                            .clipped()
                    }
                } else {
                    fallbackGradient
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                }
            }
        }
        .overlay {
            if showsBorder {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            }
        }
    }

    private var fallbackGradient: some View {
        let seed = deckId.stableHash64()
        let palette = Self.palettes[Int(seed % UInt64(Self.palettes.count))]
        let centerX = 0.3 + 0.4 * Double((seed >> 16) % 100) / 100.0
        let centerY = 0.32 + 0.38 * Double((seed >> 22) % 100) / 100.0

        return ZStack {
            RadialGradient(
                gradient: Gradient(colors: palette),
                center: UnitPoint(x: centerX, y: centerY),
                startRadius: 40,
                endRadius: 240
            )
            RadialGradient(
                gradient: Gradient(colors: [.black.opacity(0.11), .clear]),
                center: .center,
                startRadius: 90,
                endRadius: 210
            )
            LinearGradient(
                gradient: Gradient(colors: [Color.white.opacity(0.11), .clear]),
                startPoint: .top,
                endPoint: .bottom
            )
            LinearGradient(
                colors: [.clear, .black.opacity(0.07)],
                startPoint: .top,
                endPoint: .bottom
            )
            // Motif overlay (deterministic per deck)
            Group {
                let motifSeed = Int(seed >> 6)
                // Asymmetric motifs (no centered ring)
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Color.white.opacity(0.08 + 0.04 * Double((motifSeed % 3))))
                    .frame(width: 140 + CGFloat((motifSeed % 36)), height: 36 + CGFloat((motifSeed % 18)))
                    .blur(radius: 8)
                    .offset(x: CGFloat((motifSeed % 44) - 20), y: CGFloat(((motifSeed >> 3) % 30) - 12))
                    .rotationEffect(.degrees(Double((motifSeed % 120) - 60)))
                Capsule()
                    .fill(Color.black.opacity(0.06 + 0.04 * Double(((motifSeed >> 4) % 3))))
                    .frame(width: 60 + CGFloat((motifSeed % 22)), height: 18 + CGFloat((motifSeed % 11)))
                    .blur(radius: 5)
                    .offset(x: CGFloat(((motifSeed >> 5) % 40) - 20), y: CGFloat(((motifSeed >> 2) % 26) - 11))
                    .rotationEffect(.degrees(Double(((motifSeed >> 1) % 160) - 80)))
            }
        }
    }
}

// MARK: - TagChip (label, not a button)
struct TagChip: View {
    var title: String
    var systemImage: String? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var appear = false

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .glassEffect(.regular, in: .capsule)
        .overlay(
            Capsule(style: .continuous)
                .stroke(.white.opacity(0.18), lineWidth: 1)
        )
        .opacity(appear ? 1 : 0)
        .offset(y: appear ? 0 : 8)
        .onAppear {
            guard !reduceMotion else { appear = true; return }
            withAnimation(.easeOut(duration: 0.4)) {
                appear = true
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(title))
    }
}

// MARK: - System-style FilterChip
struct SystemFilterChip: View {
    var title: String
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundColor(isSelected ? Theme.accent : .secondary)
                .padding(.horizontal, 12)
                .frame(minHeight: 36)
                .background(
                    Capsule()
                        .fill(isSelected ? Theme.accent.opacity(0.12) : Color(.secondarySystemBackground))
                )
                .overlay(
                    Capsule()
                        .stroke(isSelected ? Theme.accent.opacity(0.38) : Color.clear, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - SecondaryGlassButton (compact, outlined)
struct SecondaryGlassButton: View {
    var title: String
    var systemImage: String
    var action: () -> Void

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @GestureState private var isPressed = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.footnote.weight(.semibold))
                Text(title)
                    .font(.footnote.weight(.semibold))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule(style: .continuous)
                    .fill(AnyShapeStyle(reduceTransparency ? Color(.secondarySystemBackground) : Theme.accentSupport))
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(Theme.accent.opacity(0.65), lineWidth: 1)
                    )
            )
            .opacity(isPressed ? 0.8 : 1)
            .scaleEffect(isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: isPressed)
        }
        .buttonStyle(.plain)
        .tint(Theme.accent)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .updating($isPressed) { _, state, _ in state = true }
        )
    }
}

// MARK: - GlassButton (primary CTA)
struct GlassButton: View {
    var title: String
    var systemImage: String? = nil
    var action: () -> Void

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @GestureState private var isPressed = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage { Image(systemName: systemImage).font(.callout.weight(.semibold)) }
                Text(title).font(.callout.weight(.semibold))
            }
            .foregroundStyle(.primary)
            .overlay(
                LinearGradient(
                    colors: [Color.white.opacity(0.04), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .blendMode(.screen)
            )
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                ZStack {
                    if reduceTransparency {
                        Capsule(style: .continuous)
                            .fill(Color(.secondarySystemBackground))
                            .overlay(
                                Capsule(style: .continuous)
                                    .stroke(Color.white.opacity(0.31), lineWidth: 1)
                            )
                            .overlay(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.28),
                                        .clear
                                    ],
                                    startPoint: .top,
                                    endPoint: .center
                                )
                                .blendMode(.screen)
                                .clipShape(Capsule())
                            )
                    } else {
                        Capsule(style: .continuous)
                            .glassEffect(.regular.interactive(), in: .capsule)
                            .overlay(
                                Capsule(style: .continuous)
                                    .stroke(Color.white.opacity(0.31), lineWidth: 1)
                            )
                            .overlay(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.28),
                                        .clear
                                    ],
                                    startPoint: .top,
                                    endPoint: .center
                                )
                                .blendMode(.screen)
                                .clipShape(Capsule())
                            )
                    }
                }
            )
            .opacity(isPressed ? 0.85 : 1)
            .scaleEffect(isPressed ? 0.98 : 1)
            .animation(.interactiveSpring(response: 0.22, dampingFraction: 0.95), value: isPressed)
        }
        .buttonStyle(.plain)
        .tint(.primary)
        .simultaneousGesture(DragGesture(minimumDistance: 0).updating($isPressed) { _, s, _ in s = true })
    }
}

struct GlassPressEffectStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .opacity(configuration.isPressed ? 0.96 : 1.0)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

struct GlassPlayButton: View {
    var tint: Color = Theme.accent
    var diameter: CGFloat = 48
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "play.fill")
                .font(.footnote.weight(.bold))
                .foregroundStyle(tint)
                .frame(width: diameter, height: diameter)
        }
        .buttonStyle(GlassPressEffectStyle())
        .glassEffect(.regular, in: .circle)
        .overlay(Circle().stroke(Color.white.opacity(0.16), lineWidth: 1))
        .overlay(
            Circle().stroke(Color.black.opacity(0.06), lineWidth: 1).blendMode(.multiply)
        )
        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
    }
}

// NOTE: For premium accent color, Theme.accent should provide a fallback (e.g., .purple) if the color asset is missing, to avoid runtime errors.
// Example (in Theme.swift or wherever Theme is defined):
// static let accent: Color = Color("AccentBrand", bundle: .main) ?? Color.purple
// static let accentSupport: Color = Color("AccentPeach", bundle: .main) ?? Color.orange

#Preview("TagChip + SecondaryGlassButton") {
    ZStack {
        Color.clear
            .liquidGradientBackground()
        VStack(spacing: 16) {
            TagChip(title: "Intimacy Warm-Up", systemImage: "heart")
            SecondaryGlassButton(title: "Try This Deck", systemImage: "arrow.right") {}
        }
        .padding()
    }
}

// MARK: - GroupedFormSection
struct GroupedFormSection<Content: View>: View {
    var header: String
    let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(header)
                .font(.headline)
                .padding(.bottom, 4)
            content()
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(.secondarySystemBackground))
                )
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Unified Card Surface
extension View {
    func cardSurface(radius: CGFloat) -> some View {
        self
            .glassEffect(.regular, in: .rect(cornerRadius: radius))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Color.white.opacity(0.22), lineWidth: 1)
            )
    }
}

// MARK: - DeckCardCellView (image-led, uniform height)
struct DeckCardCellView: View {
    let deck: DeckModel
    let vibe: VibeMode
    var badgeText: String? = nil
    var onQuickPlay: (() -> Void)? = nil
    
    private let corner = Theme.cornerRadiusCard
    private let imageHeight: CGFloat = 124

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                ZStack(alignment: .topLeading) {
                    DeckCoverView(deckId: deck.id, corner: corner, remoteURL: deck.cover, showsBorder: false)
                    if let badge = badgeText {
                        Text(badge)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.primary.opacity(0.92))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color.white.opacity(0.12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                                    )
                            )
                            .padding(8)
                    }
                }
                .frame(height: imageHeight)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedCorner(radius: corner, corners: [.topLeft, .topRight]))
                
                // Bottom content area
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(deck.gridTitle)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .compositingGroup()
                            .lineLimit(2)
                            .truncationMode(.tail)
                            .minimumScaleFactor(0.92)
                            .frame(height: 48)
                        Spacer(minLength: 6)
                    }
                    Text(deck.subtitle ?? deck.mood?.capitalized ?? deck.category ?? "")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.92)
                        .frame(height: 18)
                    
                    GlassEffectContainer(spacing: 8) {
                        HStack(spacing: 8) {
                            if let minutes = deck.defaultLengthMinutes {
                                TagChip(title: "\(minutes) min", systemImage: "clock")
                            }
                            TagChip(title: "2\u{00A0}players", systemImage: "person.2")
                            if let mood = deck.mood, !mood.isEmpty {
                                TagChip(title: mood.capitalized, systemImage: "sparkles")
                            }
                            Spacer()
                            Button(action: { onQuickPlay?() }) {
                                Image(systemName: "play.fill")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 28, height: 28)
                                    .background(LinearGradient(colors: [Theme.accent, Theme.accentSupport], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .clipShape(Circle())
                                    .shadow(color: Color.black.opacity(0.25), radius: 8, x: 0, y: 4)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(12)
            }
        }
        .cardSurface(radius: corner)
    }
}

// Rounded corner helper for top-only clipping
fileprivate struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

// MARK: - Pacing Indicator (shared)
struct PacingIndicatorView: View {
    let vibe: VibeMode
    var body: some View {
        HStack(alignment: .bottom, spacing: 3) {
            bar(height: 8)
            bar(height: 10)
            bar(height: 8)
            bar(height: 4)
        }
        .foregroundStyle(.secondary)
    }

    private func bar(height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 2, style: .continuous)
            .frame(width: 3, height: height)
    }
}

// MARK: - DeckPreviewSheet (glass)
struct DeckPreviewSheet: View {
    let deck: DeckModel
    let vibe: VibeMode
    var onClose: () -> Void
    var onStart: (() -> Void)?
    
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    
    var body: some View {
        ZStack {
            // Make the sheet feel glassy
            Color.clear
                .background(reduceTransparency ? Color(.secondarySystemBackground) : Color.clear)
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ZStack(alignment: .topTrailing) {
                        Group {
                            if let cover = deck.cover, cover.lowercased().hasPrefix("http"), let url = URL(string: cover) {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .scaledToFill()
                                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                                            .clipped()
                                    case .failure(_):
                                        DeckCoverView(deckId: deck.id, corner: Theme.cornerRadiusCard, showsBorder: false)
                                    case .empty:
                                        DeckCoverView(deckId: deck.id, corner: Theme.cornerRadiusCard, showsBorder: false).opacity(0.6)
                                    @unknown default:
                                        DeckCoverView(deckId: deck.id, corner: Theme.cornerRadiusCard, showsBorder: false)
                                    }
                                }
                            } else {
                                DeckCoverView(deckId: deck.id, corner: Theme.cornerRadiusCard, showsBorder: false)
                            }
                        }
                        .frame(height: 180)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous))
                        .overlay(
                            LinearGradient(colors: [Color.black.opacity(0.12), .clear], startPoint: .bottom, endPoint: .top)
                                .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous))
                        )
                        // Glass close button
                        Button(action: onClose) {
                            ZStack {
                                Circle()
                                    .fill(
                                        reduceTransparency ? AnyShapeStyle(Color(.secondarySystemBackground)) : AnyShapeStyle(Theme.cardSurface)
                                    )
                                    .overlay(Circle().stroke(.white.opacity(0.18), lineWidth: 1))
                                Image(systemName: "xmark").font(.caption.weight(.semibold))
                            }
                        }
                        .buttonStyle(.plain)
                        .tint(.primary)
                        .frame(width: 28, height: 28)
                        .padding(8)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(deck.title ?? "")
                                .font(.title3).bold()
                                .foregroundStyle(.primary)
                                .compositingGroup()
                                .lineLimit(2)
                            Spacer(minLength: 8)
                            // Removed deck.tag TagChip as per instructions
                        }
                        Text(deck.subtitle ?? "")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.92)
                            .padding(.top, -2)
                        
                        if let minutes = deck.defaultLengthMinutes {
                            Label("\(minutes) min", systemImage: "clock")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    GlassButton(title: "Start", systemImage: "play.fill") {
                        onStart?()
                    }
                }
                .padding()
                .glassCard(radius: Theme.cornerRadiusCard)
            }
        }
    }
}

