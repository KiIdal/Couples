import SwiftUI

// MARK: - Play Models
enum Mode: String, CaseIterable, Identifiable { case connect, play; var id: String { rawValue } }

struct PlayView: View {
    // Persisted app-wide mode (maps to existing VibeMode)
    @EnvironmentObject var contentStore: ContentStore

    @AppStorage("vibeMode") private var vibeRaw: String = VibeMode.connect.rawValue
    @AppStorage("subVibe_connect") private var subVibeConnectRaw: String = Vibe.warm.rawValue
    @AppStorage("subVibe_play") private var subVibePlayRaw: String = Vibe.flirty.rawValue
    @AppStorage("recentDeckIDs_connect") private var recentConnectIDsRaw: String = "[]"
    @AppStorage("recentDeckIDs_play") private var recentPlayIDsRaw: String = "[]"
    @AppStorage("currentSuggestedByVibe_connect") private var currentSuggestedConnectRaw: String = "{}"
    @AppStorage("currentSuggestedByVibe_play") private var currentSuggestedPlayRaw: String = "{}"
    @AppStorage("completedDeckIDs_connect") private var completedConnectIDsRaw: String = "[]"
    @AppStorage("completedDeckIDs_play") private var completedPlayIDsRaw: String = "[]"
    @AppStorage("quickStartLocked_connect") private var quickStartLockedConnectRaw: String = "{}"
    @AppStorage("quickStartLocked_play") private var quickStartLockedPlayRaw: String = "{}"
    @AppStorage("aiPremiumLocked") private var aiPremiumLocked: Bool = false
    @AppStorage("deckProgressById") private var deckProgressRaw: String = "{}"
    
    @StateObject private var vibeFilter = VibeFilterState()
    @StateObject private var aiStore = AIDeckStore.shared

    private var storedVibeMode: VibeMode { VibeMode(rawValue: vibeRaw) ?? .connect }
    // Local UI state matching spec
    @State private var selectedMode: Mode = .connect
//    @State private var selectedVibe: Vibe = .warm

    @Namespace private var selectionNS

    @State private var gameFlowModal: GameFlowModal? = nil
    @State private var playersForGame: [Player] = []
    @State private var topCardIndex: Int = 0
    @State private var pendingInitialIndex: Int = 0

    @State private var sessionUsedConnectIDs: Set<String> = []
    @State private var sessionUsedPlayIDs: Set<String> = []
    @State private var showAIPromptSheet: Bool = false
    @State private var aiPromptText: String = ""
    @State private var overrideCards: [String: [CardModel]] = [:]
    
    @State private var showResumeAlert: Bool = false
    @State private var resumePromptDeck: DeckModel? = nil
    @State private var pendingStartAction: ((Int) -> Void)? = nil

    @State private var deckCardsCache: [String: [CardModel]] = [:]

    // Added state to control resume sheet presentation
    @State private var showResumeSheet: Bool = false

    // Added state to control AI create sheet presentation
    @State private var showAICreateSheet: Bool = false

    @State private var toastMessage: String? = nil

    private var modeBinding: Binding<Mode> {
        Binding<Mode>(
            get: {
                let vm = VibeMode(rawValue: vibeRaw) ?? .connect
                return (vm == .connect ? .connect : .play)
            },
            set: { newMode in
                let newRaw = (newMode == .connect ? VibeMode.connect.rawValue : VibeMode.play.rawValue)
                if vibeRaw != newRaw {
                    vibeRaw = newRaw
                }
                if selectedMode != newMode {
                    selectedMode = newMode
                    let newVM: VibeMode = (newMode == .connect ? .connect : .play)
                    if !Vibe.options(for: newVM).contains(vibeFilter.mood) {
                        vibeFilter.mood = newVM.defaultMood
                    }
                    savePersistedVibe(vibeFilter.mood, for: newMode)
                }
            }
        )
    }
    
    private var currentMode: Mode { modeBinding.wrappedValue }

    // Unified tint color for UI elements based on mode and vibe
    private var uiAccentTint: Color {
        switch currentMode {
        case .connect:
            switch vibeFilter.mood {
            case .warm: return Theme.accentSun
            case .balanced: return Theme.accentPlum // lavender/plum
            case .deep: return Theme.accentTwilight // cooler twilight tone
            default: return Theme.accent
            }
        case .play:
            switch vibeFilter.mood {
            case .flirty: return Theme.accentSupport // peachy
            case .bold: return Theme.accentOrange    // orange punch
            case .spicy: return Theme.accentChili    // hotter red
            default: return Theme.accent
            }
        }
    }

    private var decksIndex: [DeckModel] {
        if !contentStore.indexDecks.isEmpty { return contentStore.indexDecks }
        return contentStore.content?.content.decks ?? []
    }

    private var quickStartSubtitle: String {
        switch currentMode {
        case .connect:
            switch vibeFilter.mood {
            case .warm: return "A gentle check‑in to reconnect."
            case .balanced: return "Thoughtful prompts for meaningful chat."
            case .deep: return "Dive into what really matters—together."
            default: return "Start a guided ritual designed for connection."
            }
        case .play:
            switch vibeFilter.mood {
            case .flirty: return "Light, cheeky prompts to spark laughs."
            case .bold: return "Turn up the heat with daring prompts."
            case .spicy: return "High‑energy dares—consent and fun first."
            default: return "Flirty prompts and dares to spark laughs."
            }
        }
    }

    private var quickStartMeta: [String] {
        let minutes = currentMode == .connect ? "10 min" : "5–10 min"
        return [minutes]
    }

    private var suggestedDeckName: String {
        if let deck = deckForSuggested() {
            return deck.title ?? deck.gridTitle
        }
        return "Recommended"
    }
    
    private var suggestedDeckSubtitle: String? {
        if let deck = deckForSuggested() {
            return deck.subtitle ?? "Turn it up a notch."
        }
        return "Turn it up a notch."
    }
    
    private var suggestedMeta: [String] {
        var minutes: String
        if let deck = deckForSuggested(), let m = deck.defaultLengthMinutes {
            minutes = "\(m) min"
        } else {
            minutes = currentMode == .connect ? "10 min" : "5–10 min"
        }
        return [minutes]
    }

    private func persistedVibe(for mode: Mode) -> Vibe {
        let raw = (mode == .connect) ? subVibeConnectRaw : subVibePlayRaw
        if let v = Vibe(rawValue: raw) { return v }
        let vm: VibeMode = (mode == .connect ? .connect : .play)
        return vm.defaultMood
    }

    private func savePersistedVibe(_ vibe: Vibe, for mode: Mode) {
        if mode == .connect { subVibeConnectRaw = vibe.rawValue } else { subVibePlayRaw = vibe.rawValue }
    }

