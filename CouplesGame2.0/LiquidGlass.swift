import SwiftUI

// MARK: - Liquid Glass Design System (iOS 26)

enum LiquidGlassKind {
    case card
    case chip
    case segmented
    case button
}

struct LiquidGlassSurface: ViewModifier {
    let kind: LiquidGlassKind
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            switch kind {

            case .chip:
                content
                    .glassEffect(.regular, in: .capsule)
                    .overlay {
                        Capsule()
                            .strokeBorder(.white.opacity(strokeOpacity), lineWidth: 1)
                    }

            case .segmented:
                content
                    .glassEffect(.regular, in: .capsule)
                    .overlay {
                        Capsule()
                            .strokeBorder(.white.opacity(strokeOpacity), lineWidth: 1)
                    }

            case .button:
                // Buttons should be capsules to avoid subtle shape mismatch vs. CTA layout.
                content
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .overlay {
                        Capsule()
                            .strokeBorder(.white.opacity(strokeOpacity), lineWidth: 1)
                    }

            case .card:
                content
                    .glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(.white.opacity(strokeOpacity), lineWidth: 1)
                    }
            }

        } else {
            // Fallback for older iOS versions
            switch kind {
            case .chip, .segmented, .button:
                content
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(
                        Capsule().strokeBorder(.white.opacity(0.18), lineWidth: 1)
                    )
            case .card:
                content
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(.white.opacity(0.18), lineWidth: 1)
                    )
            }
        }
    }

    private var strokeOpacity: CGFloat {
        // Calibrated to your current “clean premium” state.
        switch kind {
        case .card: return 0.18
        case .chip: return 0.16
        case .segmented: return 0.14
        case .button: return 0.22
        }
    }
}

extension View {
    func liquidGlass(_ kind: LiquidGlassKind, radius: CGFloat = 999) -> some View {
        self.modifier(LiquidGlassSurface(kind: kind, cornerRadius: radius))
    }
}

// MARK: - Glass CTA Buttons

struct PrimaryGlassCTA: ButtonStyle {
    var height: CGFloat = 56
    var tint: Color = .white   // pass Theme accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 20, weight: .semibold, design: .rounded))
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .contentShape(Capsule())
            .background {
                Capsule()
                    .glassEffect(.regular.interactive(), in: .capsule)
                    // subtle tint wash (prevents grey)
                    .overlay(
                        Capsule()
                            .fill(tint.opacity(0.12))
                            .blendMode(.plusLighter)
                    )
                    // crisp edge
                    .overlay(
                        Capsule()
                            .strokeBorder(.white.opacity(0.24), lineWidth: 1)
                    )
                    // top sheen
                    .overlay(
                        LinearGradient(
                            colors: [Color.white.opacity(0.30), .clear],
                            startPoint: .top,
                            endPoint: .center
                        )
                        .blendMode(.screen)
                        .clipShape(Capsule())
                    )
            }
            .opacity(configuration.isPressed ? 0.96 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.interactiveSpring(response: 0.22, dampingFraction: 0.95), value: configuration.isPressed)
    }
}

struct SecondaryGlassCTA: ButtonStyle {
    var height: CGFloat = 56
    var tint: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 18, weight: .semibold, design: .rounded))
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .contentShape(Capsule())
            .background {
                Capsule()
                    .glassEffect(.regular, in: .capsule)
                    // smaller tint wash (still avoids grey)
                    .overlay(
                        Capsule()
                            .fill(tint.opacity(0.07))
                            .blendMode(.plusLighter)
                    )
                    .overlay(
                        Capsule()
                            .strokeBorder(.white.opacity(0.16), lineWidth: 1)
                    )
            }
            .opacity(configuration.isPressed ? 0.96 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.interactiveSpring(response: 0.22, dampingFraction: 0.95), value: configuration.isPressed)
    }
}


// MARK: - Convenience helpers (optional)

extension View {

    // Uniquely named helper to avoid collisions with similarly named helpers elsewhere
    func glassCardRadius(_ radius: CGFloat) -> some View {
        self.liquidGlass(.card, radius: radius)
    }

    func glassChip() -> some View {
        self.liquidGlass(.chip, radius: 999)
    }

    func glassSegmented() -> some View {
        self.liquidGlass(.segmented, radius: 999)
    }
}

