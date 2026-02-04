import SwiftUI

struct GamesTabView: View {
    enum Game: Identifiable { case ticTacToe, sipAndSpark
        var id: String { switch self { case .ticTacToe: return "tic"; case .sipAndSpark: return "sip" } }
        var title: String {
            switch self { case .ticTacToe: return "Tic‑Tac‑Toe"; case .sipAndSpark: return "Sip & Spark" }
        }
        var subtitle: String {
            switch self {
            case .ticTacToe: return "Classic quick rounds for two."
            case .sipAndSpark: return "Light prompts; drinks optional."
            }
        }
        var icon: String {
            switch self {
            case .ticTacToe: return "grid"
            case .sipAndSpark: return "sparkles"
            }
        }
        var tint: Color {
            switch self {
            case .ticTacToe: return Theme.accentPlum
            case .sipAndSpark: return Theme.accentSupport
            }
        }
        var meta: [ChipModel] {
            switch self {
            case .ticTacToe:
                return [
                    ChipModel(id: "m1", label: "2 players", systemImage: "person.2"),
                    ChipModel(id: "m2", label: "5–10 min", systemImage: "clock")
                ]
            case .sipAndSpark:
                return [
                    ChipModel(id: "m1", label: "Party‑friendly", systemImage: "person.3"),
                    ChipModel(id: "m2", label: "Drinks optional", systemImage: "cup.and.saucer")
                ]
            }
        }
    }

    @State private var showingIntroFor: Game? = nil
    @State private var showingPlayFor: Game? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                VStack(spacing: 14) {
                    gameCard(.ticTacToe)
                    gameCard(.sipAndSpark)
                    comingNextCard
                }
                .padding(.horizontal, Theme.screenMargin)
                .padding(.bottom, Theme.verticalSpacing24)
            }
            .padding(.top, Theme.verticalSpacing16)
        }
        .scrollIndicators(.hidden)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .liquidGradientBackground()
        .fullScreenCover(item: $showingIntroFor) { game in
            GameIntroSheet(game: game, onStart: {
                showingIntroFor = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    showingPlayFor = game
                }
            })
        }
        .fullScreenCover(item: $showingPlayFor) { game in
            MinimalGamePlayPlaceholder(game: game) { showingPlayFor = nil }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.verticalSpacing8) {
            Text("Games")
                .font(Theme.titleFont)
                .foregroundColor(.primary)
            Text("Quick, playful mini‑games.")
                .font(Theme.secondaryFont)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, Theme.screenMargin)
        .padding(.top, Theme.verticalSpacing8)
    }

    @ViewBuilder
    private func gameCard(_ game: Game) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(game.tint.opacity(0.22))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.16), lineWidth: 1))
                        .frame(width: 48, height: 48)
                    Image(systemName: game.icon)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(game.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Text(game.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
            }
            ChipsRow(chips: game.meta, height: 28)
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showingIntroFor = game
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill").font(.callout.weight(.semibold))
                    Text("Start").font(Theme.sectionFont)
                }
                .foregroundStyle(.primary)
            }
            .tonalGlassButton(height: 44, tint: game.tint)
        }
        .padding(16)
        .glassSurface(cornerRadius: Theme.cornerRadiusCard)
    }

    private var comingNextCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Coming next")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer()
            }
            VStack(alignment: .leading, spacing: 8) {
                Label("Truth or Dare (consent‑first)", systemImage: "checkmark.seal")
                Label("Charades Remix", systemImage: "person.wave.2")
                Label("Would You Rather?", systemImage: "questionmark.circle")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding(16)
        .glassSurface(cornerRadius: Theme.cornerRadiusCard)
    }
}

// MARK: - Intro Sheet
private struct GameIntroSheet: View, Identifiable {
    let id = UUID()
    let game: GamesTabView.Game
    var onStart: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var timerOn: Bool = false

    var body: some View {
        ZStack {
            Color.clear.liquidGradientBackground()
            VStack(spacing: 16) {
                VStack(spacing: 6) {
                    Text(game.title)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(game.subtitle)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(rules, id: \.self) { rule in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(game.tint).font(.footnote)
                            Text(rule).font(.body).foregroundStyle(.primary)
                        }
                    }
                }
                .padding(16)
                .glassSurface(cornerRadius: 20)

                settingsView

                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    onStart()
                } label: {
                    HStack { Spacer(); Text("Start").font(Theme.sectionFont); Spacer() }
                        .foregroundStyle(.primary)
                }
                .tonalGlassButton(height: 48, tint: game.tint)

                Button("Close") { dismiss() }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)

                Spacer(minLength: 4)
            }
            .padding(.horizontal, Theme.screenMargin)
            .padding(.top, 18)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private var rules: [String] {
        switch game {
        case .ticTacToe:
            return [
                "Take turns placing X and O.",
                "First to 3 in a row wins.",
                "Best of 3 rounds."
            ]
        case .sipAndSpark:
            return [
                "Sip is optional—water works too.",
                "Follow the prompt; take a sip if you laugh.",
                "Always respect boundaries."
            ]
        }
    }

    @ViewBuilder
    private var settingsView: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Settings").font(.headline)
            Toggle(isOn: $timerOn) {
                Label("Timer", systemImage: timerOn ? "timer" : "timer")
            }
            .tint(game.tint)
        }
        .padding(16)
        .glassSurface(cornerRadius: 16)
    }
}

// MARK: - Minimal Placeholder for gameplay
private struct MinimalGamePlayPlaceholder: View, Identifiable {
    let id = UUID()
    let game: GamesTabView.Game
    var onClose: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.clear.liquidGradientBackground()
            VStack(spacing: 16) {
                Text("Starting \(game.title)")
                    .font(.title.weight(.semibold))
                Text("Gameplay coming soon.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                Button("Close") { dismiss(); onClose() }
                    .font(.headline)
                    .padding(.top, 6)
            }
            .padding()
        }
    }
}

#Preview {
    GamesTabView()
}