    private func cards(for deck: DeckModel) -> [CardModel] {
        let all = contentStore.content?.content.cards ?? []
        if let ids = deck.cardIds, !ids.isEmpty {
            let idSet = Set(ids)
            return all.filter { idSet.contains($0.id) }
        }
        return all.filter { $0.deckId == deck.id }
    }
    
    private func promptResumeIfNeeded(for deck: DeckModel, proceed: @escaping (Int) -> Void) {
        // Updated to use SessionStore and present sheet instead of alert
        let idx = SessionStore.activeSession(for: deck.id)?.currentIndex ?? 0
        if idx > 0 {
            resumePromptDeck = deck
            showResumeSheet = true
            pendingStartAction = proceed
            pendingInitialIndex = idx
        } else {
            proceed(0)
            pendingInitialIndex = 0
        }
    }

    private func startQuickStart() {
        guard let deck = deckForQuickStart() else { return }
        setCurrentQuickStartID(deck.id, for: currentMode, vibe: vibeFilter.mood)
        if currentMode == .connect { sessionUsedConnectIDs.insert(deck.id) } else { sessionUsedPlayIDs.insert(deck.id) }
        promptResumeIfNeeded(for: deck) { initialIndex in
            pendingInitialIndex = initialIndex
            gameFlowModal = .setup(deck: deck)
        }
    }

    private func startSuggested() {
        guard let deck = deckForSuggested() else { return }
        if currentMode == .connect { sessionUsedConnectIDs.insert(deck.id) } else { sessionUsedPlayIDs.insert(deck.id) }
        promptResumeIfNeeded(for: deck) { initialIndex in
            pendingInitialIndex = initialIndex
            gameFlowModal = .setup(deck: deck)
        }
    }

    private var cardsAreLoaded: Bool { true }

    private func ensureCards(for deck: DeckModel) async -> [CardModel] {
        print("[PlayView] ensureCards: start deckId=\(deck.id)")
        // Prefer shared cache from ContentStore if available
        if let shared = contentStore.cachedCards(for: deck.id), !shared.isEmpty {
            print("[PlayView] ensureCards: using shared cache count=\(shared.count) for deckId=\(deck.id)")
            await MainActor.run { deckCardsCache[deck.id] = shared }
            return shared
        }
        // Fast path: if cards are already available in bundled/remote content, use them
        let local = cards(for: deck)
        if !local.isEmpty {
            print("[PlayView] ensureCards: using local cards count=\(local.count) for deckId=\(deck.id)")
            await MainActor.run { deckCardsCache[deck.id] = local }
            return local
        }
        if let override = overrideCards[deck.id] { return override }
        if let cached = deckCardsCache[deck.id] { return cached }
        // Check AI stored decks cards before remote fetch
        if let (deckModel, cards) = aiStore.model(for: deck.id) {
            print("[PlayView] ensureCards: using AI store cards count=\(cards.count) for deckId=\(deck.id)")
            await MainActor.run { deckCardsCache[deck.id] = cards }
            return cards
        }
        do {
            print("[PlayView] ensureCards: fetching remote detail for deckId=\(deck.id)")
            let (_, cards) = try await contentStore.fetchDeckDetail(deckId: deck.id)
            print("[PlayView] ensureCards: fetched remote cards count=\(cards.count) for deckId=\(deck.id)")
            await MainActor.run {
                deckCardsCache[deck.id] = cards
            }
            await MainActor.run { contentStore.cacheCards(cards, for: deck.id) }
            return cards
        } catch {
            print("[PlayView] ensureCards: FAILED remote fetch deckId=\(deck.id) error=\(error)")
            let fallback = cards(for: deck)
            print("[PlayView] ensureCards: using fallback local cards count=\(fallback.count) for deckId=\(deck.id)")
            return fallback
        }
    }

    private var playerSetupIsReady: Bool { true }

    private var decksCount: Int {
        return decksIndex.count
    }

    private enum GameFlowModal: Identifiable, Equatable {
        case setup(deck: DeckModel)
        case game(deck: DeckModel)

        var id: String {
            switch self {
            case .setup(let deck): return "deck-\(deck.id)"
            case .game(let deck): return "deck-\(deck.id)"
            }
        }

