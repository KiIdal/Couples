import SwiftUI
import AVFoundation
import UIKit

// MARK: - DeckTheme

struct DeckTheme {
    let background: [Color]
    let accent: Color
    
    var accentGradient: LinearGradient {
        LinearGradient(
            colors: [accent, accent.opacity(0.6)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static func forDeck(_ deck: DeckModel) -> DeckTheme {
        // Resolve mode from deck.vibe ("connect" or "play")
        let mode = deck.vibe?.lowercased() ?? ""
        let mood = deck.mood?.lowercased() ?? ""

        // Accent by mode + mood
        let accent: Color = {
            if mode == VibeMode.connect.rawValue {
                switch mood {
                case "warm": return Theme.accentSun
                case "balanced": return Theme.accentPlum
                case "deep": return Theme.accentTwilight
                default: return Theme.accent
                }
            } else if mode == VibeMode.play.rawValue {
                switch mood {
                case "flirty": return Theme.accentSupport
                case "bold": return Theme.accentOrange
                case "spicy": return Theme.accentChili
                default: return Theme.accent
                }
            } else {
                return Theme.accent
            }
        }()

        // Richer background palettes per mood with 3-color blends
        let baseDark = Color.black
        let background: [Color] = {
            if mode == VibeMode.connect.rawValue {
                switch mood {
                case "warm":
                    return [Theme.accentSun.opacity(0.85), Color(red:0.98,green:0.74,blue:0.52).opacity(0.55), baseDark]
                case "balanced":
                    return [Theme.accentPlum.opacity(0.85), Color(red:0.74,green:0.62,blue:0.86).opacity(0.50), baseDark]
                case "deep":
                    return [Theme.accentTwilight.opacity(0.88), Color(red:0.44,green:0.52,blue:0.90).opacity(0.50), baseDark]
                default:
                    return [accent.opacity(0.85), accent.opacity(0.45), baseDark]
                }
            } else {
                switch mood {
                case "flirty":
                    return [Theme.accentSupport.opacity(0.85), Color(red:1.00,green:0.74,blue:0.68).opacity(0.55), baseDark]
                case "bold":
                    return [Theme.accentOrange.opacity(0.88), Color(red:1.00,green:0.82,blue:0.54).opacity(0.55), baseDark]
                case "spicy":
                    return [Theme.accentChili.opacity(0.90), Color(red:0.98,green:0.54,blue:0.52).opacity(0.52), baseDark]
                default:
                    return [accent.opacity(0.85), accent.opacity(0.45), baseDark]
                }
            }
        }()

        return DeckTheme(background: background, accent: accent)
    }
}

// MARK: - SoundPlayer

private final class SoundPlayer: NSObject {
    static let shared = SoundPlayer()
    private var tapPlayer: AVAudioPlayer?
    private var advancePlayer: AVAudioPlayer?

    private func loadPlayer(named name: String, ext: String = "caf") -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else { return nil }
        return try? AVAudioPlayer(contentsOf: url)
    }

    func playTap() {
        if tapPlayer == nil { tapPlayer = loadPlayer(named: "ui-tap") }
        tapPlayer?.prepareToPlay()
        tapPlayer?.play()
    }

    func playAdvance() {
        if advancePlayer == nil { advancePlayer = loadPlayer(named: "ui-advance") }
        advancePlayer?.prepareToPlay()
        advancePlayer?.play()
    }
}

// MARK: - GamePlayView

struct GamePlayView: View {
    let deck: DeckModel
    let players: [Player]
    let cards: [CardModel]
    let launchedFromDecks: Bool
    var onProgress: ((Int) -> Void)? = nil
    var onCompleted: (() -> Void)? = nil
    var onQuit: (() -> Void)? = nil

    @State private var topIndex: Int = 0
    @State private var showQuitConfirm: Bool = false
    @State private var showTurnPulse: Bool = false
    @State private var isFinished: Bool = false
    @State private var showEditPromptSheet: Bool = false
    @State private var editedPromptText: String = ""
    @State private var advanceTick: Int = 0
    @State private var shareItem: String? = nil
    @State private var wrappedShareItem: SharePayload? = nil
    // Removed: @State private var showDecks: Bool = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("soundEffectsEnabled") private var soundOn: Bool = false

    private let theme: DeckTheme
    private var progress: Double {
        Double(min(topIndex + 1, max(cards.count, 1))) / Double(max(cards.count, 1))
    }
    private var currentPlayer: Player? {
        guard !players.isEmpty, topIndex < cards.count else { return nil }
        if players.count == 1, players[0].name == "You" {
            return players[0]
        }
        return players[topIndex % players.count]
    }

    init(
        deck: DeckModel,
        players: [Player],
        cards: [CardModel],
        onProgress: ((Int) -> Void)? = nil,
        onCompleted: (() -> Void)? = nil,
        onQuit: (() -> Void)? = nil,
        initialTopIndex: Int = 0,
        launchedFromDecks: Bool = false
    ) {
        self.deck = deck
        self.players = players
        self.cards = cards
        self.onProgress = onProgress
        self.onCompleted = onCompleted
        self.onQuit = onQuit
        self.theme = DeckTheme.forDeck(deck)
        _topIndex = State(initialValue: initialTopIndex)
        self.launchedFromDecks = launchedFromDecks
    }

    public var body: some View {
        ZStack {
            backgroundView

            VStack(spacing: 12) {
                // Header
                header
                    .padding(.horizontal, Theme.screenMargin)

                // Progress line
                progressBar
                    .padding(.horizontal, Theme.screenMargin)

                Spacer(minLength: 8)

                // Card stack area
                CardStackView(
                    cards: cards,
                    topIndex: $topIndex,
                    accent: theme.accent,
                    reduceMotion: reduceMotion,
                    advanceTrigger: $advanceTick,
                    onCompleted: {
                        isFinished = true
                        onCompleted?()
                    },
                    onAdvanced: {
                        if soundOn { SoundPlayer.shared.playAdvance() }
                        onProgress?(topIndex)
                    }
                )
                .accessibilityElement(children: .contain)
                .accessibilityAddTraits(.isSummaryElement)
                .padding(.horizontal, Theme.screenMargin)
                .padding(.top, 6)

                Spacer(minLength: 0)

                // Bottom controls
                bottomBar
                    .padding(.horizontal, Theme.screenMargin)
                    .safeAreaPadding(.bottom, 14)
            }
            .padding(.top, 8)
        }
        .onChange(of: topIndex) { _, _ in
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            if soundOn { SoundPlayer.shared.playTap() }
        }
        .sheet(isPresented: $showEditPromptSheet) { editPromptSheet }
        .overlay { completionOverlay }
        .overlay { quitOverlay }
        .onChange(of: shareItem) { _, newValue in
            if let v = newValue { wrappedShareItem = SharePayload(content: v) }
        }
        .sheet(item: $wrappedShareItem) { payload in
            ActivityView(activityItems: [payload.content])
        }
        .animation(.easeInOut(duration: 0.25), value: isFinished)
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: - Extracted subviews to reduce type-checking complexity

    private var backgroundView: some View {
        Color.clear
            .liquidGradientBackground()
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.35), value: topIndex)
            .animation(.easeInOut(duration: 0.35), value: deck.id)
    }

    private var header: some View {
        HStack(spacing: 12) {
            GlassIconButton(systemName: "xmark") {
                withAnimation(.easeInOut) { showQuitConfirm = true }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }

            Spacer()

            Text(deck.title ?? deck.gridTitle)
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer()

            Text("\(min(topIndex + 1, max(cards.count, 1))) / \(max(cards.count, 1))")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    Capsule().fill(.ultraThinMaterial)
                )
                .overlay(
                    Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1)
                )
        }
    }

    private var progressBar: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.16))
                Capsule()
                    .fill(Color.white.opacity(0.55))
                    .frame(width: max(10, w * progress))
                    .animation(.easeOut(duration: 0.3), value: progress)
            }
        }
        .frame(height: 4)
    }

    private var bottomBar: some View {
        HStack(spacing: 12) {
            // Secondary glass CTA — Quit
            GlassButton(title: "Quit", systemImage: "xmark.circle") {
                withAnimation(.easeInOut) { showQuitConfirm = true }
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            }
            .frame(maxWidth: .infinity)

            // Primary glass CTA — Next/Finish
            Button(action: { triggerAdvanceAnimation() }) {
                HStack(spacing: 10) {
                    Text(topIndex >= cards.count - 1 ? "Finish" : "Next")
                        .font(.headline.weight(.semibold))
                    Image(systemName: topIndex >= cards.count - 1 ? "checkmark" : "arrow.right")
                        .font(.headline.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryGlassCTA())
            .disabled(isFinished)
            .opacity(isFinished ? 0.5 : 1)
        }
    }

    private var completionOverlay: some View {
        Group {
            if isFinished {
                GameCompleteModal(
                    deckName: deck.title ?? deck.gridTitle,
                    accent: theme.accent,
                    onPlayAgain: {
                        withAnimation(.easeInOut) {
                            isFinished = false
                            topIndex = 0
                        }
                    },
                    onTryAnother: {
                        withAnimation(.easeInOut) { isFinished = false }
                        // End the current game session and dismiss this view
                        onQuit?()
                        dismiss()
                        // Ask the host to navigate to DecksView (consistent with app navigation)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            NotificationCenter.default.post(name: Notification.Name("ShowDecks"), object: nil)
                        }
                    },
                    onFavorite: {
                        // Notify host to favorite this deck; avoid compile-time dependency
                        NotificationCenter.default.post(
                            name: Notification.Name("FavoriteDeck"),
                            object: nil,
                            userInfo: ["deckId": deck.id]
                        )
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                    },
                    onShare: {
                        let title = deck.title ?? deck.gridTitle
                        let message = "Check out this deck: \(title)"
                        shareItem = message
                    },
                    onClose: {
                        withAnimation(.easeInOut) { isFinished = false }
                        dismiss()
                    }
                )
                .transition(.opacity.combined(with: .scale))
                .zIndex(2)
            }
        }
    }

    private var quitOverlay: some View {
        Group {
            if showQuitConfirm {
                QuitConfirmModal(
                    accent: theme.accent,
                    onCancel: {
                        withAnimation(.easeInOut) {
                            showQuitConfirm = false
                        }
                    },
                    onEnd: {
                        withAnimation(.easeInOut) {
                            showQuitConfirm = false
                        }
                        onQuit?()
                        dismiss()
                    }
                )
                .transition(.opacity.combined(with: .scale))
                .zIndex(3)
            }
        }
    }

    private var editPromptSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Edit AI Prompt")
                    .font(.headline)
                TextEditor(text: $editedPromptText)
                    .frame(minHeight: 140)
                    .padding(8)
                    .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 1))
                Spacer()
                Button {
                    regenerateAIDeck(with: editedPromptText)
                } label: {
                    Label("Regenerate", systemImage: "arrow.clockwise")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .tint(Color.accentColor)
            }
            .padding()
            .navigationTitle("AI Deck")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showEditPromptSheet = false } } }
        }
        .presentationDetents([.medium, .large])
    }

    private func triggerAdvanceAnimation() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8, blendDuration: 0)) {
            advanceTick += 1
        }
    }

    private func advanceCard() {
        triggerAdvanceAnimation()
    }

    private func turnChipAccessibilityLabel() -> Text {
        if players.count == 1, let player = currentPlayer, player.name == "You" {
            return Text("Your turn")
        }
        if let player = currentPlayer {
            return Text("\(player.name)’s turn")
        }
        return Text("Player's turn")
    }

    private func regenerateAIDeck(with prompt: String) {
        let base = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = base.isEmpty ? (deck.title ?? "AI Deck") : "AI: \(base)"
        let newId = UUID().uuidString
        let newDeck = DeckModel(id: newId, title: title, subtitle: "Generated from your prompt", vibe: deck.vibe, mood: deck.mood, category: "AI", cover: nil, defaultLengthMinutes: 10, pacingProfile: nil, cardIds: nil, displayTitle: nil)
        var newCards: [CardModel] = []
        for i in 1...12 {
            let text = (base.isEmpty ? "Prompt" : base) + ": idea \(i)"
            newCards.append(CardModel(id: UUID().uuidString, deckId: newId, type: "prompt", intensity: (i % 3) + 1, tags: ["ai"], text: text))
        }
        WarmUpPersistence.appendAIDeck(AIDeckBundle(deck: newDeck, cards: newCards, prompt: base))
        // Present the new deck
        editedPromptText = ""
        showEditPromptSheet = false
        // We cannot mutate the `deck` value here since it's a let, but callers can dismiss and present the new deck.
    }
    
    private func initiateSuggestedNextDeck() {
        // Build a simple suggested deck based on current vibe/mood/title
        let vibe = deck.vibe?.lowercased() ?? ""
        let mood = deck.mood?.capitalized ?? "Mix"
        let baseTitle = deck.title?.isEmpty == false ? deck.title! : "Deck"
        let suggestedTitle = "Suggested Next: \(mood)"
        let newId = UUID().uuidString
        let newDeck = DeckModel(
            id: newId,
            title: suggestedTitle,
            subtitle: "Inspired by \(baseTitle)",
            vibe: deck.vibe,
            mood: deck.mood,
            category: "AI",
            cover: nil,
            defaultLengthMinutes: 10,
            pacingProfile: nil,
            cardIds: nil,
            displayTitle: nil
        )
        var newCards: [CardModel] = []
        let tagPrimary = (vibe == VibeMode.connect.rawValue) ? "connect" : (vibe == VibeMode.play.rawValue ? "play" : "suggested")
        for i in 1...12 {
            let text = "\(baseTitle) — next idea \(i)"
            newCards.append(
                CardModel(
                    id: UUID().uuidString,
                    deckId: newId,
                    type: "prompt",
                    intensity: (i % 3) + 1,
                    tags: [tagPrimary, "suggested"],
                    text: text
                )
            )
        }
        // Persist suggested deck using the same AI bundle path used elsewhere
        WarmUpPersistence.appendAIDeck(
            AIDeckBundle(deck: newDeck, cards: newCards, prompt: "Suggested next based on \(baseTitle) [\(vibe)]")
        )

        // Notify the app that a suggested deck is ready (host can present it)
        NotificationCenter.default.post(
            name: Notification.Name("SuggestedNextDeckReady"),
            object: nil,
            userInfo: ["deckId": newId]
        )

        // Exit current game and return to host UI
        onQuit?()
        dismiss()
    }
}

