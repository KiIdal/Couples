import Foundation
import SwiftUI
import UIKit

/// Global design tokens for spacing, color, corner radius, and font style.
struct Theme {
    // Safe brand color resolver with fallback
    private static func brandColor(_ name: String, fallback: Color) -> Color {
        #if canImport(UIKit)
        if let uiColor = UIColor(named: name) {
            return Color(uiColor)
        }
        #endif
        return fallback
    }

    static let screenMargin: CGFloat = 20
    static let cardPadding: CGFloat = 20
    static let verticalSpacing8: CGFloat = 8
    static let verticalSpacing12: CGFloat = 12
    static let verticalSpacing16: CGFloat = 16
    static let verticalSpacing24: CGFloat = 24

    static let cornerRadiusSmall: CGFloat = 16
    static let cornerRadiusCard: CGFloat = 28

    static let accent: Color = Theme.brandColor("AccentBrand", fallback: .purple)
    static let accentSupport: Color = Theme.brandColor("AccentPeach", fallback: .orange)
    static let accentSun: Color = Theme.brandColor("AccentSun", fallback: Color(hue: 0.12, saturation: 0.78, brightness: 0.98))
    static let accentPlum: Color = Theme.brandColor("AccentPlum", fallback: Color(hue: 0.78, saturation: 0.46, brightness: 0.82))
    static let accentFire: Color = Theme.brandColor("AccentFire", fallback: Color(hue: 0.02, saturation: 0.86, brightness: 0.98))

    static let accentTwilight: Color = Theme.brandColor("AccentTwilight", fallback: Color(hue: 0.70, saturation: 0.50, brightness: 0.90))
    static let accentChili: Color = Theme.brandColor("AccentChili", fallback: Color(hue: 0.01, saturation: 0.88, brightness: 0.96))
    static let accentOrange: Color = Theme.brandColor("AccentOrange", fallback: Color(hue: 0.08, saturation: 0.92, brightness: 0.98))

    static let cardSurface: Material = .ultraThinMaterial
    static let cardBorder: Color = Color.white.opacity(0.13)
    static let cardShadow: Color = Color.black.opacity(0.11)

    static let titleFont: Font = .largeTitle.bold()
    static let sectionFont: Font = .title3.weight(.semibold)
    static let bodyFont: Font = .body
    static let secondaryFont: Font = .callout
    static let metadataFont: Font = .caption.weight(.semibold)
}

typealias Deck = DeckModel

struct DecksView: View {
    @EnvironmentObject var contentStore: ContentStore
    
    @AppStorage("vibeMode") private var vibeRaw: String = VibeMode.connect.rawValue
    @AppStorage("deckProgressById") private var deckProgressRaw: String = "{}"
    @AppStorage("subVibe_connect") private var subVibeConnectRaw: String = Vibe.warm.rawValue
    @AppStorage("subVibe_play") private var subVibePlayRaw: String = Vibe.flirty.rawValue
    @AppStorage("aiPremiumLocked") private var aiPremiumLocked: Bool = false

    private var vibe: VibeMode { VibeMode(rawValue: vibeRaw) ?? .connect }

    @AppStorage("completedDeckIDs_connect") private var completedConnectIDsRaw: String = "[]"
    @AppStorage("completedDeckIDs_play") private var completedPlayIDsRaw: String = "[]"
    @State private var showAIPromptSheet: Bool = false
    @State private var showAICreateSheet: Bool = false
    @State private var aiPromptText: String = ""
    @State private var sortOption: SortOption = .recommended
    
    @State private var selectedMode: Mode = .connect
    @State private var modeTransitionTick: Int = 0
    @StateObject private var vibeFilter = VibeFilterState()
    
