import SwiftUI
import Combine

struct DeckGameView: View {
    let deck: DeckModel
    let players: [Player]
    let cards: [CardModel]
    let suggestedDecks: [DeckModel] = [
        DeckModel(id: "2", title: "Adventure Deck", subtitle: "Explore new worlds", vibe: "explore", mood: nil, category: "Adventure", cover: "adventure_cover", defaultLengthMinutes: 20, pacingProfile: nil, cardIds: nil, displayTitle: nil),
        DeckModel(id: "3", title: "Chill Deck", subtitle: "Relax and unwind", vibe: "relax", mood: nil, category: "Relaxation", cover: "chill_cover", defaultLengthMinutes: 15, pacingProfile: nil, cardIds: nil, displayTitle: nil),
        DeckModel(id: "4", title: "Focus Deck", subtitle: "Boost concentration", vibe: "focus", mood: nil, category: "Focus", cover: "focus_cover", defaultLengthMinutes: 25, pacingProfile: nil, cardIds: nil, displayTitle: nil)
    ]
    
    @State private var currentIndex: Int = 0
    @State private var showCompletion: Bool = false
    @State private var isFavorited: Bool = false
    @State private var dragOffset: CGSize = .zero
    @State private var showOptions: Bool = false
    
    @Namespace private var animationNamespace
    
    var currentCard: CardModel? {
        guard let cardIds = deck.cardIds,
              cardIds.indices.contains(currentIndex),
              let card = cards.first(where: { $0.id == cardIds[currentIndex] })
        else { return nil }
        return card
    }
    
    var totalCards: Int {
        deck.cardIds?.count ?? 0
    }
    
    var progress: Double {
        guard totalCards > 0 else { return 0 }
        return Double(currentIndex + 1) / Double(totalCards)
    }
    
