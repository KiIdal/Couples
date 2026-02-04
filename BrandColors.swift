import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Centralized brand color definitions and vibe mapping.
public enum BrandColors {
    /// Primary brand accent used for tints across the app (replaces system blue).
    public static let accent: Color = Theme.accent

    /// Optional mapping from Connect/Play vibes to accent tints used for overlays and subtle cues.
    /// Provide a low-saturation, brand-cohesive palette.
    public static func vibeAccent(modeKey: String?, vibeKey: String?) -> Color {
        let mode = (modeKey ?? "").lowercased()
        let vibe = (vibeKey ?? "").lowercased()
        if mode == "connect" {
            switch vibe {
            case "warm":      return Theme.accentSun
            case "balanced":  return Theme.accentPlum
            case "deep":      return Theme.accentTwilight
            default:            return Theme.accent
            }
        } else if mode == "play" {
            switch vibe {
            case "flirty":    return Theme.accentSupport
            case "bold":      return Theme.accentOrange
            case "spicy":     return Theme.accentChili
            default:            return Theme.accent
            }
        }
        return Theme.accent
    }
}

/// Utilities for color analysis.
public enum ColorMetrics {
    /// Approximate perceived luminance for a SwiftUI Color (0 = dark, 1 = light).
    public static func luminance(for color: Color) -> CGFloat {
        #if canImport(UIKit)
        let ui = UIColor(color)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        if ui.getRed(&r, green: &g, blue: &b, alpha: &a) {
            // sRGB luminance formula
            return 0.2126 * r + 0.7152 * g + 0.0722 * b
        }
        #endif
        return 0.8
    }

    /// Returns a readable label color for a background influenced by `tint`.
    public static func adaptiveLabelColor(for tint: Color) -> Color {
        let L = luminance(for: tint)
        // Prefer dark system label on lighter tints; fall back to white on dark tints.
        // Threshold tuned to 0.55 to avoid white-on-light issues with tonal buttons.
        return L > 0.55 ? Color.primary : Color.white
    }
}