        var deck: DeckModel {
            switch self {
            case .setup(let d): return d
            case .game(let d): return d
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.verticalSpacing16 - 2) {

                // Mode switch + Vibe chips (tighter grouping)
                VStack(spacing: Theme.verticalSpacing12) {
                    Picker("Mode", selection: modeBinding) {
                        Text("Connect").tag(Mode.connect)
                        Text("Play").tag(Mode.play)
                    }
                    .pickerStyle(.segmented)
                    .sensoryFeedback(SensoryFeedback.selection, trigger: modeBinding.wrappedValue)

                    MoodSelector(mode: selectedMode, selectedMood: $vibeFilter.mood, namespace: selectionNS, compact: true)
                        .sensoryFeedback(.selection, trigger: vibeFilter.mood)
                        .animation(Motion.chip, value: vibeFilter.mood)
                        .onChange(of: vibeFilter.mood) { oldValue, newValue in
                            UISelectionFeedbackGenerator().selectionChanged()
                            savePersistedVibe(vibeFilter.mood, for: currentMode)
                        }
                }
                .padding(.horizontal, Theme.screenMargin)

                // Continue row (appears when there is progress)
                if let cont = continueDeckForCurrentMode() {
                    ContinueRow(deck: cont.deck,
                                current: cont.current,
                                total: cont.total,
                                tint: uiAccentTint,
                                onContinue: {
                                    let safeIndex = max(0, min(cont.current, cont.total > 0 ? cont.total - 1 : 0))
                                    // Prepare resume prompt overlay instead of starting immediately
                                    resumePromptDeck = cont.deck
                                    pendingInitialIndex = safeIndex
                                    pendingStartAction = { initialIndex in
                                        pendingInitialIndex = initialIndex
                                        gameFlowModal = .game(deck: cont.deck)
                                    }
                                    withAnimation { showResumeSheet = true }
                                })
                    .padding(.horizontal, Theme.screenMargin)
                    .padding(.bottom, 16)
                }

                // Quick Start — compact hero card
                if let deck = deckForQuickStart() {
                    PlayQuickStartCard(
                        deckTitle: deck.title ?? deck.gridTitle,
                        deckSubtitle: deck.subtitle ?? quickStartSubtitle,
                        meta: quickStartMetaWithMood(extraMinutes: deck.defaultLengthMinutes),
                        deckCategory: deck.category,
                        deckId: deck.id,
                        coverURL: deck.cover,
                        mode: currentMode,
                        vibe: vibeFilter.mood,
                        onStart: { startQuickStart() }
                    )
                    .padding(.horizontal, Theme.screenMargin)
                    .padding(.bottom, 20)
                } else {
                    QuickStartPlaceholderCard(message: "Check back soon - more content on its way.")
                        .padding(.horizontal, Theme.screenMargin)
                }
                
                // AI Deck — premium feature card (single confident surface)
                AIPremiumCard(
                    vibe: vibeFilter.mood,
                    isLocked: aiPremiumLocked,
                    onCreate: { showAICreateSheet = true },
                    onUpgrade: {
                        NotificationCenter.default.post(name: Notification.Name("ShowPremiumPaywall"), object: nil)
                    },
                    onSelectSuggestion: { suggestion in
                        aiPromptText = suggestion
                        showAIPromptSheet = true
                    }
                )
                .padding(.horizontal, Theme.screenMargin)

                // Suggested Next — smaller
//                if deckForSuggested() != nil {
//                    PlaySuggestedNextCard(deckName: suggestedDeckName,
//                                      deckSubtitle: suggestedDeckSubtitle,
//                                      meta: suggestedMetaWithMood(),
//                                      mode: currentMode,
//                                      vibe: vibeFilter.mood,
//                                      onTap: {
//                                          startSuggested()
//                                      })
//                    .padding(.horizontal, Theme.screenMargin)
//                    .padding(.bottom, Theme.verticalSpacing24)
//                }
            }
        }
        .safeAreaPadding(.bottom, 100)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .liquidGradientBackground(mode: currentMode)
        .navigationTitle(currentMode == .connect ? "Connect" : "Play")
        .navigationSubtitle(currentMode == .connect ? "One minute to align." : "One minute to spark.")
        .navigationBarTitleDisplayMode(.large)
        .animation(Motion.content, value: currentMode)
        .animation(Motion.chip, value: vibeFilter.mood)
        .fullScreenCover(item: $gameFlowModal) { modal in
            fullScreenAnyView(for: modal)
        }
        .blur(radius: (showResumeSheet || showAICreateSheet) ? 1.5 : 0)
        .allowsHitTesting(!(showResumeSheet || showAICreateSheet))
        .animation(.easeInOut(duration: 0.2), value: showResumeSheet)
        .animation(.easeInOut(duration: 0.2), value: showAICreateSheet)
        .overlay(alignment: .center) {
            if showResumeSheet {
                ZStack {
                    RadialGradient(
                        gradient: Gradient(colors: [Color.black.opacity(0.08), .clear]),
                        center: .center,
                        startRadius: 0,
                        endRadius: 800
                    )
                    .ignoresSafeArea()
                    .transition(.opacity)

                    ResumeSheetView(
                        deck: resumePromptDeck,
                        accent: Theme.accentPlum,
                        onStartOver: {
                            pendingInitialIndex = 0
                            if resumePromptDeck != nil { pendingStartAction?(0) }
                            pendingStartAction = nil
                            resumePromptDeck = nil
                            withAnimation { showResumeSheet = false }
                        },
                        onResume: {
                            if let _ = resumePromptDeck {
                                pendingStartAction?(pendingInitialIndex)
                            }
                            pendingStartAction = nil
                            resumePromptDeck = nil
                            withAnimation { showResumeSheet = false }
                        },
                        onClose: {
                            pendingStartAction = nil
                            resumePromptDeck = nil
                            withAnimation { showResumeSheet = false }
                        }
                    )
                    .padding(24)
                    .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .overlay(alignment: .center) {
            if showAICreateSheet {
                let active: ActiveSessionContext? = {
                    if let cont = continueDeckForCurrentMode() {
                        return ActiveSessionContext(
                            deckName: cont.deck.title ?? cont.deck.gridTitle,
                            current: cont.current + 1,
                            total: cont.total
                        )
                    }
                    return nil
                }()

                AICreateSheet(
                    mode: currentMode,
                    mood: vibeFilter.mood,
                    activeSession: active,
                    onSaveAndPlay: { deck, cards in
                        WarmUpPersistence.appendAIDeck(AIDeckBundle(deck: deck, cards: cards, prompt: deck.subtitle ?? ""))
                        contentStore.cacheCards(cards, for: deck.id)
                        showToast("Saved — \(deck.title ?? deck.gridTitle)")

                        // Close overlay
                        withAnimation(.easeInOut(duration: 0.18)) { showAICreateSheet = false }

                        // Start game
                        pendingInitialIndex = 0
                        gameFlowModal = .game(deck: deck)
                    },
                    onSaveToLibrary: { deck, cards in
                        WarmUpPersistence.appendAIDeck(AIDeckBundle(deck: deck, cards: cards, prompt: deck.subtitle ?? ""))
                        contentStore.cacheCards(cards, for: deck.id)
                        showToast("Saved — \(deck.title ?? deck.gridTitle)")
                    },
                    onResumeCurrent: {
                        withAnimation(.easeInOut(duration: 0.18)) { showAICreateSheet = false }
                        if let cont = continueDeckForCurrentMode() {
                            pendingInitialIndex = cont.current
                            gameFlowModal = .game(deck: cont.deck)
                        }
                    },
                    onDismiss: {
                        withAnimation(.easeInOut(duration: 0.18)) { showAICreateSheet = false }
                    }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.98)))
                .zIndex(999)
            }
        }
        .overlay(alignment: .bottom) {
            if let msg = toastMessage {
                ToastBanner(message: msg)
                    .padding(.bottom, 20)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: toastMessage != nil)
//        Removed .sheet(isPresented: $showAICreateSheet) { ... } block as per instructions

        .onChange(of: decksCount) { oldValue, newValue in
            #if DEBUG
            print("[PlayView] Decks count changed: \(oldValue) -> \(newValue)")
            logDeckMoodStatus(for: currentMode)
            #endif
        }
        .onChange(of: vibeRaw) { oldValue, newValue in
            let vm = VibeMode(rawValue: newValue) ?? .connect
            let newMode: Mode = (vm == .connect ? .connect : .play)
            if selectedMode != newMode {
                selectedMode = newMode
                vibeFilter.mood = persistedVibe(for: newMode)
            }
        }
        .onAppear {
            let vm = VibeMode(rawValue: vibeRaw) ?? .connect
            selectedMode = (vm == .connect ? .connect : .play)
            vibeFilter.mode = (selectedMode == .connect ? .connect : .play)
            vibeFilter.mood = persistedVibe(for: selectedMode)
        }
        .onChange(of: selectedMode) { _, newValue in
            vibeFilter.mode = (newValue == .connect ? .connect : .play)
        }
        .task {
            await contentStore.preloadAll()
        }
    }

    private func showToast(_ message: String) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        toastMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { toastMessage = nil }
    }
}

private extension PlayView {
    private func fullScreenAnyView(for modal: GameFlowModal) -> AnyView {
        switch modal {
        case .setup(let deck):
            let view = ModernPlayerSetupView(
                deck: deck,
                initialPlayerCount: {
                    let saved = WarmUpPersistence.loadPlayers()
                    return max(2, min(8, saved.isEmpty ? 2 : saved.count))
                }(),
                initialPlayerNames: {
                    let saved = WarmUpPersistence.loadPlayers()
                    return saved.isEmpty ? ["You", "Partner"] : saved.map { $0.name }
                }(),
                initialGenders: {
                    let saved = WarmUpPersistence.loadPlayers()
                    return saved.isEmpty ? [.undisclosed, .undisclosed] : saved.map { $0.gender }
                }(),
                onDone: { newPlayers in
                    // Persist defaults and transition to GAME using available cards (cache or local)
                    Task {
                        WarmUpPersistence.savePlayers(newPlayers)

                        // Prefer existing cache/local cards
                        let readyLocal = deckCardsCache[deck.id] ?? cards(for: deck)

                        // If empty, fetch remote detail before presenting the game
                        let finalCards: [CardModel]
                        if readyLocal.isEmpty {
                            let fetched = await ensureCards(for: deck)
                            finalCards = fetched
                        } else {
                            finalCards = readyLocal
                        }

                        await MainActor.run {
                            playersForGame = newPlayers
                            if deckCardsCache[deck.id] == nil && !finalCards.isEmpty {
                                deckCardsCache[deck.id] = finalCards
                            }
                            if !finalCards.isEmpty {
                                contentStore.cacheCards(finalCards, for: deck.id)
                            }
                            gameFlowModal = .game(deck: deck)
                        }
                    }
                }
            )
            .onAppear { print("[PlayView] Presenting SETUP for deckId=\(deck.id)") }
            return AnyView(view)
        case .game(let deck):
            return gameBranchAnyView(for: deck)
        }
    }