    var body: some View {
        VStack(spacing: 24) {
            SessionContextBar(
                deckTitle: deck.gridTitle,
                progress: progress,
                currentIndex: currentIndex + 1,
                total: totalCards,
                intensity: currentCard?.intensity ?? 0
            )
            .padding(.horizontal, 24)
            .padding(.top, 18)
            
            Spacer(minLength: 8)
            
            if !showCompletion {
                if let card = currentCard {
                    ZStack {
                        GlassCardSurface()
                            .matchedGeometryEffect(id: card.id + "background", in: animationNamespace)
                        
                        ScrollView {
                            Text(card.text ?? "")
                                .font(.title2.weight(.semibold))
                                .multilineTextAlignment(.center)
                                .foregroundColor(.primary)
                                .padding(.horizontal, 32)
                                .padding(.vertical, 40)
                                .frame(maxWidth: .infinity)
                                .accessibilityLabel("Card content")
                        }
                        .frame(minHeight: 260)
                    }
                    .padding(.horizontal, 24)
                    .cornerRadius(20)
                    .shadow(color: Color.primary.opacity(0.15), radius: 12, x: 0, y: 8)
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .move(edge: .leading).combined(with: .opacity)))
                    .offset(dragOffset)
                    .gesture(
                        DragGesture(minimumDistance: 20)
                            .onChanged { gesture in
                                if abs(gesture.translation.width) > abs(gesture.translation.height) {
                                    // horizontal drag: track offset for swipe
                                    dragOffset = CGSize(width: gesture.translation.width, height: 0)
                                } else if gesture.translation.height > 30 {
                                    // vertical drag down triggers options
                                    withAnimation(.spring()) {
                                        showOptions = true
                                    }
                                }
                            }
                            .onEnded { gesture in
                                if gesture.translation.width > 100 {
                                    // Swipe right: go next card
                                    advanceCard()
                                    impactFeedback(style: .medium)
                                }
                                dragOffset = .zero
                            }
                    )
                    .simultaneousGesture(
                        LongPressGesture(minimumDuration: 0.5)
                            .onEnded { _ in
                                isFavorited.toggle()
                                impactFeedback(style: .light)
                            }
                    )
                    .overlay(
                        HStack {
                            Spacer()
                            FavoriteButton(isFavorited: $isFavorited)
                                .padding(24)
                                .accessibilityLabel(isFavorited ? "Unfavorite card" : "Favorite card")
                        }
                    )
                } else {
                    PremiumEmptyStateView(message: "No card found in this deck.")
                        .padding(.horizontal, 40)
                }
                
                if let cardIds = deck.cardIds, !cardIds.isEmpty {
                    HStack(spacing: 20) {
                        if currentIndex > 0 {
                            Button {
                                withAnimation(.spring()) {
                                    currentIndex -= 1
                                }
                                impactFeedback(style: .rigid)
                            } label: {
                                Label("Previous", systemImage: "chevron.left")
                                    .font(.headline)
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 12)
                                    .background(Color.accentColor.opacity(0.15))
                                    .foregroundColor(.accentColor)
                                    .clipShape(Capsule())
                            }
                            .accessibilityHint("Go to the previous card")
                        }
                        
                        Spacer()
                        
                        if currentIndex < cardIds.count - 1 {
                            Button("Next") {
                                advanceCard()
                            }
                            .font(.headline)
                            .frame(minWidth: 120)
                            .padding(.vertical, 14)
                            .background(Color.accentColor)
                            .foregroundColor(.white)
                            .clipShape(Capsule())
                            .accessibilityHint("Go to the next card")
                            .transition(.opacity)
                        } else {
                            Button("Complete") {
                                withAnimation(.interactiveSpring(response: 0.6, dampingFraction: 0.7, blendDuration: 0.3)) {
                                    showCompletion = true
                                    launchConfetti()
                                    impactFeedback(style: .heavy)
                                }
                            }
                            .font(.headline)
                            .frame(minWidth: 120)
                            .padding(.vertical, 14)
                            .background(Color.accentColor)
                            .foregroundColor(.white)
                            .clipShape(Capsule())
                            .accessibilityHint("Complete the session")
                            .transition(.opacity)
                        }
                    }
                    .padding(.horizontal, 36)
                    .padding(.top, 16)
                }
            } else {
                CompletionView(suggestedDecks: suggestedDecks.filter { $0.id != deck.id }.prefix(3).map { $0 })
                    .padding(.horizontal, 24)
                    .transition(.opacity.combined(with: .slide))
            }
            
            Spacer(minLength: 24)
        }
        .background(
            Color.clear
                .liquidGradientBackground()
        )
        .animation(.spring(response: 0.45, dampingFraction: 0.75, blendDuration: 0.3), value: currentIndex)
        .animation(.interactiveSpring(response: 0.6, dampingFraction: 0.75, blendDuration: 0.3), value: showCompletion)
        .onAppear {
            currentIndex = 0
            showCompletion = false
            isFavorited = false
        }
        .onChange(of: deck.id) {
            withAnimation {
                currentIndex = 0
                showCompletion = false
                isFavorited = false
            }
        }
        .onChange(of: cards.map(\.id)) {
            withAnimation {
                currentIndex = 0
                showCompletion = false
                isFavorited = false
            }
        }
        .sheet(isPresented: $showOptions) {
            OptionsSheetView(isPresented: $showOptions, deck: deck)
        }
    }
    
    private func advanceCard() {
        guard let cardIds = deck.cardIds else { return }
        if currentIndex < cardIds.count - 1 {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) {
                currentIndex += 1
                isFavorited = false
            }
        }
    }
    
    private func impactFeedback(style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    private func launchConfetti() {
        // Placeholder for confetti effect, can integrate a third-party lib or custom view.
        // This demo simply triggers haptic.
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
}

// MARK: - Subviews

struct SessionContextBar: View {
    let deckTitle: String
    let progress: Double
    let currentIndex: Int
    let total: Int
    let intensity: Int
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(deckTitle)
                .font(.title3.weight(.semibold))
                .foregroundColor(.primary)
                .accessibilityAddTraits(.isHeader)
            
            ProgressView(value: progress)
                .tint(Color.accentColor)
                .scaleEffect(x: 1, y: 3, anchor: .center)
                .animation(.easeInOut(duration: 0.4), value: progress)
                .accessibilityLabel("Progress")
                .accessibilityValue("\(currentIndex) of \(total)")
            
            HStack(spacing: 12) {
                Text("\(currentIndex) / \(total)")
                    .font(.footnote.weight(.medium))
                    .foregroundColor(.secondary)
                    .accessibilityHidden(true)
                
                IntensityIndicator(intensity: intensity)
                    .accessibilityLabel("Intensity level")
                    .accessibilityValue("\(intensity)")
            }
        }
        .padding(12)
        .glassEffect(.regular, in: .rect(cornerRadius: 16))
        .shadow(color: Color.primary.opacity(0.1), radius: 8, x: 0, y: 4)
    }
}