// MARK: - SharePayload

private struct SharePayload: Identifiable { let id = UUID(); let content: Any }

// MARK: - ActivityView

private struct ActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - GlassIconButton

private struct GlassIconButton: View {
    let systemName: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular, in: .circle)
        .overlay(Circle().stroke(Color.white.opacity(0.16), lineWidth: 1))
    }
}

// MARK: - OptionsSheetView

struct OptionsSheetView: View {
    @Binding var isPresented: Bool
    var deck: DeckModel? = nil
    var onEditAI: (() -> Void)? = nil
    var onRegenerateAI: (() -> Void)? = nil

    var body: some View {
        NavigationView {
            List {
                Button {
                    isPresented = false
                } label: {
                    Label("Pause session", systemImage: "pause.circle")
                }

                Button {
                    isPresented = false
                } label: {
                    Label("Quit session", systemImage: "xmark.circle")
                        .foregroundColor(.red)
                }

                if let deck, deck.category == "AI" {
                    Section(header: Text("AI")) {
                        Button {
                            isPresented = false
                            onEditAI?()
                        } label: {
                            Label("Edit prompt", systemImage: "pencil")
                        }
                        Button {
                            isPresented = false
                            onRegenerateAI?()
                        } label: {
                            Label("Regenerate", systemImage: "arrow.clockwise")
                        }
                    }
                }
            }
            .navigationTitle("Options")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { isPresented = false }
                }
            }
        }
    }
}

