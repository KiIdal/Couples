import SwiftUI

struct PreloadScreen: View {
    @EnvironmentObject var contentStore: ContentStore
    @State private var isReady = false
    private let appTitle = "MyApp"

    var body: some View {
        Group {
            if isReady {
                ContentView()
                    .environmentObject(contentStore)
            } else {
                ZStack {
                    Color.clear
                        .liquidGradientBackground()
                        .ignoresSafeArea()

                    GlassSplashCard {
                        VStack(spacing: 14) {
                            Text(appTitle)
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(.primary)
                                .accessibilityAddTraits(.isHeader)
                            Text("Preparing content…")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .accessibilityLabel("Preparing content")

                            GlassProgressRing(tint: Theme.accent)
                                .frame(width: 56, height: 56)
                                .padding(.top, 4)
                                .accessibilityLabel("Loading")
                        }
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 6)
                    }
                    .padding(24)
                }
            }
        }
        .task {
            await contentStore.preloadAll()
            await MainActor.run {
                isReady = true
            }
        }
    }
}

private struct GlassSplashCard<Content: View>: View {
    let content: () -> Content
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack(alignment: .top) {
            // Base glass material
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.ultraThinMaterial)

            // Inner highlight
            LinearGradient(
                colors: [Color.white.opacity(0.20), Color.white.opacity(0.06), .clear],
                startPoint: .top,
                endPoint: .center
            )
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            // Subtle specular sheen
            LinearGradient(
                colors: [Color.white.opacity(colorScheme == .dark ? 0.10 : 0.16), .clear],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .blendMode(.plusLighter)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            // Content
            VStack { content() }
                .padding(16)
        }
        .overlay(
            // Dual stroke for depth
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
                .blendMode(.multiply)
        )
        // Faux inner shadow using gradient mask
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(LinearGradient(
                    colors: [Color.black.opacity(0.10), Color.black.opacity(0.02), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                ), lineWidth: 1)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .opacity(0.6)
        )
        .shadow(color: Color.black.opacity(0.14), radius: 18, x: 0, y: 10)
    }
}

private struct GlassProgressRing: View {
    var tint: Color
    @State private var animate = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.12), lineWidth: 6)
            AngularGradient(
                gradient: Gradient(colors: [tint, tint.opacity(0.65), tint.opacity(0.35), .clear]),
                center: .center
            )
            .mask(
                Circle().trim(from: 0.08, to: 0.92)
                    .stroke(style: StrokeStyle(lineWidth: 6, lineCap: .round))
            )
            .rotationEffect(.degrees(animate ? 360 : 0))
            .animation(.linear(duration: 1.6).repeatForever(autoreverses: false), value: animate)

            // Specular highlight
            Circle()
                .stroke(LinearGradient(colors: [Color.white.opacity(0.35), .clear], startPoint: .top, endPoint: .bottom), lineWidth: 1)
                .blur(radius: 0.3)
        }
        .onAppear { animate = true }
    }
}

#Preview {
    PreloadScreen()
        .environmentObject(ContentStore())
}