struct IntensityIndicator: View {
    let intensity: Int
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...3, id: \.self) { level in
                Circle()
                    .frame(width: 10, height: 10)
                    .foregroundColor(level <= intensity ? .accentColor : Color.accentColor.opacity(0.3))
                    .scaleEffect(level == intensity && intensity > 0 ? 1.3 : 1)
                    .animation(.easeInOut(duration: 0.4), value: intensity)
            }
        }
        .accessibilityElement(children: .ignore)
    }
}

struct GlassCardSurface: View {
    var body: some View {
        Rectangle()
            .liquidGlass(.card, radius: 20)
    }
}

struct FavoriteButton: View {
    @Binding var isFavorited: Bool
    
    var body: some View {
        Button {
            withAnimation(.spring()) {
                isFavorited.toggle()
            }
        } label: {
            Image(systemName: isFavorited ? "heart.fill" : "heart")
                .font(.title2)
                .foregroundColor(isFavorited ? .red : Color.secondary)
                .padding(10)
                .background(Color.white.opacity(0.25))
                .clipShape(Circle())
                .shadow(color: Color.primary.opacity(0.15), radius: 4, x: 0, y: 2)
                .scaleEffect(isFavorited ? 1.3 : 1)
                .animation(.spring(), value: isFavorited)
        }
    }
}

struct CompletionView: View {
    let suggestedDecks: [DeckModel]
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Well done!")
                .font(.largeTitle.weight(.bold))
                .foregroundColor(.primary)
                .accessibilityAddTraits(.isHeader)
            
            Text("You might also enjoy:")
                .font(.headline)
                .foregroundColor(.secondary)
                .padding(.bottom, 12)
            
            VStack(spacing: 16) {
                ForEach(suggestedDecks) { deck in
                    SuggestedDeckCardView(deck: deck)
                        .shadow(color: Color.primary.opacity(0.08), radius: 8, x: 0, y: 4)
                        .accessibilityElement(children: .combine)
                        .accessibilityHint("Opens \(deck.title ?? "deck") details")
                }
            }
        }
        .padding(28)
        .liquidGlass(.card, radius: 24)
        .padding(.vertical, 8)
    }
}

struct SuggestedDeckCardView: View {
    let deck: DeckModel
    
    var body: some View {
        HStack(spacing: 16) {
            if let cover = deck.cover, !cover.isEmpty {
                Image(cover)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 60, height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)
            } else {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.accentColor.opacity(0.3))
                    .frame(width: 60, height: 60)
                    .overlay(Text(deck.vibe?.prefix(1).uppercased() ?? "?")
                        .font(.title2.weight(.bold))
                        .foregroundColor(.white)
                    )
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text(deck.title ?? "Untitled Deck")
                    .font(.headline)
                    .foregroundColor(.primary)
                if let subtitle = deck.subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                HStack(spacing: 12) {
                    if let category = deck.category {
                        Label(category, systemImage: "tag.fill")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    if let length = deck.defaultLengthMinutes {
                        Label("\(length) min", systemImage: "clock.fill")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.headline)
                .foregroundColor(Color.secondary)
        }
        .padding(16)
        .liquidGlass(.card, radius: 20)
    }
}

struct PremiumEmptyStateView: View {
    let message: String
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray")
                .font(.system(size: 48, weight: .light))
                .foregroundColor(Color.secondary.opacity(0.5))
            
            Text(message)
                .font(.title3.weight(.medium))
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
        }
        .padding(24)
        .liquidGlass(.card, radius: 20)
        .shadow(color: Color.primary.opacity(0.1), radius: 10, x: 0, y: 6)
    }
}

// MARK: - Preview

#Preview {
    DeckGameView(
        deck: DeckModel(
            id: "1",
            title: "Test Deck",
            subtitle: "Connect with others",
            vibe: "connect",
            mood: nil,
            category: "Social",
            cover: "test_cover",
            defaultLengthMinutes: 20,
            pacingProfile: nil,
            cardIds: ["1", "5", "9"],
            displayTitle: nil
        ),
        players: [
            Player(name: "A"),
            Player(name: "B")
        ],
        cards: [
            CardModel(
                id: "1",
                deckId: "1",
                type: "prompt",
                intensity: 2,
                tags: ["sample"],
                text: "Sample Card Text"
            ),
            CardModel(
                id: "5",
                deckId: "1",
                type: "prompt",
                intensity: 1,
                tags: ["sample"],
                text: "Another interesting prompt goes here."
            ),
            CardModel(
                id: "9",
                deckId: "1",
                type: "prompt",
                intensity: 3,
                tags: ["sample"],
                text: "Final challenging prompt to complete the deck."
            )
        ]
    )
}
