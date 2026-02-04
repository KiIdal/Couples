import SwiftUI

struct ResumeSheetView: View {
    let deck: DeckModel?
    let accent: Color
    var onStartOver: () -> Void
    var onResume: () -> Void
    var onClose: () -> Void

    init(
        deck: DeckModel?,
        accent: Color,
        onStartOver: @escaping () -> Void,
        onResume: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        self.deck = deck
        self.accent = accent
        self.onStartOver = onStartOver
        self.onResume = onResume
        self.onClose = onClose
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ThemedSheetContainer {
                VStack(spacing: 14) {
                    Text("Resume deck?")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("You can continue where you left off or start a new round.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.bottom, 4)

                    PrimaryPillButton(gradient: LinearGradient(colors: [accent, accent.opacity(0.6)], startPoint: .leading, endPoint: .trailing), action: onResume) {
                        Text("Resume")
                            .font(.headline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    SecondaryPillButton(action: onStartOver) {
                        Text("Start over")
                            .font(.headline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                }
            }

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .glassEffect(.regular, in: .circle)
            .overlay(Circle().stroke(Color.white.opacity(0.16), lineWidth: 1))
            .overlay(Circle().stroke(Color.black.opacity(0.06), lineWidth: 1).blendMode(.multiply))
            .padding(8)
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: 520)
    }
}

struct ThemedSheetContainer<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color.white.opacity(0.25))
                .frame(width: 36, height: 5)
                .padding(.top, 10)
                .padding(.bottom, 6)
            content
                .padding(16)
        }
        .glassEffect(.regular, in: .rect(cornerRadius: 28))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1).blendMode(.multiply)
        )
        .padding(.horizontal, 16)
    }
}

struct PrimaryPillButton<Label: View>: View {
    var gradient: LinearGradient? = nil
    let action: () -> Void
    let label: () -> Label

    init(gradient: LinearGradient? = nil, action: @escaping () -> Void, @ViewBuilder label: @escaping () -> Label) {
        self.gradient = gradient
        self.action = action
        self.label = label
    }

    var body: some View {
        Button(action: action, label: {
            label()
                .foregroundColor(.white)
                .padding(.vertical, 12)
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill((gradient.map { AnyShapeStyle($0) } ?? AnyShapeStyle(Color.accentColor)))
                )
        })
        .buttonStyle(PressEffectButtonStyle())
    }
}

struct SecondaryPillButton<Label: View>: View {
    let action: () -> Void
    let label: () -> Label

    init(action: @escaping () -> Void, @ViewBuilder label: @escaping () -> Label) {
        self.action = action
        self.label = label
    }

    var body: some View {
        Button(action: action, label: {
            label()
                .foregroundColor(.primary)
                .padding(.vertical, 12)
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.primary.opacity(0.2), lineWidth: 1.5)
                )
        })
        .buttonStyle(PressEffectButtonStyle())
    }
}

fileprivate struct PressEffectButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}