    private func gameBranchAnyView(for deck: DeckModel) -> AnyView {
        // Prefer shared cache from ContentStore
        if let shared = contentStore.cachedCards(for: deck.id), !shared.isEmpty {
            let baseIndex = (pendingInitialIndex > 0 ? pendingInitialIndex : savedTopIndex(for: deck.id))
            let initialIndex = max(0, min(baseIndex, max(shared.count - 1, 0)))
            let displayCards = shared.filter { ($0.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false }
            let view = SimpleCardRunnerView(deck: deck, cards: displayCards, startIndex: initialIndex)
            print("[PlayView] Presenting GAME (shared cache) for deckId=\(deck.id) readyCount=\(shared.count) displayCount=\(displayCards.count) baseIndex=\(baseIndex) initialIndex=\(initialIndex)")
            return AnyView(view)
        }

        let customCards = overrideCards[deck.id]
        let cached = deckCardsCache[deck.id]
        let local = cards(for: deck)
        let readyCards: [CardModel] = customCards ?? cached ?? local

        let displayCards: [CardModel] = readyCards.filter { card in
            if let t = card.text { return !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            return false
        }

        if !displayCards.isEmpty {
            let baseIndex = (pendingInitialIndex > 0 ? pendingInitialIndex : savedTopIndex(for: deck.id))
            let initialIndex = max(0, min(baseIndex, max(displayCards.count - 1, 0)))

            // Temporary: route to SimpleCardRunnerView to isolate gameplay issues
            if let cached = deckCardsCache[deck.id], !cached.isEmpty {
                let displayCards = cached.filter { ($0.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false }
                let view = SimpleCardRunnerView(deck: deck, cards: displayCards, startIndex: initialIndex)
                print("[PlayView] Presenting GAME for deckId=\(deck.id) readyCount=\(cached.count) displayCount=\(displayCards.count) baseIndex=\(baseIndex) initialIndex=\(initialIndex)")
                return AnyView(view)
            }

            // Temporary: route to SimpleCardRunnerView to isolate gameplay issues
            let displayCards = local.filter { ($0.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false }
            let view = SimpleCardRunnerView(deck: deck, cards: displayCards, startIndex: initialIndex)
            print("[PlayView] Presenting GAME for deckId=\(deck.id) readyCount=\(readyCards.count) displayCount=\(displayCards.count) baseIndex=\(baseIndex) initialIndex=\(initialIndex)")
            return AnyView(view)
        } else {
            return AnyView(loadingView(for: deck))
        }
    }

    private func loadingView(for deck: DeckModel) -> some View {
        VStack(spacing: Theme.verticalSpacing16) {
            ProgressView().progressViewStyle(CircularProgressViewStyle(tint: Theme.accent))
            Text("Loading cards...").font(Theme.secondaryFont).foregroundColor(.secondary)
        }
        .padding(16)
        .glassEffect(.regular, in: .rect(cornerRadius: Theme.cornerRadiusCard))
        .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous).stroke(Color.white.opacity(0.20), lineWidth: 1))
        .shadow(color: .black.opacity(0.04), radius: 28, y: 14)
        .padding(Theme.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .onAppear { print("[PlayView] Presenting GAME (loading cards) for deckId=\(deck.id)") }
        .task {
            print("[PlayView] ensureCards(task): start deckId=\(deck.id)")
            _ = await ensureCards(for: deck)
            print("[PlayView] ensureCards(task): done deckId=\(deck.id)")
        }
    }
}

// MARK: - Quick Start Card
private struct PlayQuickStartCard: View {
    var deckTitle: String
    var deckSubtitle: String?
    var meta: [String]
    var deckCategory: String?
    var deckId: String
    var coverURL: String?
    var mode: Mode
    var vibe: Vibe
    var onStart: () -> Void

    private var primaryTint: Color {
        switch mode {
        case .connect:
            switch vibe {
            case .warm: return Theme.accentSun
            case .balanced: return Theme.accentPlum
            case .deep: return Theme.accentTwilight
            default: return Theme.accent
            }
        case .play:
            switch vibe {
            case .flirty: return Theme.accentSupport
            case .bold: return Theme.accentOrange
            case .spicy: return Theme.accentChili
            default: return Theme.accent
            }
        }
    }
    
    private var metaPills: [String] {
        return meta.map { token in
            var t = token
            // Non-breaking for known tokens
            // Players
            t = t.replacingOccurrences(of: "2 players", with: "2\u{00A0}players")
            // Long-term (preserve casing variants)
            t = t.replacingOccurrences(of: "Long-Term", with: "Long\u{2011}Term")
            t = t.replacingOccurrences(of: "Long-term", with: "Long\u{2011}term")
            t = t.replacingOccurrences(of: "long-term", with: "long\u{2011}term")
            // Minutes (handle hyphen and en dash variants)
            t = t.replacingOccurrences(of: "10 min", with: "10\u{00A0}min")
            t = t.replacingOccurrences(of: "5-10 min", with: "5\u{2011}10\u{00A0}min")
            t = t.replacingOccurrences(of: "5–10 min", with: "5\u{2011}10\u{00A0}min")
            return t
        }
    }

    @ViewBuilder
    private func PillsView(_ pills: [String]) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                ForEach(pills, id: \.self) { text in
                    MetaPill(text: text, systemImage: nil, font: .caption.weight(.semibold))
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            .fixedSize(horizontal: true, vertical: false)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(pills, id: \.self) { text in
                        MetaPill(text: text, systemImage: nil, font: .caption.weight(.semibold))
                    }
                }
                .padding(.vertical, 2)
                .padding(.trailing, 6)
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(spacing: 8) {
                let sparkIcon: Image = Image(systemName: "sparkles")
                sparkIcon
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Quick Start")
                    .font(.callout.weight(.semibold))
                    .foregroundColor(.primary)
                Spacer()
                GlassBadge(text: "Recommended")
            }

            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    // Title
                    Text(deckTitle)
                        .font(Theme.sectionFont)
                        .fontWeight(.black)
                        .contentTransition(.opacity)
                        .id(vibe.rawValue)
                        .animation(.easeInOut(duration: 0.18), value: vibe)
                        .foregroundColor(.primary)

                    // Subtitle
                    if let deckSubtitle, !deckSubtitle.isEmpty {
                        Text(deckSubtitle)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .opacity(0.9)
                    }

                    // Single time pill with icon instead of meta pills
                    if let time = meta.first {
                        MetaPill(text: time, systemImage: "clock", font: .caption.weight(.bold))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Group {
                    if let coverURL, !coverURL.isEmpty {
                        DeckCoverView(deckId: deckId, corner: 16, remoteURL: coverURL)
                    } else {
                        GradientEmblem(seed: deckId)
                    }
                }
                .frame(width: 78, height: 78)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            Button(action: {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onStart()
            }) {
                let startText: Text = Text("Start").font(Theme.sectionFont)
                let playIcon: Image = Image(systemName: "play.fill")
                let iconView = playIcon.font(.callout.weight(.semibold))
                HStack(spacing: 8) {
                    iconView
                    startText
                }
                .frame(maxWidth: .infinity)
                .foregroundStyle(Color.primary)
            }
            .buttonStyle(PrimaryGlassCTA())
        }
        .padding(26)
        .glassEffect(.regular, in: .rect(cornerRadius: Theme.cornerRadiusCard))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous)
                .stroke(Color.white.opacity(0.20), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 28, y: 14)
    }
}

// MARK: - Quick Start Placeholder
private struct QuickStartPlaceholderCard: View {
    var message: String
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles").font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Quick Start")
                    .font(.title3.weight(.semibold))
                    .foregroundColor(.primary)
                Spacer()
            }
            Text(message)
                .font(Theme.secondaryFont)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .glassEffect(.regular, in: .rect(cornerRadius: Theme.cornerRadiusCard))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous)
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.02), radius: 18, y: 9)
    }
}