    // Added computed Binding property modeBinding for syncing vibeRaw and selectedMode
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
                }
            }
        )
    }
    
    // Replace local computed selectedVibe with proxy to vibeFilter.mood
    private var selectedVibe: Vibe { vibeFilter.mood }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @State private var selectedCategory: String = "all"
    @State private var gameFlowModal: GameFlowModal? = nil
    @State private var playersForGame: [Player] = []

    @State private var resumePromptDeck: DeckModel? = nil
    @State private var pendingStartAction: ((Int) -> Void)? = nil
    @State private var pendingInitialIndex: Int = 0
    
    @State private var showResumeSheet: Bool = false

    @Namespace private var selectionNS
    @State private var debugLayout: Bool = false

    // Fixed taxonomy for categories (stable, not derived from filtered decks)
    private let categoryTaxonomy: [(id: String, label: String)] = [
        ("all", "All"),
        ("foundation", "Foundation"),
        ("intimacy", "Intimacy"),
        ("longterm", "Long-Term"),
        ("playful", "Playful")
    ]

    private func categoryLabel(for id: String) -> String {
        let lower = id.lowercased()
        if let match = categoryTaxonomy.first(where: { $0.id == lower }) { return match.label }
        // Fallback to previous normalization
        return normalizedCategoryLabel(id)
    }

    private var categoryChipModelsStable: [ChipModel] {
        categoryTaxonomy.map { ChipModel(id: $0.id, label: $0.label) }
    }

    private func normalizedCategoryLabel(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        switch lower {
        case "longterm", "long-term", "long term": return "Long-Term"
        case "foundation": return "Foundation"
        case "intimacy": return "Intimacy"
        case "playful": return "Playful"
        case "ai": return "AI"
        default:
            // Title Case generic fallback
            return trimmed.split(separator: " ").map { part in
                part.prefix(1).uppercased() + part.dropFirst().lowercased()
            }.joined(separator: " ")
        }
    }

    private var categoryChipModels: [ChipModel] {
        var base: [String] = ["All", "Foundation", "Intimacy", "Long-Term", "Playful"]
        // Strict match on vibe + mood (case-insensitive)
        let modeLower = vibe.rawValue.lowercased()
        let moodLower = selectedVibe.rawValue.lowercased()
        let current = decksIndex.filter { ($0.vibe ?? "").lowercased() == modeLower && (($0.mood ?? "").lowercased() == moodLower) }
        
        let tags = Array(Set(current.compactMap { $0.category }).map { normalizedCategoryLabel($0) }).sorted()
        if !tags.isEmpty { base = ["All"] + tags }
        return base.map {
            let label = normalizedCategoryLabel($0)
            let id = label.lowercased().replacingOccurrences(of: "-", with: "")
            return ChipModel(id: id, label: label)
        }
    }

    private enum SortOption: String, CaseIterable {
        case recommended = "Recommended"
        case new = "New"
        case popular = "Popular"
        case short = "Short"
    }

    // Legacy decks array from content for fallback
    private var decks: [Deck] {
        contentStore.content?.content.decks ?? []
    }
    
    // New decks index property preferred over legacy decks
    private var decksIndex: [DeckModel] {
        if !contentStore.indexDecks.isEmpty { return contentStore.indexDecks }
        return contentStore.content?.content.decks ?? []
    }
    
    private var filteredDecks: [Deck] {
        guard !decksIndex.isEmpty else { return [] }
        let modeLower: String = vibe.rawValue.lowercased()
        let moodLower: String = selectedVibe.rawValue.lowercased()
        let base: [DeckModel] = decksIndex.filter {
            (($0.vibe ?? "").lowercased() == modeLower) && (($0.mood ?? "").lowercased() == moodLower)
        }
        let trimmedSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let searched: [DeckModel]
        if trimmedSearch.isEmpty {
            searched = base
        } else {
            let lowerSearch = trimmedSearch.lowercased()
            searched = base.filter { matchesSearch($0, lowerSearch: lowerSearch) }
        }
        let categorized: [DeckModel]
        if selectedCategory == "all" {
            categorized = searched
        } else {
            let normalizedSelected = selectedCategory
            categorized = searched.filter {
                normalizedCategoryLabel($0.category ?? "").lowercased().replacingOccurrences(of: "-", with: "") == normalizedSelected
            }
        }
        switch sortOption {
        case .recommended, .new, .popular:
            return categorized
        case .short:
            return categorized.sorted { ($0.defaultLengthMinutes ?? 999) < ($1.defaultLengthMinutes ?? 999) }
        }
    }
    
    private func matchesSearch(_ deck: DeckModel, lowerSearch: String) -> Bool {
        let title = (deck.title ?? "").lowercased()
        let grid = deck.gridTitle.lowercased()
        let subtitle = (deck.subtitle ?? "").lowercased()
        return title.contains(lowerSearch) || grid.contains(lowerSearch) || subtitle.contains(lowerSearch)
    }
    
    private var cardsAreLoaded: Bool {
        guard let cards = contentStore.content?.content.cards else { return false }
        return !cards.isEmpty
    }
    
    private var playerSetupIsReady: Bool {
        guard let content = contentStore.content, let taxonomies = content.taxonomies, let genders = taxonomies.genders else { return false }
        return !genders.isEmpty
    }

    @State private var searchText: String = ""

    var body: some View {
        GeometryReader { geo in
            let contentWidth = min(720, max(0, geo.size.width - (Theme.screenMargin * 2)))

            ScrollView {
                VStack(alignment: .leading, spacing: Theme.verticalSpacing16) {
                    header

                    VStack(alignment: .leading, spacing: Theme.verticalSpacing16) {
                        if let cont = continueItem {
                            continueSection(cont)
                        }

                        createYourOwnSection

                        if !newThisWeekDecks.isEmpty {
                            newThisWeekSection
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("All decks")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(.primary)
                        }

                        allDecksList
                    }
                    .id(modeTransitionTick)
                    .transition(.opacity)
                    .animation(Motion.content, value: modeTransitionTick)
                }
                .frame(width: contentWidth, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.bottom, Theme.verticalSpacing24)
                .overlay(
                    Rectangle()
                        .stroke(.red, lineWidth: 1)
                        .opacity(debugLayout ? 1 : 0)
                )
            }
            .scrollIndicators(.hidden)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .liquidGradientBackground()
            .navigationTitle("Decks")
            .navigationSubtitle("Browse all card decks.")
            .navigationBarTitleDisplayMode(.large)
        }
        .animation(Motion.content, value: selectedMode)
        .animation(Motion.chip, value: vibeFilter.mood)
        .task {
            await contentStore.loadInitial()
            await contentStore.refreshRemote(force: false)
            await contentStore.loadIndex(force: false)
            await contentStore.preloadAll()
        }
        .onAppear {
            selectedMode = (vibe == .connect ? .connect : .play)
            vibeFilter.mode = vibe
            // Initialize mood from persisted AppStorage for the current mode
            if selectedMode == .connect {
                vibeFilter.mood = Vibe(rawValue: subVibeConnectRaw) ?? .warm
            } else {
                vibeFilter.mood = Vibe(rawValue: subVibePlayRaw) ?? .flirty
            }
        }
        .onChange(of: vibeRaw) { _, newValue in
            let newMode = VibeMode(rawValue: newValue) ?? .connect
            let newLocal: Mode = (newMode == .connect ? .connect : .play)
            if selectedMode != newLocal {
                selectedMode = newLocal
            }
            // Ensure persisted sub-vibe values are valid for the new mode
            let options = Vibe.options(for: newMode)
            let current = (newLocal == .connect) ? Vibe(rawValue: subVibeConnectRaw) : Vibe(rawValue: subVibePlayRaw)
            let def = newMode.defaultMood
            if current == nil || !(options.contains(current!)) {
                if newLocal == .connect { subVibeConnectRaw = def.rawValue } else { subVibePlayRaw = def.rawValue }
            }
            // Sync shared filter state
            vibeFilter.mode = newMode
            vibeFilter.mood = (newLocal == .connect) ? (Vibe(rawValue: subVibeConnectRaw) ?? .warm) : (Vibe(rawValue: subVibePlayRaw) ?? .flirty)
            selectedCategory = "all"
        }
        .onChange(of: selectedMode) { _, _ in
            selectedCategory = "all"
            modeTransitionTick += 1
            // Sync vibeFilter and vibeRaw with selectedMode
            vibeFilter.mode = (selectedMode == .connect ? .connect : .play)
            let newRaw = (selectedMode == .connect ? VibeMode.connect.rawValue : VibeMode.play.rawValue)
            if vibeRaw != newRaw {
                vibeRaw = newRaw
            }
        }
        .onChange(of: subVibeConnectRaw) { _, _ in
            selectedCategory = "all"
        }
        .onChange(of: subVibePlayRaw) { _, _ in
            selectedCategory = "all"
        }
        .fullScreenCover(item: $gameFlowModal) { modal in
            fullScreenAnyView(for: modal)
        }
        // Removed the original .sheet(item: $selectedDeckForPreview) that shows DeckPreviewSheet

        // Updated blur and hit testing to consider both ResumeSheet and AICreateSheet overlays
        .blur(radius: (showResumeSheet || showAICreateSheet) ? 3 : 0)
        .allowsHitTesting(!(showResumeSheet || showAICreateSheet))
        
        // Removed .sheet(isPresented: $showAICreateSheet) block that presented AICreateSheet (deleted)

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
                ZStack {
                    RadialGradient(
                        gradient: Gradient(colors: [Color.black.opacity(0.08), .clear]),
                        center: .center,
                        startRadius: 0,
                        endRadius: 800
                    )
                    .ignoresSafeArea()
                    .transition(.opacity)

                    ZStack(alignment: .topTrailing) {
                        ThemedSheetContainer {
                            // Build the same ActiveSessionContext as before
                            let active: ActiveSessionContext? = {
                                if let cont = continueItem {
                                    return ActiveSessionContext(deckName: cont.deck.title ?? cont.deck.gridTitle, current: cont.current + 1, total: cont.total)
                                }
                                return nil
                            }()
                            AICreateSheet(
                                mode: selectedMode,
                                mood: selectedVibe,
                                activeSession: active,
                                onSaveAndPlay: { deck, cards in
                                    WarmUpPersistence.appendAIDeck(AIDeckBundle(deck: deck, cards: cards, prompt: deck.subtitle ?? ""))
                                    contentStore.cacheCards(cards, for: deck.id)
                                    showAICreateSheet = false
                                    pendingInitialIndex = 0
                                    gameFlowModal = .game(deck: deck)
                                },
                                onSaveToLibrary: { deck, cards in
                                    WarmUpPersistence.appendAIDeck(AIDeckBundle(deck: deck, cards: cards, prompt: deck.subtitle ?? ""))
                                    contentStore.cacheCards(cards, for: deck.id)
                                },
                                onResumeCurrent: {
                                    showAICreateSheet = false
                                    if let cont = continueItem {
                                        pendingInitialIndex = cont.current
                                        gameFlowModal = .game(deck: cont.deck)
                                    }
                                },
                                onDismiss: {
                                    showAICreateSheet = false
                                }
                            )
                        }
                        Button(action: { withAnimation { showAICreateSheet = false } }) {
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
                    .padding(24)
                    .transition(.scale.combined(with: .opacity))
                }
            }
        }
    }

    // MARK: - Header
    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.verticalSpacing12) {
            // Removed the entire inner VStack containing commented-out title/subtitle and padding
            
            // Mode switch (Connect | Play) + Mood selector grouped and padded horizontally
            VStack(spacing: Theme.verticalSpacing12) {
                ModeSegmentedControl(selected: modeBinding, titles: ("Connect", "Play"))
                    .sensoryFeedback(SensoryFeedback.selection, trigger: selectedMode)
                    .animation(Motion.mode, value: selectedMode)

                MoodSelector(mode: selectedMode, selectedMood: $vibeFilter.mood, namespace: selectionNS, compact: true)
                    .onChange(of: vibeFilter.mood) { _, newValue in
                        if selectedMode == .connect { subVibeConnectRaw = newValue.rawValue } else { subVibePlayRaw = newValue.rawValue }
                    }
                    .sensoryFeedback(.selection, trigger: vibeFilter.mood)
                    .animation(Motion.chip, value: vibeFilter.mood)
            }
            .padding(.horizontal, 0)

            // Added search bar below title/subtitle
            // Since ScrollView does not support .searchable, we add a custom TextField with styling
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search decks", text: $searchText)
                    .textInputAutocapitalization(.never)
                    //.disableAutorrection(true)
            }
            .padding(10)
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: Theme.cornerRadiusSmall))
            .shadow(color: Theme.cardShadow, radius: 5, x: 0, y: 2)
        }
        .onLongPressGesture { debugLayout.toggle() }
    }
    
    private func continueSection(_ cont: (deck: Deck, current: Int, total: Int)) -> some View {
        ContinueRow(
            deck: cont.deck,
            current: cont.current,
            total: cont.total,
            tint: Theme.accent,
            onContinue: {
                let safeIndex = max(0, min(cont.current, cont.total > 0 ? cont.total - 1 : 0))
                resumePromptDeck = cont.deck
                pendingInitialIndex = safeIndex
                pendingStartAction = { initialIndex in
                    pendingInitialIndex = initialIndex
                    gameFlowModal = .setup(deck: cont.deck)
                }
                withAnimation { showResumeSheet = true }
            }
        )
        .frame(maxWidth: .infinity, alignment: .leading)
    }


    private var newThisWeekSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("New this week")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)
                Text("New")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule(style: .continuous)
                            .fill(.ultraThinMaterial)
                            .overlay(Capsule(style: .continuous).stroke(Color.white.opacity(0.16), lineWidth: 1))
                    )
                Spacer()
            }
            VStack(spacing: 12) {
                ForEach(newThisWeekDecks) { deck in
                    FeaturedDeckRow(
                        deck: deck,
                        vibe: vibe,
                        onTap: {
                            promptResumeIfNeeded(for: deck) { initialIndex in
                                pendingInitialIndex = initialIndex
                                gameFlowModal = .setup(deck: deck)
                            }
                        },
                        onQuickPlay: {
                            promptResumeIfNeeded(for: deck) { initialIndex in
                                pendingInitialIndex = initialIndex
                                gameFlowModal = .setup(deck: deck)
                            }
                        }
                    )
                }
            }
            .padding(12)
            .liquidGlass(.card, radius: Theme.cornerRadiusCard)
        }
    }

    private var createYourOwnSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Create your own")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)
            AIPremiumCard(
                vibe: selectedVibe,
                isLocked: aiPremiumLocked,
                onCreate: { showAICreateSheet = true },
                onUpgrade: {
                    NotificationCenter.default.post(name: Notification.Name("ShowPremiumPaywall"), object: nil)
                },
                onSelectSuggestion: { suggestion in
                    aiPromptText = suggestion
                    showAICreateSheet = true
                }
            )
        }
    }
    
    private func badgeText(for deck: DeckModel) -> String? {
        if deck.category == "AI" {
            return aiPremiumLocked ? "Premium" : "New"
        }
        let popularIDs = completedIDsForCurrentMode
        if popularIDs.contains(deck.id) { return "Popular" }
        return nil
    }
    
    private var completedIDsForCurrentMode: Set<String> {
        let raw = (vibe == .connect) ? completedConnectIDsRaw : completedPlayIDsRaw
        if let data = raw.data(using: .utf8), let arr = try? JSONDecoder().decode([String].self, from: data) {
            return Set(arr)
        }
        return []
    }

    private var continueItem: (deck: Deck, current: Int, total: Int)? {
        let candidates = filteredDecks.compactMap { d -> (DeckModel, Int, Int)? in
            // Prefer active session progress if available, otherwise fallback to savedTopIndex
            let savedIdx = savedTopIndex(for: d.id)
            let session = SessionStore.activeSession(for: d.id)
            let idx = max(savedIdx, session?.currentIndex ?? -1)
            // Prefer session total if available; otherwise estimate from known sources
            let total = session?.total ?? (d.cardIds?.count) ?? deckCardsCache[d.id]?.count ?? cards(for: d).count
            // Show strictly in-progress: started (>= 0) and not at last card (< total - 1)
            if total > 0 && idx >= 0 && idx < (total - 1) {
                return (d, idx, total)
            }
            return nil
        }
        return candidates.sorted { $0.1 > $1.1 }.first.map { (deck: $0.0, current: $0.1, total: $0.2) }
    }

    private var newThisWeekDecks: [DeckModel] {
        // Placeholder: pick up to 2 from filtered decks not already used by Continue
        let excludeIDs: Set<String> = {
            var ids = Set<String>()
            if let cont = continueItem { ids.insert(cont.deck.id) }
            return ids
        }()
        let candidates = filteredDecks.filter { !excludeIDs.contains($0.id) }
        return Array(candidates.prefix(2))
    }


    // MARK: - Grid
    private var grid: some View {
        LazyVStack(spacing: 12) {
            // Loading state: show skeleton rows instead of tile skeletons
            if decksIndex.isEmpty && searchText
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .isEmpty {
                ForEach(0..<4, id: \.self) { _ in
                    SkeletonDeckRow()
                }
            } else if filteredDecks.isEmpty {
                // Empty state: full-width card
                EmptyDecksCard()
                    .padding(.vertical, Theme.verticalSpacing24)
            } else {
                // Single-column list of DeckRow
                ForEach(filteredDecks) { deck in
                    DeckRow(
                        deck: deck,
                        vibe: vibe,
                        onTap: {
                            promptResumeIfNeeded(for: deck) { initialIndex in
                                pendingInitialIndex = initialIndex
                                gameFlowModal = .setup(deck: deck)
                            }
                        },
                        onQuickPlay: {
                            promptResumeIfNeeded(for: deck) { initialIndex in
                                pendingInitialIndex = initialIndex
                                gameFlowModal = .setup(deck: deck)
                            }
                        }
                    )
                }
            }
        }
    }

    private var allDecksList: some View {
        LazyVStack(spacing: 12) {
            if decksIndex.isEmpty && searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                ForEach(0..<6, id: \.self) { _ in
                    SkeletonDeckRow()
                }
            } else if filteredDecks.isEmpty {
                EmptyDecksCard()
                    .padding(.vertical, Theme.verticalSpacing24)
            } else {
                // Exclude items already shown in New This Week and any active Continue item
                let excludeIDs: Set<String> = {
                    var ids = Set(newThisWeekDecks.map { $0.id })
                    if let cont = continueItem { ids.insert(cont.deck.id) }
                    return ids
                }()
                let items = filteredDecks.filter { !excludeIDs.contains($0.id) }
                ForEach(items) { deck in
                    DeckRow(
                        deck: deck,
                        vibe: vibe,
                        onTap: {
                            promptResumeIfNeeded(for: deck) { initialIndex in
                                pendingInitialIndex = initialIndex
                                gameFlowModal = .setup(deck: deck)
                            }
                        },
                        onQuickPlay: {
                            promptResumeIfNeeded(for: deck) { initialIndex in
                                pendingInitialIndex = initialIndex
                                gameFlowModal = .setup(deck: deck)
                            }
                        }
                    )
                    .transition(deckTransition)
                }
            }
        }
    }

    private var deckTransition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(
            insertion: .opacity.combined(with: .offset(y: 8)),
            removal: .opacity
        )
    }
    
    // To hold the deck for the game sheet when showingGame is true
    @State private var deckForGameSetup: DeckModel? = nil

    // Added for SessionContextBar progress binding
    @State private var topCardIndex: Int = 0
    
    // Added cache for fetched deck cards
    @State private var deckCardsCache: [String: [CardModel]] = [:]
    @State private var deckDetailCache: [String: DeckModel] = [:]  // Added cache for detailed decks

    private func resolvedDeckForPresentation(_ base: DeckModel) -> DeckModel {
        if let detail = deckDetailCache[base.id] {
            // If detail is missing cover but index/base has it, merge the cover in
            if (detail.cover == nil), let baseCover = base.cover {
                return DeckModel(
                    id: detail.id,
                    title: detail.title ?? base.title,
                    subtitle: detail.subtitle ?? base.subtitle,
                    vibe: detail.vibe ?? base.vibe,
                    mood: detail.mood ?? base.mood,
                    category: detail.category ?? base.category,
                    cover: baseCover,
                    defaultLengthMinutes: detail.defaultLengthMinutes ?? base.defaultLengthMinutes,
                    pacingProfile: detail.pacingProfile ?? base.pacingProfile,
                    cardIds: detail.cardIds ?? base.cardIds,
                    displayTitle: detail.displayTitle ?? base.displayTitle
                )
            }
            return detail
        }
        return base
    }

    private func cards(for deck: DeckModel) -> [CardModel] {
        let all = contentStore.content?.content.cards ?? []
        if let ids = deck.cardIds, !ids.isEmpty {
            let idSet = Set(ids)
            return all.filter { idSet.contains($0.id) }
        }
        return all.filter { $0.deckId == deck.id }
    }

    private func savedTopIndex(for deckId: String) -> Int {
        guard let data = deckProgressRaw.data(using: .utf8), let dict = try? JSONDecoder().decode([String:Int].self, from: data) else { return 0 }
        let val = dict[deckId] ?? 0
        print("[DecksView] savedTopIndex: deckId=\(deckId) -> \(val)")
        return val
    }

    private func saveTopIndex(_ index: Int, for deckId: String) {
        var dict: [String:Int] = [:]
        if let data = deckProgressRaw.data(using: .utf8), let existing = try? JSONDecoder().decode([String:Int].self, from: data) {
            dict = existing
        }
        dict[deckId] = index
        print("[DecksView] saveTopIndex: deckId=\(deckId) index=\(index)")
        if let data = try? JSONEncoder().encode(dict), let str = String(data: data, encoding: .utf8) {
            deckProgressRaw = str
        }
    }

    private func promptResumeIfNeeded(for deck: DeckModel, proceed: @escaping (Int) -> Void) {
        print("[DecksView] promptResumeIfNeeded: deckId=\(deck.id)")
        if let session = SessionStore.activeSession(for: deck.id) {
            resumePromptDeck = deck
            pendingStartAction = proceed
            pendingInitialIndex = session.currentIndex
            showResumeSheet = true
        } else {
            proceed(0)
            pendingInitialIndex = 0
        }
    }
    
    private func ensureCards(for deck: DeckModel) async -> [CardModel] {
        print("[DecksView] ensureCards: start deckId=\(deck.id)")
        // Prefer shared cache from ContentStore if available
        if let shared = contentStore.cachedCards(for: deck.id), !shared.isEmpty {
            print("[DecksView] ensureCards: using shared cache count=\(shared.count) for deckId=\(deck.id)")
            await MainActor.run { deckCardsCache[deck.id] = shared }
            return shared
        }
        if let cached = deckCardsCache[deck.id] {
            print("[DecksView] ensureCards: using cached cards count=\(cached.count) for deckId=\(deck.id)")
            return cached
        }
        do {
            print("[DecksView] ensureCards: fetching deck detail for deckId=\(deck.id)")
            let (detailDeck, cards) = try await contentStore.fetchDeckDetail(deckId: deck.id)
            print("[DecksView] ensureCards: fetched detail with cards=\(cards.count) for deckId=\(deck.id)")
            let mergedDetail: DeckModel = {
                if (detailDeck.cover == nil), let baseCover = deck.cover {
                    return DeckModel(
                        id: detailDeck.id,
                        title: detailDeck.title ?? deck.title,
                        subtitle: detailDeck.subtitle ?? deck.subtitle,
                        vibe: detailDeck.vibe ?? deck.vibe,
                        mood: detailDeck.mood ?? deck.mood,
                        category: detailDeck.category ?? deck.category,
                        cover: baseCover,
                        defaultLengthMinutes: detailDeck.defaultLengthMinutes ?? deck.defaultLengthMinutes,
                        pacingProfile: detailDeck.pacingProfile ?? deck.pacingProfile,
                        cardIds: detailDeck.cardIds ?? deck.cardIds,
                        displayTitle: detailDeck.displayTitle ?? deck.displayTitle
                    )
                } else {
                    return detailDeck
                }
            }()
            await MainActor.run {
                print("[DecksView] ensureCards: caching cards=\(cards.count) and detail for deckId=\(deck.id)")
                deckCardsCache[deck.id] = cards
                deckDetailCache[deck.id] = mergedDetail
            }
            await MainActor.run { contentStore.cacheCards(cards, for: deck.id) }
            return cards
        } catch {
            print("[DecksView] ensureCards: FAILED fetch for deckId=\(deck.id) error=\(error)")
            let fallback = cards(for: deck)
            print("[DecksView] ensureCards: using fallback local cards count=\(fallback.count) for deckId=\(deck.id)")
            return fallback
        }
    }

    private func generateAIDeckFromDecks() {
        let deckId = UUID().uuidString
        let titleBase = aiPromptText.trimmingCharacters(in: .whitespacesAndNewlines)
        let deckTitle = titleBase.isEmpty ? "AI: Custom Deck" : "AI: \(titleBase)"
        let vibeRaw = vibe.rawValue
        let moodRaw = selectedVibe.rawValue.lowercased()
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
        let base = titleBase.isEmpty ? "Prompt" : titleBase
        var generated: [CardModel] = []
        for i in 1...12 {
            let text = "\(base): idea \(i)"
            generated.append(CardModel(id: UUID().uuidString, deckId: deckId, type: "prompt", intensity: (i % 3) + 1, tags: ["ai"], text: text))
        }
        WarmUpPersistence.appendAIDeck(AIDeckBundle(deck: aiDeck, cards: generated, prompt: titleBase))
        aiPromptText = ""
        showAIPromptSheet = false
        gameFlowModal = .game(deck: aiDeck)
    }
}

