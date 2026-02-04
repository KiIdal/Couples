import SwiftUI

fileprivate struct LiquidGradientBackgroundModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("vibeMode") private var vibeRaw: String = "connect"
    private var isPlayVibe: Bool { vibeRaw == "play" }

    func body(content: Content) -> some View {
        content
            .background(backgroundView)
    }

    // MARK: - Background Composition (Clean)
    private var backgroundView: some View {
        ZStack {
            // Clean, bright linear gradient sweep
            LinearGradient(
                colors: cleanBaseColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Color.white.opacity(isPlayVibe ? (colorScheme == .dark ? 0.08 : 0.14) : (colorScheme == .dark ? 0.06 : 0.12))
            
            LinearGradient(
                colors: [Color.white.opacity(colorScheme == .dark ? 0.02 : 0.06), Color.black.opacity(colorScheme == .dark ? 0.06 : 0.03)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            if isPlayVibe {
                LinearGradient(
                    colors: [Color.black.opacity(0.12), Color.purple.opacity(0.08)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }

            // Warm ambient glow (top-left)
            RadialGradient(
                gradient: Gradient(colors: warmGlowColors),
                center: .topLeading,
                startRadius: 0,
                endRadius: 900
            )
            .opacity(isPlayVibe ? 0.32 : 0.28)

            // Very subtle cool counter-glow (bottom-right)
            RadialGradient(
                gradient: Gradient(colors: coolCounterGlowColors),
                center: .bottomTrailing,
                startRadius: 0,
                endRadius: 900
            )
            .opacity(isPlayVibe ? 0.10 : 0.08)

            // Gentle vignette for focus
            vignette

            // Minimal grain to fight banding
            grainOverlay

            Color.white.opacity(0.05)
        }
        .padding(-2)
        .blur(radius: 8, opaque: false)
        .ignoresSafeArea()
    }

    // MARK: - Vignette (lighter)
    private var vignette: some View {
        RadialGradient(
            gradient: Gradient(colors: [Color.black.opacity(0.0), Color.black.opacity(isPlayVibe ? (colorScheme == .dark ? 0.24 : 0.14) : (colorScheme == .dark ? 0.18 : 0.08))]),
            center: .center,
            startRadius: 0,
            endRadius: 900
        )
        .blendMode(.multiply)
        .allowsHitTesting(false)
    }

    // MARK: - Grain Overlay (reduced)
    private var grainOverlay: some View {
        ZStack {
            LinearGradient(colors: [grainLight, grainDark], startPoint: .topLeading, endPoint: .bottomTrailing)
                .opacity(0.02)
            LinearGradient(colors: [grainDark, grainLight], startPoint: .bottomLeading, endPoint: .topTrailing)
                .opacity(0.015)
        }
        .blendMode(.overlay)
        .allowsHitTesting(false)
    }

    private var grainLight: Color { Color.white.opacity(colorScheme == .dark ? 0.015 : 0.03) }
    private var grainDark: Color { Color.black.opacity(colorScheme == .dark ? 0.04 : 0.02) }

    // MARK: - Clean Palette (switch for Play vibe)
    private var cleanBaseColors: [Color] {
        if isPlayVibe {
            let berry = Color(hue: 0.92, saturation: 0.38, brightness: colorScheme == .dark ? 0.42 : 0.90)
            let rose  = Color(hue: 0.98, saturation: 0.39, brightness: colorScheme == .dark ? 0.44 : 0.94)
            let plum  = Color(hue: 0.79, saturation: 0.36, brightness: colorScheme == .dark ? 0.40 : 0.90)
            let twilight = Color(hue: 0.72, saturation: 0.30, brightness: colorScheme == .dark ? 0.38 : 0.92)
            return [berry, rose, plum, twilight]
        } else {
            let rose = Color(hue: 0.97, saturation: 0.39, brightness: colorScheme == .dark ? 0.44 : 0.96)
            let peach = Color(hue: 0.07, saturation: 0.49, brightness: colorScheme == .dark ? 0.43 : 0.96)
            let lilac = Color(hue: 0.78, saturation: 0.27, brightness: colorScheme == .dark ? 0.41 : 0.95)
            let sky = Color(hue: 0.56, saturation: 0.43, brightness: colorScheme == .dark ? 0.39 : 0.96)
            return [rose, peach, lilac, sky]
        }
    }

    private var warmGlowColors: [Color] {
        let warmCore = Color(hue: 0.03, saturation: 0.55, brightness: colorScheme == .dark ? 0.46 : 1.0)
        let warmEdge = Color(hue: 0.03, saturation: 0.18, brightness: colorScheme == .dark ? 0.12 : 0.70).opacity(0.0)
        return [warmCore, warmEdge]
    }

    private var coolCounterGlowColors: [Color] {
        let coolCore = Color(hue: 0.78, saturation: 0.28, brightness: colorScheme == .dark ? 0.30 : 0.95)
        let coolEdge = Color(hue: 0.78, saturation: 0.12, brightness: colorScheme == .dark ? 0.16 : 0.80).opacity(0.0)
        return [coolCore, coolEdge]
    }
}

extension View {
    func liquidGradientBackground() -> some View {
        modifier(LiquidGradientBackgroundModifier())
    }
}

// MARK: - Mode-aware Liquid Gradient Background
private struct ModeLiquidGradientBackgroundModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let mode: Mode
    private var isPlayVibe: Bool { mode == .play }

    func body(content: Content) -> some View {
        content
            .background(backgroundView)
    }

    private var backgroundView: some View {
        ZStack {
            LinearGradient(
                colors: cleanBaseColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Color.white.opacity(isPlayVibe ? (colorScheme == .dark ? 0.08 : 0.14) : (colorScheme == .dark ? 0.06 : 0.12))
            LinearGradient(
                colors: [Color.white.opacity(colorScheme == .dark ? 0.02 : 0.06), Color.black.opacity(colorScheme == .dark ? 0.06 : 0.03)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            if isPlayVibe {
                LinearGradient(
                    colors: [Color.black.opacity(0.12), Color.purple.opacity(0.08)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            RadialGradient(
                gradient: Gradient(colors: warmGlowColors),
                center: .topLeading,
                startRadius: 0,
                endRadius: 900
            )
            .opacity(isPlayVibe ? 0.32 : 0.28)
            RadialGradient(
                gradient: Gradient(colors: coolCounterGlowColors),
                center: .bottomTrailing,
                startRadius: 0,
                endRadius: 900
            )
            .opacity(isPlayVibe ? 0.10 : 0.08)
            vignette
            grainOverlay
            Color.white.opacity(0.05)
        }
        .padding(-2)
        .blur(radius: 8, opaque: false)
        .ignoresSafeArea()
    }

    private var vignette: some View {
        RadialGradient(
            gradient: Gradient(colors: [Color.black.opacity(0.0), Color.black.opacity(isPlayVibe ? (colorScheme == .dark ? 0.24 : 0.14) : (colorScheme == .dark ? 0.18 : 0.08))]),
            center: .center,
            startRadius: 0,
            endRadius: 900
        )
        .blendMode(.multiply)
        .allowsHitTesting(false)
    }

    private var grainOverlay: some View {
        ZStack {
            LinearGradient(colors: [grainLight, grainDark], startPoint: .topLeading, endPoint: .bottomTrailing)
                .opacity(0.02)
            LinearGradient(colors: [grainDark, grainLight], startPoint: .bottomLeading, endPoint: .topTrailing)
                .opacity(0.015)
        }
        .blendMode(.overlay)
        .allowsHitTesting(false)
    }

    private var grainLight: Color { Color.white.opacity(colorScheme == .dark ? 0.015 : 0.03) }
    private var grainDark: Color { Color.black.opacity(colorScheme == .dark ? 0.04 : 0.02) }

    private var cleanBaseColors: [Color] {
        if isPlayVibe {
            let berry = Color(hue: 0.92, saturation: 0.38, brightness: colorScheme == .dark ? 0.42 : 0.90)
            let rose  = Color(hue: 0.98, saturation: 0.39, brightness: colorScheme == .dark ? 0.44 : 0.94)
            let plum  = Color(hue: 0.79, saturation: 0.36, brightness: colorScheme == .dark ? 0.40 : 0.90)
            let twilight = Color(hue: 0.72, saturation: 0.30, brightness: colorScheme == .dark ? 0.38 : 0.92)
            return [berry, rose, plum, twilight]
        } else {
            let rose = Color(hue: 0.97, saturation: 0.39, brightness: colorScheme == .dark ? 0.44 : 0.96)
            let peach = Color(hue: 0.07, saturation: 0.49, brightness: colorScheme == .dark ? 0.43 : 0.96)
            let lilac = Color(hue: 0.78, saturation: 0.27, brightness: colorScheme == .dark ? 0.41 : 0.95)
            let sky = Color(hue: 0.56, saturation: 0.43, brightness: colorScheme == .dark ? 0.39 : 0.96)
            return [rose, peach, lilac, sky]
        }
    }

    private var warmGlowColors: [Color] {
        let warmCore = Color(hue: 0.03, saturation: 0.55, brightness: colorScheme == .dark ? 0.46 : 1.0)
        let warmEdge = Color(hue: 0.03, saturation: 0.18, brightness: colorScheme == .dark ? 0.12 : 0.70).opacity(0.0)
        return [warmCore, warmEdge]
    }

    private var coolCounterGlowColors: [Color] {
        let coolCore = Color(hue: 0.78, saturation: 0.28, brightness: colorScheme == .dark ? 0.30 : 0.95)
        let coolEdge = Color(hue: 0.78, saturation: 0.12, brightness: colorScheme == .dark ? 0.16 : 0.80).opacity(0.0)
        return [coolCore, coolEdge]
    }
}

extension View {
    func liquidGradientBackground(mode: Mode) -> some View {
        modifier(ModeLiquidGradientBackgroundModifier(mode: mode))
    }
}