// MARK: - Suggested Next Card
private struct PlaySuggestedNextCard: View {
    var deckName: String
    var deckSubtitle: String?
    var meta: [String]
    var mode: Mode
    var vibe: Vibe
    
    private var metaPills: [String] {
        return meta.map { token in
            var t = token
            t = t.replacingOccurrences(of: "2 players", with: "2\u{00A0}players")
            t = t.replacingOccurrences(of: "10 min", with: "10\u{00A0}min")
            t = t.replacingOccurrences(of: "5-10 min", with: "5\u{2011}10\u{00A0}min")
            t = t.replacingOccurrences(of: "5–10 min", with: "5\u{2011}10\u{00A0}min")
            return t
        }
    }

    @ViewBuilder
    private func PillsView(_ pills: [String]) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                ForEach(pills, id: \.self) { text in
                    MetaPill(text: text, systemImage: nil, font: .caption.weight(.semibold))
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            .fixedSize(horizontal: true, vertical: false)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(pills, id: \.self) { text in
                        MetaPill(text: text, systemImage: nil, font: .caption.weight(.semibold))
                    }
                }
                .padding(.vertical, 2)
                .padding(.trailing, 6)
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Suggested Next")
                .font(.title3.weight(.semibold))
                .foregroundColor(.primary)
            
