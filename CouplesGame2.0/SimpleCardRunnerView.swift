import Foundation
import SwiftUI
import UIKit

// MARK: - SimpleCardRunnerView (Deck-style card stack)

struct SimpleCardRunnerView: View {
    let deck: DeckModel
    let cards: [CardModel]
    private let theme: DeckTheme

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var contentStore: ContentStore

    @State private var index: Int = 0

    // Deck swipe state
    @State private var dragX: CGFloat = 0
    @State private var isDragging: Bool = false
    @State private var isAnimatingAdvance: Bool = false

    // One-time hint
    @State private var showSwipeHint: Bool = true

    // Smooth progress fill animation
    @State private var progressFill: CGFloat = 0

    // New state for endgame overlay
    @State private var showEndgame: Bool = false
    @State private var endgameRecommendation: EndgameRecommendation? = nil

    @AppStorage("completedDeckIDs_connect") private var completedConnectIDsRaw: String = "[]"
    @AppStorage("completedDeckIDs_play") private var completedPlayIDsRaw: String = "[]"
    @AppStorage("endgameAlternateFavorite") private var endgameAlternateFavorite: Bool = false
    // Removed @AppStorage("deckProgressById") private var deckProgressRaw: String = "{}"

    init(deck: DeckModel, cards: [CardModel]) {
        self.deck = deck
        self.cards = cards
        self._index = State(initialValue: 0)
        self.theme = DeckTheme.forDeck(deck)
    }

    init(deck: DeckModel, cards: [CardModel], startIndex: Int) {
        self.deck = deck
        self.cards = cards
        self._index = State(initialValue: max(0, min(startIndex, max(cards.count - 1, 0))))
        self.theme = DeckTheme.forDeck(deck)
    }

    private var safeCount: Int { max(cards.count, 1) }
    private var totalCount: Int { cards.count }

    private var progress: CGFloat {
        guard !cards.isEmpty else { return 0 }
        return CGFloat(index + 1) / CGFloat(cards.count)
    }

    private var currentCard: CardModel? {
        cards.indices.contains(index) ? cards[index] : nil
    }