// MARK: - ThemedBackground

private struct ThemedBackground: View {
    let colors: [Color]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(gradient: Gradient(colors: [.clear, .black.opacity(0.35)]), center: .center, startRadius: 10, endRadius: max(geo.size.width, geo.size.height))
                    .blendMode(.multiply)

                // Subtle grain using Canvas
                Canvas { ctx, size in
                    let count: Int = 60
                    for _ in 0..<count {
                        let x = CGFloat.random(in: 0...size.width)
                        let y = CGFloat.random(in: 0...size.height)
                        let rect = CGRect(x: x, y: y, width: 1, height: 1)
                        ctx.fill(Path(ellipseIn: rect), with: .color(Color.white.opacity(0.06)))
                    }
                }
                .opacity(0.08)
                .blendMode(.overlay)
                .allowsHitTesting(false)
            }
            .ignoresSafeArea()
        }
    }
}

// MARK: - QuitConfirmModal

private struct QuitConfirmModal: View {
    let accent: Color
    let onCancel: () -> Void
    let onEnd: () -> Void

    var body: some View {
        ZStack {
            Color.clear.liquidGradientBackground()
            Color.black.opacity(0.25).ignoresSafeArea()
            VStack(spacing: 16) {
                ThemedSheetContainer {
                    VStack(spacing: 16) {
                        Text("End this round?")
                            .font(.title2.weight(.semibold))
                            .foregroundColor(.primary)
                            .multilineTextAlignment(.center)
                            .padding(.top, 6)
                        Text("You can keep playing or end now.")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)

                        PrimaryPillButton(action: { onCancel() }) {
                            Text("Keep playing")
                                .font(.headline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        SecondaryPillButton(action: {
                            let generator = UIImpactFeedbackGenerator(style: .heavy)
                            generator.impactOccurred()
                            onEnd()
                        }) {
                            Text("End game")
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(.red)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(.horizontal, 8)
                .frame(maxWidth: 520)
            }
            .padding()
        }
    }
}

// MARK: - GameCompleteModal

private struct GameCompleteModal: View {
    let deckName: String
    let accent: Color
    let onPlayAgain: () -> Void
    let onTryAnother: () -> Void
    let onFavorite: () -> Void
    let onShare: () -> Void
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Color.clear.liquidGradientBackground()
            Color.black.opacity(0.25).ignoresSafeArea()
            VStack(spacing: 16) {
                ThemedSheetContainer {
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .glassEffect(.regular, in: .circle)
                                .overlay(Circle().stroke(Color.white.opacity(0.14), lineWidth: 1))
                                .frame(width: 56, height: 56)
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(accent)
                        }
                        .padding(.top, 4)
                        Text("Game complete!")
                            .font(Theme.sectionFont)
                            .foregroundStyle(.primary)
                        Text("Thanks for playing \(deckName).")
                            .font(Theme.secondaryFont)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.bottom, 4)

                        PrimaryPillButton(action: { onPlayAgain() }) {
                            Text("Play again")
                                .font(.headline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        SecondaryPillButton(action: { onTryAnother() }) {
                            Text("Try another deck")
                                .font(.headline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }

                        HStack(spacing: 10) {
                            Button(action: onFavorite) {
                                Label("Favorite", systemImage: "heart")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .buttonStyle(.plain)
                            Button(action: onShare) {
                                Label("Share", systemImage: "square.and.arrow.up")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .buttonStyle(.plain)
                            Spacer()
                            Button("Close", action: onClose)
                                .font(.subheadline)
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 8)
                .frame(maxWidth: 520)
            }
            .padding()
        }
    }
}

// MARK: - TopHUD

private struct TopHUD: View {
    let title: String
    let current: Int
    let total: Int
    let progress: Double
    let accentGradient: LinearGradient
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Spacer()
                Text(title)
                    .font(.headline.weight(.semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity)
                Spacer()
                Capsule()
                    .fill(Color.white.opacity(0.22))
                    .frame(minWidth: 65, idealWidth: 85, maxWidth: 100, maxHeight: 28)
                    .overlay(
                        Text("\(current) / \(total)")
                            .font(.footnote.weight(.medium))
                            .foregroundColor(.black.opacity(0.75))
                    )
                    .accessibilityLabel("Progress")
                    .accessibilityValue("\(current) of \(total)")
            }
            .padding(.horizontal, 8)

            ProgressBar(progress: progress, accentGradient: accentGradient)
                .frame(height: 3)
                .accessibilityHidden(true)
        }
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.15), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.12), radius: 6, x: 0, y: 2)
        .accessibilityElement(children: .combine)
    }

    private struct ProgressBar: View {
        let progress: Double
        let accentGradient: LinearGradient

        var body: some View {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.22))
                    Capsule()
                        .fill(accentGradient)
                        .saturation(0.75)
                        .frame(width: max(CGFloat(progress) * proxy.size.width, 0))
                        .animation(.easeOut(duration: 0.3), value: progress)
                }
            }
        }
    }
}