            Button(action: onTap) {
                HStack(spacing: 8) {
                    DeckCoverMini(seed: deckName, mode: mode == .connect ? "connect" : "play", vibe: vibe.rawValue)
                        .frame(width: 54, height: 54)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(deckName)
                            .font(.headline)
                            .foregroundColor(.primary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .layoutPriority(1)
                        Text(deckSubtitle ?? "Turn it up a notch.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                        
                        PillsView(metaPills)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Spacer()
                    ZStack {
                        Circle().fill(.thinMaterial)
                            .overlay(Circle().stroke(Color.white.opacity(0.16), lineWidth: 1))
                            .frame(width: 28, height: 28)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundColor(BrandColors.accent)
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .liquidGlass(.card, radius: Theme.cornerRadiusCard)
    }
    
    var onTap: () -> Void
}

// MARK: - Helpers for deck selection
extension PlayView {
    private func savedTopIndex(for deckId: String) -> Int {
        guard let data = deckProgressRaw.data(using: .utf8), let dict = try? JSONDecoder().decode([String:Int].self, from: data) else { return 0 }
        return dict[deckId] ?? 0
    }

    private func saveTopIndex(_ index: Int, for deckId: String) {
        var dict: [String:Int] = [:]
        if let data = deckProgressRaw.data(using: .utf8), let existing = try? JSONDecoder().decode([String:Int].self, from: data) {
            dict = existing
        }
        dict[deckId] = index
        if let data = try? JSONEncoder().encode(dict), let str = String(data: data, encoding: .utf8) {
            deckProgressRaw = str
        }
    }

    private func moodValue(of deck: DeckModel) -> String? {
        // Prefer direct model property; JSON provides a top-level "mood" string on decks
        return deck.mood
    }

    private func anyDeckHasMood(for mode: Mode) -> Bool {
        let all = decksIndex
        let modeRaw = (mode == .connect ? VibeMode.connect.rawValue : VibeMode.play.rawValue)
        return all.contains { $0.vibe == modeRaw && moodValue(of: $0) != nil }
    }

    #if DEBUG
    private func logDeckMoodStatus(for mode: Mode) {
        let all = decksIndex
        let modeRaw = (mode == .connect ? VibeMode.connect.rawValue : VibeMode.play.rawValue)
        let decks = all.filter { $0.vibe == modeRaw }
        let withMood: [(DeckModel, String)] = decks.compactMap { deck in
            if let m = moodValue(of: deck) { return (deck, m) }
            return nil
        }
        let withoutMood = decks.filter { moodValue(of: $0) == nil }
        let moodSet = Set(withMood.map { $0.1 })

        print("[PlayView] Deck mood audit for mode=\(modeRaw): total=\(decks.count), withMood=\(withMood.count), withoutMood=\(withoutMood.count), moods=\(Array(moodSet))")
        for (deck, m) in withMood {
            let name = deck.title ?? deck.gridTitle
            let vibeString = deck.vibe ?? "nil"
            print("[PlayView]  • withMood deck id=\(deck.id) name=\(name) vibe=\(vibeString) mood=\(m)")
        }
        for deck in withoutMood {
            let name = deck.title ?? deck.gridTitle
            let vibeString = deck.vibe ?? "nil"
            print("[PlayView]  • withoutMood deck id=\(deck.id) name=\(name) vibe=\(vibeString)")
        }
    }
    #endif

    private func currentSuggestedID(for mode: Mode, vibe: Vibe) -> String? {
        let raw = (mode == .connect) ? currentSuggestedConnectRaw : currentSuggestedPlayRaw
        guard let data = raw.data(using: .utf8), let dict = try? JSONDecoder().decode([String:String].self, from: data) else { return nil }
        return dict[vibe.rawValue]
    }

    private func setCurrentSuggestedID(_ id: String, for mode: Mode, vibe: Vibe) {
        let isConnect = (mode == .connect)
        let raw = isConnect ? currentSuggestedConnectRaw : currentSuggestedPlayRaw
        var dict: [String:String] = [:]
        if let data = raw.data(using: .utf8), let d = try? JSONDecoder().decode([String:String].self, from: data) {
            dict = d
        }
        dict[vibe.rawValue] = id
        if let data = try? JSONEncoder().encode(dict), let str = String(data: data, encoding: .utf8) {
            if isConnect { currentSuggestedConnectRaw = str } else { currentSuggestedPlayRaw = str }
        }
    }

    private func clearCurrentSuggestedID(for mode: Mode, vibe: Vibe) {
        let isConnect = (mode == .connect)
        let raw = isConnect ? currentSuggestedConnectRaw : currentSuggestedPlayRaw
        var dict: [String:String] = [:]
        if let data = raw.data(using: .utf8), let d = try? JSONDecoder().decode([String:String].self, from: data) {
            dict = d
        }
        dict.removeValue(forKey: vibe.rawValue)
        if let data = try? JSONEncoder().encode(dict), let str = String(data: data, encoding: .utf8) {
            if isConnect { currentSuggestedConnectRaw = str } else { currentSuggestedPlayRaw = str }
        }
    }

    private func currentSuggestedDict(for mode: Mode) -> [String:String] {
        let raw = (mode == .connect) ? currentSuggestedConnectRaw : currentSuggestedPlayRaw
        if let data = raw.data(using: .utf8), let dict = try? JSONDecoder().decode([String:String].self, from: data) {
            return dict
        }
        return [:]
    }

    private func allCurrentSuggestedIDs(for mode: Mode) -> Set<String> {
        let raw = (mode == .connect) ? currentSuggestedConnectRaw : currentSuggestedPlayRaw
        guard let data = raw.data(using: .utf8), let dict = try? JSONDecoder().decode([String:String].self, from: data) else { return [] }
        return Set(dict.values)
    }

    private func completedDeckIDs(for mode: Mode) -> Set<String> {
        let raw = (mode == .connect) ? completedConnectIDsRaw : completedPlayIDsRaw
        if let data = raw.data(using: .utf8), let arr = try? JSONDecoder().decode([String].self, from: data) {
            return Set(arr)
        }
        return []
    }

    private func markDeckCompleted(_ id: String, for mode: Mode, maxCount: Int = 20) {
        let isConnect = (mode == .connect)
        let raw = isConnect ? completedConnectIDsRaw : completedPlayIDsRaw
        var arr: [String] = []
        if let data = raw.data(using: .utf8), let a = try? JSONDecoder().decode([String].self, from: data) {
            arr = a
        }
        arr.removeAll { $0 == id }
        arr.insert(id, at: 0)
        if arr.count > maxCount { arr = Array(arr.prefix(maxCount)) }
        if let data = try? JSONEncoder().encode(arr), let str = String(data: data, encoding: .utf8) {
            if isConnect { completedConnectIDsRaw = str } else { completedPlayIDsRaw = str }
        }
    }

    private func recentDeckIDs(for mode: Mode) -> [String] {
        let raw = (mode == .connect) ? recentConnectIDsRaw : recentPlayIDsRaw
        if let data = raw.data(using: .utf8), let arr = try? JSONDecoder().decode([String].self, from: data) {
            return arr
        }
        return []
    }

    private func saveRecentDeckID(_ id: String, for mode: Mode, maxCount: Int = 5) {
        var arr = recentDeckIDs(for: mode).filter { $0 != id }
        arr.insert(id, at: 0)
        if arr.count > maxCount { arr = Array(arr.prefix(maxCount)) }
        if let data = try? JSONEncoder().encode(arr), let str = String(data: data, encoding: .utf8) {
            if mode == .connect { recentConnectIDsRaw = str } else { recentPlayIDsRaw = str }
        }
    }
    
    private func indexFor(vibe: Vibe, in mode: Mode) -> Int {
        switch mode {
        case .connect:
            switch vibe {
            case .warm: return 0
            case .balanced: return 1
            case .deep: return 2
            default: return 0
            }
        case .play:
            switch vibe {
            case .flirty: return 0
            case .bold: return 1
            case .spicy: return 2
            default: return 0
            }
        }
    }

    private func currentQuickStartID(for mode: Mode, vibe: Vibe) -> String? {
        let raw = (mode == .connect) ? quickStartLockedConnectRaw : quickStartLockedPlayRaw
        guard let data = raw.data(using: .utf8), let dict = try? JSONDecoder().decode([String:String].self, from: data) else { return nil }
        return dict[vibe.rawValue]
    }

    private func setCurrentQuickStartID(_ id: String, for mode: Mode, vibe: Vibe) {
        let isConnect = (mode == .connect)
        let raw = isConnect ? quickStartLockedConnectRaw : quickStartLockedPlayRaw
        var dict: [String:String] = [:]
        if let data = raw.data(using: .utf8), let d = try? JSONDecoder().decode([String:String].self, from: data) {
            dict = d
        }
        dict[vibe.rawValue] = id
        if let data = try? JSONEncoder().encode(dict), let str = String(data: data, encoding: .utf8) {
            if isConnect { quickStartLockedConnectRaw = str } else { quickStartLockedPlayRaw = str }
        }
    }

    private func clearCurrentQuickStartID(for mode: Mode, vibe: Vibe) {
        let isConnect = (mode == .connect)
        let raw = isConnect ? quickStartLockedConnectRaw : quickStartLockedPlayRaw
        var dict: [String:String] = [:]
        if let data = raw.data(using: .utf8), let d = try? JSONDecoder().decode([String:String].self, from: data) {
            dict = d
        }
        dict.removeValue(forKey: vibe.rawValue)
        if let data = try? JSONEncoder().encode(dict), let str = String(data: data, encoding: .utf8) {
            if isConnect { quickStartLockedConnectRaw = str } else { quickStartLockedPlayRaw = str }
        }
    }

    private func allQuickStartLockedIDs(for mode: Mode) -> Set<String> {
        let raw = (mode == .connect) ? quickStartLockedConnectRaw : quickStartLockedPlayRaw
        if let data = raw.data(using: .utf8), let dict = try? JSONDecoder().decode([String:String].self, from: data) {
            return Set(dict.values)
        }
        return []
    }
    
    private func quickStartMetaWithMood(extraMinutes: Int?) -> [String] {
        var meta = quickStartMeta
        if let m = extraMinutes { meta = ["\(m) min"] }
        return meta
    }
    
    private func suggestedMetaWithMood() -> [String] {
        return suggestedMeta
    }
    
    private func deckForQuickStart() -> DeckModel? {
        // Strict vibe + mood matching only
        let all = decksIndex
        let modeRaw = (currentMode == .connect ? VibeMode.connect.rawValue : VibeMode.play.rawValue)
        let moodRaw = vibeFilter.mood.rawValue.lowercased()

        #if DEBUG
        print("[PlayView] deckForQuickStart (STRICT ONLY) start: mode=\(modeRaw) mood=\(moodRaw) totalDecks=\(all.count)")
        #endif

        if let lockedID = currentQuickStartID(for: currentMode, vibe: vibeFilter.mood),
           let locked = all.first(where: { $0.id == lockedID && $0.vibe == modeRaw && (moodValue(of: $0)?.lowercased() == moodRaw) }) {
            #if DEBUG
            let name = locked.title ?? locked.gridTitle
            print("[PlayView] deckForQuickStart using LOCKED strict match id=\(locked.id) name=\(name)")
            #endif
            return locked
        }

        let strictMatches = all.filter { $0.vibe == modeRaw && (moodValue(of: $0)?.lowercased() == moodRaw) }
        #if DEBUG
        print("[PlayView] deckForQuickStart strictMatches=\(strictMatches.count)")
        #endif
        if let first = strictMatches.first {
            #if DEBUG
            let name = first.title ?? first.gridTitle
            print("[PlayView] deckForQuickStart selected STRICT id=\(first.id) name=\(name)")
            #endif
            return first
        }

        #if DEBUG
        print("[PlayView] deckForQuickStart no strict match found")
        #endif
        return nil
    }

    private func deckForSuggested() -> DeckModel? {
        // Strict vibe + mood matching only, and exclude the Quick Start deck
        let all = decksIndex
        let modeRaw = (currentMode == .connect ? VibeMode.connect.rawValue : VibeMode.play.rawValue)
        let moodRaw = vibeFilter.mood.rawValue.lowercased()
        let quickStartID = deckForQuickStart()?.id

        #if DEBUG
        print("[PlayView] deckForSuggested (STRICT ONLY) start: mode=\(modeRaw) mood=\(moodRaw) totalDecks=\(all.count) quickStartID=\(quickStartID ?? "none")")
        #endif

        if let lockedID = currentSuggestedID(for: currentMode, vibe: vibeFilter.mood),
           let locked = all.first(where: { $0.id == lockedID && $0.vibe == modeRaw && (moodValue(of: $0)?.lowercased() == moodRaw) }) {
            if locked.id != quickStartID {
                #if DEBUG
                let name = locked.title ?? locked.gridTitle
                print("[PlayView] deckForSuggested using LOCKED strict match id=\(locked.id) name=\(name)")
                #endif
                return locked
            }
        }

        let strictMatches = all.filter { $0.vibe == modeRaw && (moodValue(of: $0)?.lowercased() == moodRaw) && ($0.id != quickStartID) }
        #if DEBUG
        print("[PlayView] deckForSuggested strictMatches=\(strictMatches.count)")
        #endif
        if let first = strictMatches.first {
            #if DEBUG
            let name = first.title ?? first.gridTitle
            print("[PlayView] deckForSuggested selected STRICT id=\(first.id) name=\(name)")
            #endif
            return first
        }

        #if DEBUG
        print("[PlayView] deckForSuggested no strict match found")
        #endif
        return nil
    }

    private func generateAIDeck() {
        let deckId = UUID().uuidString
        let titleBase = aiPromptText.trimmingCharacters(in: .whitespacesAndNewlines)
        let deckTitle = titleBase.isEmpty ? "AI: Custom Deck" : "AI: \(titleBase)"
        let vibeRaw = (currentMode == .connect ? VibeMode.connect.rawValue : VibeMode.play.rawValue)
        let moodRaw = vibeFilter.mood.rawValue.lowercased()
        let aiDeck = DeckModel(
            id: deckId,
            title: deckTitle,
            subtitle: "Generated from your prompt",
            vibe: vibeRaw,
            mood: moodRaw,
            category: "AI",
            cover: nil,
            defaultLengthMinutes: 10,
            pacingProfile: nil,
            cardIds: nil,
            displayTitle: nil
        )
        // Generate placeholder cards derived from the prompt
        let base = titleBase.isEmpty ? "Prompt" : titleBase
        let count = 12
        var generated: [CardModel] = []
        for i in 1...count {
            let text = "\(base): idea \(i)"
            generated.append(CardModel(
                id: UUID().uuidString,
                deckId: deckId,
                type: "prompt",
                intensity: (i % 3) + 1,
                tags: ["ai"],
                text: text
            ))
        }
        overrideCards[deckId] = generated
        
        // Persist in AI favorites
        WarmUpPersistence.appendAIDeck(AIDeckBundle(deck: aiDeck, cards: generated, prompt: titleBase))
        
        aiPromptText = ""
        showAIPromptSheet = false
        gameFlowModal = .game(deck: aiDeck)
    }
}

// MARK: - Continue Row
struct ContinueRow: View {
    var deck: DeckModel
    var current: Int
    var total: Int
    var tint: Color
    var onContinue: () -> Void

    @State private var progressFill: CGFloat = 0

    private var currentDisplay: Int { max(1, current + 1) }
    private var remaining: Int { max(0, total - currentDisplay) }
    private var progress: CGFloat {
        guard total > 0 else { return 0 }
        return CGFloat(currentDisplay) / CGFloat(total)
    }

    var body: some View {
        HStack(spacing: 12) {
            // Cover thumbnail
            Group {
                DeckCoverView(deckId: deck.id, corner: 12, remoteURL: deck.cover)
            }
            .frame(width: 56, height: 56)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            // Middle content
            VStack(alignment: .leading, spacing: 4) {
                // Small label line
                HStack(spacing: 6) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text("Continue")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                // Deck title
                Text(deck.title ?? deck.gridTitle)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.tail)

                // Subtitle with counts
                Text("\(currentDisplay) of \(max(total, 1)) • \(remaining) left")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                // Thin progress bar
                GeometryReader { geo in
                    let w = geo.size.width
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.18))
                        Capsule()
                            .fill(Color.white.opacity(0.55))
                            .frame(width: max(0, min(w, w * progressFill)))
                            .animation(.easeOut(duration: 0.35), value: progressFill)
                    }
                }
                .frame(height: 4)
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Play action button
            GlassPlayButton(tint: .white, diameter: 48, action: onContinue)
        }
        .padding(12)
        .liquidGlass(.card, radius: Theme.cornerRadiusCard)
        .contentShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous))
        .onTapGesture { onContinue() }
        .onAppear {
            progressFill = 0
            let target = progress
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                withAnimation(.easeOut(duration: 0.35)) { progressFill = target }
            }
        }
    }
}