private extension DecksView {
    func fullScreenAnyView(for modal: GameFlowModal) -> AnyView {
        switch modal {
        case .setup(let deck):
            return setupBranchAnyView(for: deck)
        case .game(let deck):
            return gameBranchAnyView(for: deck)
        }
    }

    private func setupBranchAnyView(for deck: DeckModel) -> AnyView {
        if playerSetupIsReady {
            let view = ModernPlayerSetupView(
                deck: resolvedDeckForPresentation(deck),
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
                    Task {
                        WarmUpPersistence.savePlayers(newPlayers)

                        // Try local/cache first
                        let readyLocal = deckCardsCache[deck.id] ?? cards(for: deck)

                        // If we don't have any cards yet, fetch detail before presenting the game
                        let finalCards: [CardModel]
                        if readyLocal.isEmpty {
                            let fetched = await ensureCards(for: deck)
                            finalCards = fetched
                        } else {
                            finalCards = readyLocal
                        }

                        await MainActor.run {
                            playersForGame = newPlayers
                            // Only cache when we actually have cards
                            if deckCardsCache[deck.id] == nil && !finalCards.isEmpty {
                                deckCardsCache[deck.id] = finalCards
                            }
                            if !finalCards.isEmpty { contentStore.cacheCards(finalCards, for: deck.id) }
                            gameFlowModal = .game(deck: deck)
                        }
                    }
                }
            )
            .onAppear { print("[DecksView] Presenting SETUP for deckId=\(deck.id)") }
            return AnyView(view)
        } else {
            return AnyView(loadingSetupView(for: deck))
        }
    }

    private func loadingSetupView(for deck: DeckModel) -> some View {
        VStack(spacing: Theme.verticalSpacing16) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: Theme.accent))
            Text("Loading player setup...")
                .font(Theme.secondaryFont)
                .foregroundColor(.secondary)
        }
        .padding(16)
        .glassEffect(.regular, in: .rect(cornerRadius: Theme.cornerRadiusCard))
        .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
        .padding(Theme.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .onAppear { print("[DecksView] Presenting SETUP (loading player setup) for deckId=\(deck.id)") }
    }

    private func gameBranchAnyView(for deck: DeckModel) -> AnyView {
        if let shared = contentStore.cachedCards(for: deck.id), !shared.isEmpty {
            let baseIndex = (pendingInitialIndex > 0 ? pendingInitialIndex : savedTopIndex(for: deck.id))
            let initialIndex = max(0, min(baseIndex, max(shared.count - 1, 0)))
            let displayCards = shared.filter { ($0.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false }
            print("[DecksView] Presenting GAME (shared cache) for deckId=\(deck.id) sharedCount=\(shared.count) displayCount=\(displayCards.count) baseIndex=\(baseIndex) initialIndex=\(initialIndex)")
            let view = SimpleCardRunnerView(deck: resolvedDeckForPresentation(deck), cards: displayCards, startIndex: initialIndex)
            return AnyView(view)
        }
        if let cached = deckCardsCache[deck.id], !cached.isEmpty {
            let baseIndex = (pendingInitialIndex > 0 ? pendingInitialIndex : savedTopIndex(for: deck.id))
            let initialIndex = max(0, min(baseIndex, max(cached.count - 1, 0)))
            let displayCards = cached.filter { ($0.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false }
            print("[DecksView] Presenting GAME (SimpleCardRunner) for deckId=\(deck.id) cachedCount=\(cached.count) displayCount=\(displayCards.count) baseIndex=\(baseIndex) initialIndex=\(initialIndex)")
            let view = SimpleCardRunnerView(deck: resolvedDeckForPresentation(deck), cards: displayCards, startIndex: initialIndex)
            return AnyView(view)
        } else {
            let local = cards(for: deck)
            if !local.isEmpty {
                let baseIndex = (pendingInitialIndex > 0 ? pendingInitialIndex : savedTopIndex(for: deck.id))
                let initialIndex = max(0, min(baseIndex, max(local.count - 1, 0)))
                let displayCards = local.filter { ($0.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false }
                print("[DecksView] Presenting GAME (SimpleCardRunner LOCAL) for deckId=\(deck.id) localCount=\(local.count) displayCount=\(displayCards.count) baseIndex=\(baseIndex) initialIndex=\(initialIndex)")
                let view = SimpleCardRunnerView(deck: resolvedDeckForPresentation(deck), cards: displayCards, startIndex: initialIndex)
                return AnyView(view)
            } else {
                // No cards yet: show loading view which will trigger ensureCards
                return AnyView(loadingGameView(for: deck))
            }
        }
    }

    private func loadingGameView(for deck: DeckModel) -> some View {
        VStack(spacing: Theme.verticalSpacing16) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: Theme.accent))
            Text("Loading cards...")
                .font(Theme.secondaryFont)
                .foregroundColor(.secondary)
        }
        .padding(16)
        .glassEffect(.regular, in: .rect(cornerRadius: Theme.cornerRadiusCard))
        .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
        .padding(Theme.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .onAppear { print("[DecksView] GAME loading placeholder for deckId=\(deck.id) — awaiting cards") }
        .task {
            print("[DecksView] ensureCards(task): start deckId=\(deck.id)")
            _ = await ensureCards(for: deck)
            print("[DecksView] ensureCards(task): done deckId=\(deck.id)")
        }
    }
}

