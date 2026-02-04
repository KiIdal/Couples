import SwiftUI

public struct DeckCoverMini: View {
    let seed: String
    var mode: String?
    var vibe: String?

    public init(seed: String, mode: String? = nil, vibe: String? = nil) {
        self.seed = seed
        self.mode = mode
        self.vibe = vibe
    }

    public var body: some View {
        let h = seed.stableHash64()
        // Curated palettes (soft, premium)
        let palettes: [[Color]] = [
            [Color(red:0.98,green:0.91,blue:0.84), Color(red:0.98,green:0.77,blue:0.67), Color(red:0.96,green:0.86,blue:0.92)],
            [Color(red:0.97,green:0.81,blue:0.81), Color(red:0.94,green:0.88,blue:0.95), Color(red:0.99,green:0.93,blue:0.90)],
            [Color(red:0.69,green:0.56,blue:0.67), Color(red:0.91,green:0.68,blue:0.77), Color(red:0.93,green:0.85,blue:0.90)],
            [Color(red:0.98,green:0.72,blue:0.62), Color(red:0.99,green:0.87,blue:0.70), Color(red:0.99,green:0.85,blue:0.85)],
            [Color(red:0.87,green:0.79,blue:0.89), Color(red:0.94,green:0.89,blue:0.92), Color(red:0.79,green:0.74,blue:0.72)],
            [Color(red:0.96,green:0.84,blue:0.85), Color(red:0.99,green:0.93,blue:0.90), Color(red:0.98,green:0.96,blue:0.91)]
        ]
        // Select a base palette and a subtle vibe overlay (no channel mixing for performance)
        let paletteIndex = Int(h % UInt64(palettes.count))
        let palette = palettes[paletteIndex]
        let vibeOverlay = BrandColors.vibeAccent(modeKey: mode, vibeKey: vibe)

        let cx = 0.22 + 0.56 * Double((h >> 12) % 100) / 100.0
        let cy = 0.22 + 0.56 * Double((h >> 18) % 100) / 100.0

        ZStack {
            // Gradient field
            RadialGradient(gradient: Gradient(colors: palette), center: UnitPoint(x: cx, y: cy), startRadius: 14, endRadius: 90)
            LinearGradient(colors: [vibeOverlay.opacity(0.22), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
            LinearGradient(colors: [.white.opacity(0.08), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
            LinearGradient(colors: [.clear, .black.opacity(0.06)], startPoint: .top, endPoint: .bottom)

            // Two subtle blurred, asymmetric shapes (no centered rings)
            let ms = Int(h >> 5)
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.10 + 0.06 * Double((ms % 3))))
                .frame(width: 24 + CGFloat((ms % 18)), height: 16 + CGFloat((ms % 10)))
                .blur(radius: 6)
                .offset(x: CGFloat((ms % 24) - 10), y: CGFloat(((ms >> 3) % 18) - 8))
                .rotationEffect(.degrees(Double((ms % 120) - 60)))
            Capsule(style: .continuous)
                .fill(Color.black.opacity(0.06 + 0.04 * Double(((ms >> 4) % 3))))
                .frame(width: 18 + CGFloat((ms % 12)), height: 10 + CGFloat((ms % 8)))
                .blur(radius: 4)
                .offset(x: CGFloat(((ms >> 5) % 22) - 11), y: CGFloat(((ms >> 2) % 16) - 7))
                .rotationEffect(.degrees(Double(((ms >> 1) % 140) - 70)))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
        .drawingGroup()
    }
}