// Inserted PlayPressEffectStyle button style here
private struct PlayPressEffectStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .opacity(configuration.isPressed ? 0.96 : 1.0)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

// MARK: - Gradient Emblem (cover fallback)
private struct GradientEmblem: View {
    var seed: String
    var body: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(LinearGradient(colors: [Color.purple.opacity(0.6), Color.blue.opacity(0.6), Color.cyan.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(
                Image(systemName: "sparkles")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white.opacity(0.9))
            )
    }
}

// MARK: - Glass Badge (lightweight)
// MARK: - Glass Badge (air glass)
private struct GlassBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.primary.opacity(0.70)) // stronger than .secondary
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(Capsule().fill(Color.white.opacity(0.08))) // lift
                    .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
                    .overlay( // specular sheen
                        LinearGradient(
                            colors: [Color.white.opacity(0.35), .clear],
                            startPoint: .topLeading,
                            endPoint: .center
                        )
                        .blendMode(.screen)
                        .clipShape(Capsule())
                    )
            )
    }
}


// Removed // MARK: - Unified Glass Surface block and related code.

// MARK: - AI Premium Card
struct AIPremiumCard: View {
    var vibe: Vibe
    var isLocked: Bool
    var onCreate: () -> Void
    var onUpgrade: () -> Void
    var onSelectSuggestion: (String) -> Void