// MARK: - TurnChip

private struct TurnChip: View {
    let player: Player?
    let accent: Color
    let showPulse: Bool

    var body: some View {
        HStack(spacing: 8) {
            PlayerAvatar(player: player, accent: accent)
            Text(turnText)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
            if showPulse {
                Image(systemName: "sparkles")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accent)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .glassEffect(.regular, in: .capsule)
        .overlay(
            Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1)
        )
        .overlay(
            Capsule().stroke(Color.black.opacity(0.06), lineWidth: 1).blendMode(.multiply)
        )
        .overlay(
            Capsule().stroke(accent.opacity(0.28), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
        .transition(.move(edge: .top).combined(with: .opacity))
        .accessibilityLabel(turnText)
    }

    private var turnText: String {
        if let name = player?.name, !name.isEmpty {
            return "\(name)’s turn"
        }
        return "Your turn"
    }
}

// MARK: - CardStackView

private struct CardStackView: View {
    let cards: [CardModel]
    @Binding var topIndex: Int
    let accent: Color
    let reduceMotion: Bool
    @Binding var advanceTrigger: Int
    let onCompleted: () -> Void
    let onAdvanced: () -> Void

    @State private var drag: CGSize = .zero
    @GestureState private var isDragging: Bool = false

    @State private var hasSwiped: Bool = false
    @State private var hintVisibleForIndex: Int? = 0
    @State private var lastAdvanceTrigger: Int = 0
    @State private var hideFrontCard: Bool = false
    @State private var duringHandoff: Bool = false
    @State private var backHandoffOpacity: Double = 1.0

    var body: some View {
        GeometryReader { proxy in
            let targetWidth = min(340, proxy.size.width - 72)
            let targetHeight = proxy.size.height * 0.56

            let dragMagnitude = min(1.0, Double(min(max(abs(drag.width), abs(drag.height)), 120) / 120))

            let backScale = 0.96 + 0.04 * dragMagnitude
            let backOffsetY = 10 * (1 - dragMagnitude)

            let baseOpacity: Double = reduceMotion ? 0.6 : (0.6 + 0.4 * dragMagnitude)
            let handoffOpacity: Double = duringHandoff ? max(baseOpacity, 0.9) : baseOpacity
            let nextCardOpacity: Double = min(1.0, handoffOpacity * backHandoffOpacity)
            let rotationDegrees: Double = Double(drag.width) / 24
            let isMoving: Bool = (abs(drag.width) + abs(drag.height)) > 1
            let shadowOpacity: Double = isMoving ? 0.18 : 0.12

            ZStack {
                // Back (next) card
                if cards.indices.contains(topIndex + 1) {
                    GameplayCardView(card: cards[topIndex + 1], accent: accent, showSwipeHint: false, onAppear: nil)
                        .id(cards[topIndex + 1].id)
                        .scaleEffect(reduceMotion ? 1.0 : backScale)
                        .offset(y: reduceMotion ? 0 : backOffsetY)
                        .frame(width: targetWidth, height: targetHeight)
                        .opacity(nextCardOpacity)
                        .allowsHitTesting(false)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: drag)
                }
                
                // Front card
                if cards.indices.contains(topIndex) && !hideFrontCard {
                    GameplayCardView(
                        card: cards[topIndex],
                        accent: accent,
                        showSwipeHint: (hintVisibleForIndex == topIndex && !hasSwiped && topIndex < 2),
                        onAppear: nil
                    )
                    .id(cards[topIndex].id)
                    .offset(drag)
                    .rotationEffect(.degrees(rotationDegrees))
                    .shadow(color: Color.black.opacity(shadowOpacity), radius: 16, x: 0, y: 10)
                    .frame(width: targetWidth, height: targetHeight)
                    .gesture(
                        DragGesture()
                            .updating($isDragging) { _, state, _ in state = true }
                            .onChanged { value in
                                drag = value.translation
                            }
                            .onEnded { value in
                                let translation = value.translation
                                let threshold: CGFloat = 80
                                let shouldAdvance = (translation.width < -threshold)
                                if shouldAdvance {
                                    advance()
                                } else {
                                    withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) {
                                        drag = .zero
                                    }
                                }
                            }
                    )
                    .animation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.85), value: drag)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onChange(of: advanceTrigger) { _, newValue in
                guard newValue != lastAdvanceTrigger else { return }
                lastAdvanceTrigger = newValue
                programmaticAdvance()
            }
        }
    }

