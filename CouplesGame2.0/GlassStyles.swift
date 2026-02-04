import SwiftUI

// MARK: - GlassSurface (card background)
struct GlassSurface: ViewModifier {
    var cornerRadius: CGFloat = 28

    func body(content: Content) -> some View {
        content
            .background(
                ZStack(alignment: .top) {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    LinearGradient(colors: [Color.white.opacity(0.16), .clear], startPoint: .top, endPoint: .center)
                        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Color.white.opacity(0.16), lineWidth: 1)
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .shadow(color: Color.black.opacity(0.11), radius: 16, x: 0, y: 9)
    }
}

extension View {
    func glassSurface(cornerRadius: CGFloat = 28) -> some View { modifier(GlassSurface(cornerRadius: cornerRadius)) }
}

// MARK: - GlassPill for chips and primary buttons
struct GlassChip: ViewModifier {
    var selected: Bool
    var height: CGFloat = 36

    func body(content: Content) -> some View {
        content
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .minimumScaleFactor(0.9)
            .frame(height: height)
            .padding(.horizontal, 12)
            .background(
                Capsule(style: .continuous)
                    .fill(selected ? AnyShapeStyle(.ultraThinMaterial) : AnyShapeStyle(.thinMaterial))
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(selected ? 0.16 : 0.12), lineWidth: 1)
            )
            .contentShape(Rectangle())
    }
}

extension View {
    func glassChip(selected: Bool, height: CGFloat = 36) -> some View { modifier(GlassChip(selected: selected, height: height)) }
}

struct GlassPrimaryPill: ViewModifier {
    var height: CGFloat = 44
    var tint: Color

    func body(content: Content) -> some View {
        content
            .frame(height: height)
            .padding(.horizontal, 14)
            .background(
                Capsule(style: .continuous)
                    .fill(tint)
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.18), lineWidth: 1)
            )
            .foregroundColor(.white)
            .contentShape(Rectangle())
    }
}

extension View {
    func glassPrimaryPill(height: CGFloat = 44, tint: Color) -> some View { modifier(GlassPrimaryPill(height: height, tint: tint)) }
}
// MARK: - Tonal Glass Button Style (premium primary CTA)
struct TonalGlassButtonStyle: ButtonStyle {
    var height: CGFloat = 44
    var tint: Color

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let labelColor: Color = .primary
        let base = Group {
            configuration.label
                .font(Theme.sectionFont)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .padding(.horizontal, 14)
                .contentShape(Rectangle())
        }
        .foregroundColor(labelColor)
        .tint(labelColor)
        .background(
            ZStack {
                Capsule(style: .continuous)
                    .fill(reduceTransparency ? AnyShapeStyle(tint.opacity(0.18)) : AnyShapeStyle(.thinMaterial))
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.22), tint.opacity(0.12), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                LinearGradient(colors: [Color.white.opacity(0.16), .clear], startPoint: .top, endPoint: .center)
                    .clipShape(Capsule(style: .continuous))
            }
        )
        .overlay(
            Capsule(style: .continuous)
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.10), radius: 15, x: 0, y: 7)
        .scaleEffect(pressed ? 0.985 : 1)
        .opacity(pressed ? 0.92 : 1)
        .animation(.easeOut(duration: 0.12), value: pressed)
        return base
    }
}

extension View {
    /// Apply the tonal glass primary CTA style to a button.
    func tonalGlassButton(height: CGFloat = 44, tint: Color) -> some View {
        self.buttonStyle(TonalGlassButtonStyle(height: height, tint: tint))
    }
}

