import SwiftUI

public struct FavoritesView: View {
    enum Segment: String, CaseIterable, Identifiable { case decks = "Decks", cards = "Cards"; var id: String { rawValue } }

    @EnvironmentObject var contentStore: ContentStore
    @StateObject private var aiStore = AIDeckStore.shared
    @State private var selected: Segment = .decks
    @State private var selectedDeckForPreview: DeckModel? = nil
    @Namespace private var segmentedNS

    private var favoriteDeckIDs: Set<String> { Set(WarmUpPersistence.loadFavorites()) }
    private var allDecks: [DeckModel] { contentStore.content?.content.decks ?? [] }
    private var favoriteDecks: [DeckModel] { allDecks.filter { favoriteDeckIDs.contains($0.id) } }
    private var aiDecks: [DeckModel] { aiStore.asDeckModels().map { $0.deck } }

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.verticalSpacing16) {
                header
                segmented
                content
                    .padding(.horizontal, Theme.screenMargin)
            }
            .padding(.bottom, Theme.verticalSpacing24)
            .padding(.top, Theme.verticalSpacing16)
        }
        .scrollIndicators(.hidden)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .liquidGradientBackground()
        .sheet(item: $selectedDeckForPreview) { deck in
            DeckPreviewSheet(deck: deck, vibe: .connect, onClose: { selectedDeckForPreview = nil }, onStart: {
                selectedDeckForPreview = nil
                NotificationCenter.default.post(name: Notification.Name("StartDeckFromFavorites"), object: nil, userInfo: ["deckId": deck.id])
            })
            .presentationDetents([.medium])
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.verticalSpacing8) {
            Text("Library")
                .font(Theme.titleFont)
                .foregroundColor(.primary)
            Text("Your saved decks and cards.")
                .font(Theme.secondaryFont)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, Theme.screenMargin)
        .padding(.top, Theme.verticalSpacing8)
    }

    private var segmented: some View {
        GlassEffectContainer(spacing: 16) {
            ZStack {
                // Rail
                Capsule()
                    .frame(height: 38)
                    .glassEffect(.regular, in: .capsule)
                    .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))

                // Moving thumb
                GeometryReader { proxy in
                    let half = proxy.size.width / 2
                    let x = selected == .decks ? 0 : half
                    RoundedRectangle(cornerRadius: 19, style: .continuous)
                        .frame(width: half - 8, height: 38 - 8)
                        .offset(x: x + 4, y: 4)
                        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 19))
                        .matchedGeometryEffect(id: "fav-thumb", in: segmentedNS)
                        .animation(.easeOut(duration: 0.22), value: selected)
                }
                .allowsHitTesting(false)

                HStack(spacing: 0) {
                    ForEach(Segment.allCases) { seg in
                        Button(action: { withAnimation(.easeOut(duration: 0.22)) { selected = seg } }) {
                            Text(seg.rawValue)
                                .font(.callout.weight(selected == seg ? .semibold : .medium))
                                .foregroundStyle(selected == seg ? .primary : .secondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
            }
        }
        .frame(height: 38)
        .padding(.horizontal, Theme.screenMargin)
        .sensoryFeedback(SensoryFeedback.selection, trigger: selected)
    }

    @ViewBuilder
    private var content: some View {
        switch selected {
        case .decks:
            decksGrid
        case .cards:
            comingSoon
        }
    }

    private var decksGrid: some View {
        Group {
            if favoriteDecks.isEmpty && aiDecks.isEmpty {
                emptyState
            } else {
                let columns = [GridItem(.flexible(), spacing: Theme.verticalSpacing16), GridItem(.flexible(), spacing: Theme.verticalSpacing16)]
                let merged: [DeckModel] = {
                    var seen = Set<String>()
                    var out: [DeckModel] = []
                    for d in favoriteDecks + aiDecks {
                        if !seen.contains(d.id) {
                            seen.insert(d.id)
                            out.append(d)
                        }
                    }
                    return out
                }()
                LazyVGrid(columns: columns, spacing: Theme.verticalSpacing16) {
                    ForEach(merged) { deck in
                        DeckTile(
                            deck: deck,
                            vibe: .connect,
                            badgeText: nil,
                            onTap: { selectedDeckForPreview = deck },
                            onQuickPlay: {
                                NotificationCenter.default.post(name: Notification.Name("StartDeckFromFavorites"), object: nil, userInfo: ["deckId": deck.id])
                            },
                            isFavorite: true
                        )
                    }
                }
            }
        }
    }

    private var comingSoon: some View {
        GlassEffectContainer(spacing: 12) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "heart")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("Saved Cards")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                }
                Text("Coming soon: your saved prompts will appear here.")
                    .font(Theme.secondaryFont)
                    .foregroundStyle(.secondary)
                Button {
                    NotificationCenter.default.post(name: Notification.Name("ShowDecks"), object: nil)
                } label: {
                    HStack { Spacer(); Text("Browse Decks").font(Theme.sectionFont); Spacer() }
                        .foregroundStyle(.primary)
                }
                .buttonStyle(.glassProminent)
                .tint(Theme.accent)
            }
        }
        .padding(16)
        .liquidGlass(.card, radius: Theme.cornerRadiusCard)
    }

    private var emptyState: some View {
        GlassEffectContainer(spacing: 12) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "heart")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("No favorites yet")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                }
                Text("Save decks to build your library. You can favorite from any deck tile or during a game.")
                    .font(Theme.secondaryFont)
                    .foregroundStyle(.secondary)
                Button {
                    NotificationCenter.default.post(name: Notification.Name("ShowDecks"), object: nil)
                } label: {
                    HStack { Spacer(); Text("Browse Decks").font(Theme.sectionFont); Spacer() }
                        .foregroundStyle(.primary)
                }
                .buttonStyle(.glassProminent)
                .tint(Theme.accent)
            }
        }
        .padding(16)
        .liquidGlass(.card, radius: Theme.cornerRadiusCard)
        .padding(.top, Theme.verticalSpacing16)
    }
}

#Preview {
    NavigationStack { FavoritesView().environmentObject(ContentStore()) }
}