extension DecksView {
    enum GameFlowModal: Identifiable, Equatable {
        case setup(deck: DeckModel)
        case game(deck: DeckModel)
        
        var id: String {
            switch self {
            case .setup(let deck):
                return "deck-\(deck.id)"
            case .game(let deck):
                return "deck-\(deck.id)"
            }
        }
        
        var associatedDeck: DeckModel {
            switch self {
            case .setup(let deck):
                return deck
            case .game(let deck):
                return deck
            }
        }
    }
}

// MARK: - Local Fallback Components (used if separate files aren’t included in the target)

struct ModeSegmentedControl: View {
    @Binding var selected: Mode
    let titles: (String, String)

    init(selected: Binding<Mode>, titles: (String, String)) {
        self._selected = selected
        self.titles = titles
    }

    var body: some View {
        Picker("Mode", selection: $selected) {
            Text(titles.0).tag(Mode.connect)
            Text(titles.1).tag(Mode.play)
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("Mode Selector")
    }
}

private struct EmptyDecksCard: View {
    var body: some View {
        VStack(spacing: Theme.verticalSpacing8) {
            Image(systemName: "rectangle.on.rectangle.slash")
                .font(.system(size: 48))
                .foregroundColor(Theme.accent)
                .padding(.bottom, Theme.verticalSpacing8)
            Text("No decks found")
                .font(Theme.sectionFont)
                .foregroundColor(.primary)
            Text("Try adjusting your search or filters.")
                .font(Theme.bodyFont)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, Theme.verticalSpacing8)
        }
        .padding(Theme.cardPadding * 1.5)
        .frame(maxWidth: .infinity)
        .liquidGlass(.card, radius: Theme.cornerRadiusCard)
    }
}