    private var nextCard: CardModel? {
        let next = index + 1
        return cards.indices.contains(next) ? cards[next] : nil
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.clear
                    .liquidGradientBackground()
                    .ignoresSafeArea()

                VStack(spacing: 12) {
                    topBar
                        .padding(.horizontal, Theme.screenMargin)
                        .padding(.top, 8)

                    progressBar
                        .padding(.horizontal, Theme.screenMargin)

                    Spacer(minLength: 0)

                    // ===== Deck Stack Stage =====
                    VStack(spacing: 10) {
                        ZStack {
                            // Under-card rises when the top card leaves
                            if let next = nextCard {
                                RunnerDeckCard(
                                    card: next,
                                    maxWidth: deckCardWidth(for: geo),
                                    maxHeight: deckCardHeight(for: geo)
                                )
                                .scaleEffect(isAnimatingAdvance ? 1.0 : 0.96)
                                .offset(y: isAnimatingAdvance ? 0 : 14)
                                .opacity(isAnimatingAdvance ? 0.92 : 0.65)
                                .allowsHitTesting(false)
                                .animation(.interactiveSpring(response: 0.28, dampingFraction: 0.88), value: isAnimatingAdvance)
                            }

                            // Top card
                            if let current = currentCard {
                                RunnerDeckCard(
                                    card: current,
                                    maxWidth: deckCardWidth(for: geo),
                                    maxHeight: deckCardHeight(for: geo)
                                )
                                // IMPORTANT: identity tied to card -> prevents reuse with new text
                                .id(current.id)

                                // Top card reacts to drag
                                .offset(x: dragX, y: isDragging ? -2 : 0)
                                .rotationEffect(.degrees(Double(dragX / 800)))
                                .scaleEffect(isDragging ? 0.995 : 1.0)
                                .shadow(color: .black.opacity(isDragging ? 0.12 : 0.08), radius: 26, y: 14)
                                .gesture(deckSwipeGesture)

                                // Optional: tap to advance (feels great, keep if you like)
                                .onTapGesture {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    if index < cards.count - 1 { animateAdvance() } else { dismiss() }
                                }
                            } else {
                                Text("No cards")
                                    .font(Theme.secondaryFont)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)

                        // One-time swipe hint under the deck
                        if showSwipeHint && index == 0 {
                            Text("Swipe left for next  →")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundStyle(.secondary.opacity(0.85))
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }
                    }
                    .padding(.horizontal, Theme.screenMargin)

                    Spacer(minLength: 0)

                    bottomBar
                        .opacity(showEndgame ? 0 : 1)
                        .padding(.horizontal, Theme.screenMargin)
                        .safeAreaPadding(.bottom, 14)
                }
                .allowsHitTesting(!showEndgame)

                if showEndgame {
                    // Dimmed backdrop
                    Color.black.opacity(0.35)
                        .ignoresSafeArea()
                        .transition(.opacity)
                        .zIndex(1)

                    // Centered overlay card
                    EndgameOverlayView(
                        deckTitle: deck.title ?? deck.gridTitle,
                        recommendation: endgameRecommendation ?? EndgameRecommendation(id: "editors_pick", title: "Editor’s pick", subtitle: "Hand-picked for you", duration: "4 min", mood: nil),
                        onPlayAnother: {
                            track("completion_play_another_tapped")
                            if let rec = endgameRecommendation { track("completion_recommended_started", ["deck_id": rec.id]) }
                            if let rec = endgameRecommendation {
                                NotificationCenter.default.post(name: Notification.Name("StartDeckFromFavorites"), object: nil, userInfo: ["deckId": rec.id])
                            }
                            // Immediately start recommended deck flow here (handoff to parent for now)
                            dismiss()
                        },
                        onRestart: nil,
                        onDone: {
                            track("completion_done_tapped")
                            // Return to PlayView context (dismiss keeps mode+mood context alive)
                            dismiss()
                        },
                        onToggleFavorite: { isOn in
                            // Reactive favorite: log and haptic
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            track("completion_save_favorite_tapped", ["state": isOn ? "on" : "off"]) 
                        },
                        onRecommendationTapped: {
                            track("completion_play_another_tapped")
                            if let rec = endgameRecommendation { track("completion_recommended_started", ["deck_id": rec.id]) }
                            if let rec = endgameRecommendation {
                                NotificationCenter.default.post(name: Notification.Name("StartDeckFromFavorites"), object: nil, userInfo: ["deckId": rec.id])
                            }
                            dismiss()
                        }
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .transition(.asymmetric(insertion: .scale.combined(with: .opacity), removal: .opacity))
                    .zIndex(2)
                }
            }
            .onAppear {
                // Hide hint if user starts mid-deck
                if index > 0 { showSwipeHint = false }

                progressFill = 0
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                    withAnimation(.easeOut(duration: 0.35)) {
                        progressFill = progress
                    }
                }
                SessionStore.updateProgress(deckId: deck.id, currentIndex: index, total: totalCount)
            }
            .onChange(of: index) { _, _ in
                withAnimation(.easeOut(duration: 0.35)) {
                    progressFill = progress
                }
                SessionStore.updateProgress(deckId: deck.id, currentIndex: index, total: totalCount)
            }
            .onChange(of: showEndgame) { _, newValue in
                if newValue {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                }
            }
            .animation(.easeInOut(duration: 0.22), value: showSwipeHint)
            .animation(.spring(response: 0.28, dampingFraction: 0.9), value: showEndgame)
        }
        .navigationBarBackButtonHidden(true)
        .onDisappear { 
            SessionStore.updateProgress(deckId: deck.id, currentIndex: index, total: totalCount)
        }
    }

    // MARK: - Card sizing (quiz-card feel)

    private func deckCardWidth(for geo: GeometryProxy) -> CGFloat {
        max(0, min(geo.size.width - (Theme.screenMargin * 2), 360))
    }

    private func deckCardHeight(for geo: GeometryProxy) -> CGFloat {
        max(0, min(geo.size.height * 0.52, 520))
    }

    // MARK: - Swipe gesture (left to reveal next)

    private var deckSwipeGesture: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { v in
                guard !isAnimatingAdvance else { return }
                isDragging = true
                dragX = min(0, v.translation.width)
            }
            .onEnded { v in
                guard !isAnimatingAdvance else { return }
                let shouldAdvance = v.translation.width < -90

                if shouldAdvance {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    animateAdvance()
                } else {
                    withAnimation(.interactiveSpring(response: 0.22, dampingFraction: 0.92)) {
                        dragX = 0
                        isDragging = false
                    }
                }
            }
    }

    private func animateAdvance() {
        guard cards.indices.contains(index) else { return }

        // One-time hint goes away after first interaction
        if showSwipeHint { showSwipeHint = false }

        isAnimatingAdvance = true

        // 1) Throw current card off-screen LEFT
        withAnimation(.easeIn(duration: 0.16)) {
            dragX = -900
            isDragging = false
        }

        // 2) Swap index AFTER it has left
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            if index < cards.count - 1 {
                index += 1
            } else {
                // Completed deck — show endgame overlay and prepare recommendation
                endgameRecommendation = makeRecommendation()
                showEndgame = true
                clearProgress(for: deck.id)
                SessionStore.markCompleted(deckId: deck.id, total: totalCount)
                track("deck_completed")
                if let rec = endgameRecommendation { track("completion_recommended_impression", ["deck_id": rec.id]) }
                track("completion_modal_shown")
                return
            }

            // 3) Reset dragX with NO animation (prevents “spring back” showing new text)
            var tx = Transaction()
            tx.animation = nil
            withTransaction(tx) {
                dragX = 0
                isDragging = false
            }

            // 4) Drop the under-card rise state
            isAnimatingAdvance = false
        }
    }

    // MARK: - Endgame helpers

    private func makeRecommendation() -> EndgameRecommendation {
        let allDecks = availableDecks()
        let currentId = deck.id
        let modeLower = (deck.vibe ?? "").lowercased()
        let moodLower = (deck.mood ?? "").lowercased()
        let targetMinutes = deck.defaultLengthMinutes

        // Exclude just-finished deck
        let excludeIDs: Set<String> = [currentId]

        // Completed set for current mode (used to avoid recommending already-completed favorites)
        let completed: Set<String> = {
            if modeLower == VibeMode.connect.rawValue { return decodeIDs(completedConnectIDsRaw) }
            if modeLower == VibeMode.play.rawValue { return decodeIDs(completedPlayIDsRaw) }
            return []
        }()

        // Favorites list (if available)
        let favoriteIDs: Set<String> = Set(WarmUpPersistence.loadFavorites())

        // Base pool (exclude current)
        let pool: [DeckModel] = allDecks.filter { !excludeIDs.contains($0.id) }

        // Favorites that are unplayed in this mode and not current
        let favoritePool: [DeckModel] = pool.filter { favoriteIDs.contains($0.id) && !completed.contains($0.id) }

        func similarDuration(_ a: Int?, _ b: Int?) -> Bool {
            guard let x = a, let y = b else { return false }
            return abs(x - y) <= 3
        }

        // Preference stages
        func rankedCandidates(from decks: [DeckModel]) -> [DeckModel] {
            let sameMode = decks.filter { ($0.vibe ?? "").lowercased() == modeLower }
            let sameModeMood = sameMode.filter { ($0.mood ?? "").lowercased() == moodLower }
            let stage1 = sameModeMood.filter { similarDuration($0.defaultLengthMinutes, targetMinutes) }
            if !stage1.isEmpty { return stage1 }
            if !sameModeMood.isEmpty { return sameModeMood }
            let stage3 = sameMode.filter { similarDuration($0.defaultLengthMinutes, targetMinutes) }
            if !stage3.isEmpty { return stage3 }
            if !sameMode.isEmpty { return sameMode }
            return decks
        }

        // Decide whether to surface a favorite this time (alternate when available)
        var chosen: DeckModel? = nil
        if endgameAlternateFavorite, let fav = rankedCandidates(from: favoritePool).first {
            chosen = fav
        } else {
            chosen = rankedCandidates(from: pool).first
        }
        // Flip alternation for next time if there are any favorite candidates
        if !favoritePool.isEmpty { endgameAlternateFavorite.toggle() }

        if let pick = chosen {
            return toRecommendation(from: pick)
        }

        // Fallback: Editor's pick (first available)
        if let any = pool.first {
            return toRecommendation(from: any)
        }
        // Last-resort static fallback
        let dur = (deck.defaultLengthMinutes ?? 4)
        return EndgameRecommendation(id: "editors_pick", title: "Editor’s pick", subtitle: "Hand-picked for you", duration: "\(dur) min", mood: deck.mood?.capitalized)
    }

    private func availableDecks() -> [DeckModel] {
        if !contentStore.indexDecks.isEmpty { return contentStore.indexDecks }
        return contentStore.content?.content.decks ?? []
    }

    private func decodeIDs(_ raw: String) -> Set<String> {
        if let data = raw.data(using: .utf8), let arr = try? JSONDecoder().decode([String].self, from: data) {
            return Set(arr)
        }
        return []
    }

    private func toRecommendation(from deck: DeckModel) -> EndgameRecommendation {
        let minutes = deck.defaultLengthMinutes.map { "\($0) min" } ?? "4 min"
        let subtitle = deck.subtitle ?? (deck.mood?.capitalized ?? deck.category ?? "")
        return EndgameRecommendation(id: deck.id, title: deck.title ?? deck.gridTitle, subtitle: subtitle, duration: minutes, mood: deck.mood?.capitalized)
    }

    private func track(_ name: String, _ props: [String: String] = [:]) {
        // TODO: Replace with your analytics pipeline
        #if DEBUG
        print("[analytics]", name, props)
        #endif
    }

    // MARK: - Persist deck progress

    private func loadProgress(for deckId: String) -> Int {
        // Removed usage of deckProgressRaw
        return 0
    }

    private func saveProgress(_ index: Int, for deckId: String) {
        // Removed implementation
    }

    private func clearProgress(for deckId: String) {
        // Removed implementation
    }

    // MARK: - Top UI

    private var topBar: some View {
        HStack(spacing: 12) {
            GlassIconButton(systemName: "xmark") {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                dismiss()
            }

            Spacer()

            Text(deck.title ?? deck.gridTitle)
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer()

            Text("\(min(index + 1, safeCount)) / \(safeCount)")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .glassEffect(.regular, in: .capsule)
                .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
        }
        .padding(.horizontal, 6)
    }

    private var progressBar: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.14))
                Capsule()
                    .fill(Color.white.opacity(0.55))
                    .frame(width: max(10, w * progressFill))
            }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }

    // MARK: - Bottom UI

    private var bottomBar: some View {
        HStack(spacing: 12) {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                dismiss()
            } label: {
                Label("Quit", systemImage: "xmark.circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(SecondaryGlassCTA(height: 56))

            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                if index < cards.count - 1 {
                    animateAdvance()
                } else {
                    endgameRecommendation = makeRecommendation()
                    showEndgame = true
                    track("deck_completed")
                    if let rec = endgameRecommendation { track("completion_recommended_impression", ["deck_id": rec.id]) }
                    track("completion_modal_shown")
                }
            } label: {
                Label(index < cards.count - 1 ? "Next" : "Finish",
                      systemImage: index < cards.count - 1 ? "arrow.right" : "checkmark")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryGlassCTA(height: 56))
        }
    }
}

// MARK: - Deck Card

private struct RunnerDeckCard: View {
    let card: CardModel
    let maxWidth: CGFloat
    let maxHeight: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let tags = card.tags, let first = tags.first, !first.isEmpty {
                TagChip(title: first)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Text(card.text ?? "")
                .font(.system(size: 30, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
                .lineLimit(7)
                .minimumScaleFactor(0.86)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(width: maxWidth, height: maxHeight, alignment: .topLeading)
        .contentShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous))
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: Theme.cornerRadiusCard))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous)
                .stroke(.white.opacity(0.14), lineWidth: 1)
        )
    }
}

// MARK: - Icon Button (local)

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
