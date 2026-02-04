import SwiftUI

enum Motion {
    // Liquid, premium movement for large state changes (segmented, mode switch)
    static let mode = Animation.interactiveSpring(response: 0.28, dampingFraction: 0.88, blendDuration: 0.08)

    // Crisp, light movement for small toggles (chips)
    static let chip = Animation.snappy(duration: 0.18)

    // Button press feedback (tiny, confident)
    static let press = Animation.interactiveSpring(response: 0.22, dampingFraction: 0.95, blendDuration: 0.05)

    // Content transitions (subtle)
    static let content = Animation.easeInOut(duration: 0.22)

    // Progress bar fill
    static let progress = Animation.easeOut(duration: 0.35)
}
