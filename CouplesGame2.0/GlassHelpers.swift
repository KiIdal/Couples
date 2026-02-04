import SwiftUI

// MARK: - Glass Helpers

private struct GlassCardBackgroundModifier: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let radius: CGFloat

    func body(content: Content) -> some View {
        Group {
            if reduceTransparency {
                content
                    .background(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .fill(Color(.secondarySystemBackground))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    )
            } else {
                content
                    .glassEffect(.regular, in: .rect(cornerRadius: radius))
            }
        }
    }
}

public extension View {
    /// Apply a consistent glass card surface with accessibility fallback.
    func glassCard(radius: CGFloat) -> some View { modifier(GlassCardBackgroundModifier(radius: radius)) }
}