private struct SkeletonDeckCell: View {
    @State private var animate = false
    var body: some View {
        ZStack {
            Rectangle()
                .glassCard(radius: Theme.cornerRadiusCard)
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 0)
                    .fill(Color.white.opacity(0.12))
                    .frame(height: 124)
                    .overlay(shimmer)
                VStack(alignment: .leading, spacing: 8) {
                    RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.12)).frame(height: 16)
                    RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.10)).frame(width: 120, height: 14)
                    HStack(spacing: 8) {
                        ForEach(0..<3, id: \.self) { _ in
                            Capsule().fill(Color.white.opacity(0.12)).frame(width: 54, height: 22)
                        }
                        Spacer()
                        Circle().fill(Color.white.opacity(0.16)).frame(width: 28, height: 28)
                    }
                    .padding(.top, 4)
                }
                .padding(12)
            }
        }
        .onAppear { animate = true }
    }
    private var shimmer: some View {
        LinearGradient(colors: [Color.clear, Color.white.opacity(0.18), Color.clear], startPoint: .leading, endPoint: .trailing)
            .rotationEffect(.degrees(10))
            .offset(x: animate ? 300 : -300)
            .animation(.linear(duration: 1.6).repeatForever(autoreverses: false), value: animate)
    }
}

private struct SkeletonDeckRow: View {
    @State private var animate = false
    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.12))
                .frame(width: 56, height: 56)
                .overlay(shimmer)
            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.12)).frame(width: 180, height: 16)
                RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.10)).frame(width: 140, height: 14)
                HStack(spacing: 8) {
                    Capsule().fill(Color.white.opacity(0.12)).frame(width: 54, height: 22)
                    Capsule().fill(Color.white.opacity(0.12)).frame(width: 54, height: 22)
                }
            }
            Spacer()
            Circle().fill(Color.white.opacity(0.16)).frame(width: 48, height: 48)
        }
        .padding(12)
        .liquidGlass(.card, radius: Theme.cornerRadiusCard)
        .onAppear { animate = true }
    }
    private var shimmer: some View {
        LinearGradient(colors: [Color.clear, Color.white.opacity(0.18), Color.clear], startPoint: .leading, endPoint: .trailing)
            .rotationEffect(.degrees(10))
            .offset(x: animate ? 300 : -300)
            .animation(.linear(duration: 1.6).repeatForever(autoreverses: false), value: animate)
    }
}