    private var badgeText: String { isLocked ? "PRO" : "New" }

    private var suggestions: [String] {
        switch vibe {
        case .warm: return ["Date night check-in", "Gratitude prompts", "Soft conversation"]
        case .balanced: return ["Thoughtful questions", "Weekly sync", "Reflect & plan"]
        case .deep: return ["Vulnerable talk", "Life goals", "Values & meaning"]
        case .flirty: return ["Flirty Qs", "Truth or dare (light)", "Spice it up"]
        case .bold: return ["Bold dares", "Saucy truths", "Double or nothing"]
        case .spicy: return ["Spicy dares", "After dark", "No-holds-barred"]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("AI Deck")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)
                GlassBadge(text: badgeText)
                Spacer()
            }

            Text("Create a custom deck in seconds — tailored to your vibe.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .opacity(0.85)

            // suggestion chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(suggestions, id: \.self) { hint in
                        Button(action: { onSelectSuggestion(hint) }) {
                            Text(hint)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule()
                                        .fill(.thinMaterial)
                                        .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
                                )
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.primary)
                    }
                }
            }

            HStack {
                Button {
                    if isLocked { onUpgrade() } else { onCreate() }
                } label: {
                    HStack(spacing: 8) {
                        AnimatedAIGradientIcon(systemName: "wand.and.stars", font: .headline)
                        AnimatedAIGradientText("Create with AI", font: .headline)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryGlassCTA())
                .opacity(isLocked ? 0.85 : 0.95)
            }
        }
        .padding(16)
        .glassEffect(.regular, in: .rect(cornerRadius: Theme.cornerRadiusCard))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous)
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.02), radius: 18, y: 9)
    }
}

// MARK: - Continue helper
extension PlayView {
    private func continueDeckForCurrentMode() -> (deck: DeckModel, current: Int, total: Int)? {
        let modeRaw = (currentMode == .connect ? VibeMode.connect.rawValue : VibeMode.play.rawValue)
        var decks = decksIndex.filter { $0.vibe == modeRaw }

        // Add AI decks matching current mode and mood
        let aiItems = aiStore.asDeckModels().map { $0.deck }
        let aiMatches = aiItems.filter {
            ($0.vibe ?? "") == modeRaw &&
            ($0.mood ?? "") == vibeFilter.mood.rawValue.lowercased()
        }
        decks.insert(contentsOf: aiMatches, at: 0)

        for deck in decks {
            let savedIdx = savedTopIndex(for: deck.id)
            let sessionIdx = SessionStore.activeSession(for: deck.id)?.currentIndex
            let idx = max(savedIdx, sessionIdx ?? -1)
            // Updated line here to prefer deck.cardIds count first
            let total = (deck.cardIds?.count) ?? deckCardsCache[deck.id]?.count ?? cards(for: deck).count
            // Show resume only when strictly in-progress: started (>= 0) but not at last card (< total - 1)
            if total > 0 && idx >= 0 && idx < (total - 1) {
                return (deck, idx, total)
            }
        }
        return nil
    }
}

private struct AnimatedAIGradientText: View {
    let title: String
    let font: Font
    @State private var animate = false
    init(_ title: String, font: Font) {
        self.title = title
        self.font = font
    }

    var body: some View {
        let gradient = LinearGradient(colors: [Color.purple, Color.blue, Color.cyan, Color.purple], startPoint: animate ? .trailing : .leading, endPoint: animate ? .leading : .trailing)
        let titleText = Text(title).font(font)
        titleText
            .overlay(gradient)
            .mask(titleText)
            .onAppear {
                withAnimation(.linear(duration: 3).repeatForever(autoreverses: true)) {
                    animate = true
                }
            }
    }
}

private struct AnimatedAIGradientIcon: View {
    let systemName: String
    let font: Font
    @State private var animate = false

    var body: some View {
        let gradient = LinearGradient(colors: [Color.purple, Color.blue, Color.cyan, Color.purple], startPoint: animate ? .trailing : .leading, endPoint: animate ? .leading : .trailing)
        let baseIcon = Image(systemName: systemName).font(font)
        baseIcon
            .overlay(gradient)
            .mask(baseIcon)
            .onAppear {
                withAnimation(.linear(duration: 3).repeatForever(autoreverses: true)) {
                    animate = true
                }
            }
    }
}

private struct ToastBanner: View {
    var message: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.headline)
                .foregroundStyle(Theme.accent)
            Text(message)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: .capsule)
        .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
    }
}