    private func advance() {
        // Animate the top card offscreen to the left
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.38, dampingFraction: 0.85)) {
            drag = CGSize(width: -600, height: -200)
        }
        // After it leaves, briefly fade the back card up, then hand off
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            duringHandoff = true
            hideFrontCard = true
            backHandoffOpacity = 0.9
            withAnimation(.easeOut(duration: 0.12)) {
                backHandoffOpacity = 1.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                withAnimation(nil) { drag = .zero }
                topIndex += 1
                hasSwiped = true
                hintVisibleForIndex = topIndex
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                onAdvanced()
                if topIndex >= cards.count {
                    onCompleted()
                }
                duringHandoff = false
                withAnimation(nil) { hideFrontCard = false }
            }
        }
    }

    private func programmaticAdvance() {
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.38, dampingFraction: 0.85)) {
            drag = CGSize(width: -600, height: -200)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            duringHandoff = true
            hideFrontCard = true
            backHandoffOpacity = 0.9
            withAnimation(.easeOut(duration: 0.12)) {
                backHandoffOpacity = 1.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                withAnimation(nil) { drag = .zero }
                topIndex += 1
                hasSwiped = true
                hintVisibleForIndex = topIndex
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                onAdvanced()
                if topIndex >= cards.count {
                    onCompleted()
                }
                duringHandoff = false
                withAnimation(nil) { hideFrontCard = false }
            }
        }
    }
}