private struct PressEffectStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .opacity(configuration.isPressed ? 0.96 : 1.0)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

import SwiftUI

struct ChipRowWithTrailingControl<Trailing: View>: View {
    let chips: [ChipModel]
    var selectedID: String? = nil
    var height: CGFloat = 32
    var onTap: ((ChipModel) -> Void)? = nil
    @ViewBuilder var trailing: () -> Trailing?

    init(
        chips: [ChipModel],
        selectedID: String? = nil,
        height: CGFloat = 32,
        onTap: ((ChipModel) -> Void)? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing?
    ) {
        self.chips = chips
        self.selectedID = selectedID
        self.height = height
        self.onTap = onTap
        self.trailing = trailing
    }

    var body: some View {
        HStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(chips) { model in
                        if let onTap {
                            Button(action: { onTap(model) }) {
                                ChipPill(model: model, selected: selectedID == model.id, height: height)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            .buttonStyle(.plain)
                        } else {
                            ChipPill(model: model, selected: selectedID == model.id, height: height)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let trailingView = trailing() {
                trailingView
                    .frame(width: 86)
            }
        }
        .padding(.horizontal, 0)
    }
}

struct DeckRow: View {
    let deck: DeckModel
    let vibe: VibeMode
    var onTap: () -> Void
    var onQuickPlay: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            DeckCoverView(deckId: deck.id, corner: 12, remoteURL: deck.cover)
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(deck.title ?? deck.gridTitle)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(deck.subtitle ?? deck.mood?.capitalized ?? deck.category ?? "")
                    .font(.subheadline)
                    .foregroundStyle(.secondary.opacity(0.85))
                    .lineLimit(1)
                    .truncationMode(.tail)

                HStack(spacing: 8) {
                    if let minutes = deck.defaultLengthMinutes {
                        MetaPill(text: "\(minutes) min", systemImage: "clock", font: .caption.weight(.semibold))
                    }
                    if let mood = deck.mood, !mood.isEmpty {
                        MetaPill(text: mood.capitalized, systemImage: "sparkles", font: .caption.weight(.semibold))
                    }
                    if SessionStore.activeSession(for: deck.id) != nil {
                        MetaPill(text: "Continue", systemImage: "clock.arrow.circlepath", font: .caption.weight(.semibold))
                    }
                }
            }

            Spacer()

            GlassPlayButton(tint: .white, diameter: 48, action: onQuickPlay)
        }
        .padding(12)
        .liquidGlass(.card, radius: Theme.cornerRadiusCard)
        .contentShape(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous))
        .onTapGesture { onTap() }
    }
}

struct FeaturedDeckRow: View {
    let deck: DeckModel
    let vibe: VibeMode
    var onTap: () -> Void
    var onQuickPlay: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Larger thumbnail
            DeckCoverView(deckId: deck.id, corner: 16, remoteURL: deck.cover)
                .frame(width: 76, height: 76)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            // Text column (no internal badge; kept clean)
            VStack(alignment: .leading, spacing: 6) {
                Text(deck.title ?? deck.gridTitle)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Text(deck.subtitle ?? deck.mood?.capitalized ?? deck.category ?? "")
                    .font(.subheadline)
                    .foregroundStyle(.secondary.opacity(0.85))
                    .lineLimit(2)
                    .truncationMode(.tail)

                HStack(spacing: 8) {
                    if let minutes = deck.defaultLengthMinutes {
                        MetaPill(text: "\(minutes) min", systemImage: "clock", font: .caption.weight(.semibold))
                    }
                    if SessionStore.activeSession(for: deck.id) != nil {
                        MetaPill(text: "Continue", systemImage: "clock.arrow.circlepath", font: .caption.weight(.semibold))
                    }
                }
            }

            Spacer()

            // Play button (normal opacity)
            GlassPlayButton(tint: .white, diameter: 48, action: onQuickPlay)
        }
        .contentShape(Rectangle())
        .onTapGesture { onTap() }
    }
}