// MARK: - GameplayCardView

private struct GameplayCardView: View {
    let card: CardModel
    let accent: Color
    let showSwipeHint: Bool
    let onAppear: (() -> Void)?

    var body: some View {
        ZStack {
            VStack(alignment: .leading, spacing: 16) {
                if let tags = card.tags, let first = uniqueTags(from: tags).first {
                    TagChip(title: first)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Text(card.text ?? "")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.trailing, 6)
                    .accessibilityLabel(card.text ?? "")

                Spacer(minLength: 0)

                if showSwipeHint {
                    Text("Swipe for next")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .transition(.opacity)
                        .padding(.bottom, 4)
                }
            }
            .padding(22)
        }
        .glassEffect(.regular, in: .rect(cornerRadius: 30))
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(Color.white.opacity(0.20), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 28, y: 14)
        .accessibilityElement(children: .combine)
    }

    private func uniqueTags(from tags: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for t in tags {
            if !seen.contains(t.lowercased()) {
                seen.insert(t.lowercased())
                result.append(t)
            }
        }
        return result
    }
}

// MARK: - BottomGlassBar

private struct BottomGlassBar: View {
    let accentGradient: LinearGradient
    let onQuit: () -> Void
    let onNext: () -> Void
    let isNextEnabled: Bool
    let isLast: Bool

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onQuit) {
                HStack(spacing: 6) {
                    Image(systemName: "xmark.circle")
                        .font(.system(size: 18, weight: .semibold))
                    Text("Quit")
                        .font(.headline.weight(.semibold))
                }
                .foregroundColor(.primary.opacity(0.8))
                .padding(.vertical, 10)
                .padding(.horizontal, 18)
                .glassEffect(.regular, in: .capsule)
                .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
            }
            .accessibilityLabel("Quit game")

            Button(action: onNext) {
                HStack(spacing: 10) {
                    Text(isLast ? "Finish" : "Next")
                        .font(.headline.weight(.semibold))
                    Image(systemName: isLast ? "checkmark" : "arrow.right")
                        .font(.headline.weight(.semibold))
                }
                .foregroundColor(.white)
                .padding(.vertical, 10)
                .padding(.horizontal, 24)
                .background(
                    accentGradient
                        .clipShape(Capsule())
                        .shadow(color: Color.black.opacity(0.35), radius: 10, x: 0, y: 6)
                )
            }
            .disabled(!isNextEnabled)
            .opacity(isNextEnabled ? 1 : 0.5)
            .accessibilityLabel(isLast ? "Finish game" : "Next card")
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

// MARK: - PlayerAvatar

private struct PlayerAvatar: View {
    let player: Player?
    let accent: Color

    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [accent, accent.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(Circle().stroke(accent.opacity(0.35), lineWidth: 1))
            if let name = player?.name, !name.isEmpty {
                Text(initials(from: name))
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white)
            } else {
                Image(systemName: "person.fill")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white)
            }
        }
        .frame(width: 24, height: 24)
    }

    private func initials(from name: String) -> String {
        let parts = name.split(separator: " ")
        let first = parts.first?.first.map(String.init) ?? ""
        let last = parts.dropFirst().first?.first.map(String.init) ?? ""
        return (first + last).uppercased()
    }
}