/*
Testing checklist:
- Verify /index.json loads and lists decks in DecksView.
- Tap a deck (e.g., Intimacy Warm-Up) and ensure it fetches /deck/<id> and starts game.
- Turn off network for images or request a missing cover: tiles still render with gradient fallback.
*/

// REMOVED per instructions:
// private struct GlassPlayButton: View {
//     var tint: Color = Theme.accent
//     var action: () -> Void

//     var body: some View {
//         Button(action: action) {
//             Image(systemName: "play.fill")
//                 .font(.footnote.weight(.bold))
//                 .foregroundStyle(tint)
//                 .frame(width: 32, height: 32)
//         }
//         .buttonStyle(PressEffectStyle())
//         .glassEffect(.regular, in: .circle)
//         .overlay(Circle().stroke(Color.white.opacity(0.16), lineWidth: 1))
//         .overlay(
//             Circle().stroke(Color.black.opacity(0.06), lineWidth: 1).blendMode(.multiply)
//         )
//         .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
//     }
// }

// MARK: - Fallback UI Components used by ResumeSheetView
// REMOVED per instructions:
// private struct ThemedSheetContainer<Content: View>: View {
//     @ViewBuilder var content: () -> Content
//     init(@ViewBuilder content: @escaping () -> Content) {
//         self.content = content
//     }
//     var body: some View {
//         VStack(spacing: 0) {
//             content()
//         }
//         .padding(16)
//         .background(
//             RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous)
//                 .fill(.ultraThinMaterial)
//                 .overlay(
//                     RoundedRectangle(cornerRadius: Theme.cornerRadiusCard, style: .continuous)
//                         .stroke(Color.white.opacity(0.14), lineWidth: 1)
//                 )
//         )
//     }
// }

// private struct PrimaryPillButton: View {
//     let title: String
//     let gradient: LinearGradient
//     var action: () -> Void
//     var body: some View {
//         Button(action: action) {
//             Text(title)
//                 .font(.headline)
//                 .foregroundStyle(.white)
//                 .padding(.horizontal, 18)
//                 .padding(.vertical, 12)
//                 .frame(maxWidth: .infinity)
//                 .background(
//                     Capsule(style: .continuous)
//                         .fill(gradient)
//                 )
//         }
//         .buttonStyle(PressEffectStyle())
//     }
// }

// private struct SecondaryPillButton: View {
//     let title: String
//     var action: () -> Void
//     var body: some View {
//         Button(action: action) {
//             Text(title)
//                 .font(.headline)
//                 .foregroundStyle(.primary)
//                 .padding(.horizontal, 18)
//                 .padding(.vertical, 12)
//                 .frame(maxWidth: .infinity)
//                 .background(
//                     Capsule(style: .continuous)
//                         .fill(.ultraThinMaterial)
//                 )
//                 .overlay(
//                     Capsule(style: .continuous)
//                         .stroke(Color.white.opacity(0.16), lineWidth: 1)
//                 )
//         }
//         .buttonStyle(PressEffectStyle())
//     }
// }

// private struct ResumeSheetView: View {
//     let deck: DeckModel?
//     var onStartOver: () -> Void
//     var onResume: () -> Void

//     var body: some View {
//         VStack(spacing: 16) {
//             ThemedSheetContainer {
//                 VStack(spacing: 14) {
//                     Text("Resume deck?")
//                         .font(.title3.weight(.semibold))
//                         .foregroundStyle(.primary)
//                     Text("You can continue where you left off or start a new round.")
//                         .font(.callout)
//                         .foregroundStyle(.secondary)
//                         .multilineTextAlignment(.center)
//                         .padding(.bottom, 4)

//                     PrimaryPillButton(title: "Resume", gradient: LinearGradient(colors: [Theme.accent, Theme.accent.opacity(0.6)], startPoint: .leading, endPoint: .trailing)) {
//                         onResume()
//                     }
//                     SecondaryPillButton(title: "Start over") {
//                         onStartOver()
//                     }
//                 }
//             }
//             .padding(.horizontal, 8)
//             .frame(maxWidth: 520)
//         }
//         .padding()
//         .background(Color.clear.liquidGradientBackground())
//     }
// }









