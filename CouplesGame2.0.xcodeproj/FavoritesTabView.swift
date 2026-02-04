import SwiftUI

struct FavoritesTabView: View {
    enum Segment: String, CaseIterable, Identifiable { case decks = "Decks", cards = "Cards"; var id: String { rawValue } }

    @EnvironmentObject var contentStore: ContentStore
    @State private var selected: Segment = .decks
    @State private var selectedDeckForPreview: DeckModel? = nil

    private var favoriteDeckIDs: Set<String> {
        Set(WarmUpPersistence.loadFavorites())
    }

    private var allDecks: [DeckModel] {
        contentStore.content?.content.decks ?? []
    }

    private var favoriteDecks: [DeckModel] {
        let ids = favoriteDeckIDs
        return allDecks.filter { ids.contains($0.id) }
    }

    var body: some View {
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
        HStack(spacing: 0) {
            ForEach(Segment.allCases) { seg in
                Button(action: { withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { selected = seg } }) {
                    Text(seg.rawValue)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(selected == seg ? .primary : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            ZStack {
                                if selected == seg {
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(.ultraThinMaterial)
                                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.18), lineWidth: 1))
                                }
                            }
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(.thinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
        .overlay(Capsule().stroke(Color.black.opacity(0.06), lineWidth: 1).blendMode(.multiply))
        .shadow(color: Color.black.opacity(0.10), radius: 16, x: 0, y: 8)
        .padding(.horizontal, Theme.screenMargin)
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
            if favoriteDecks.isEmpty {
                emptyState
            } else {
                let columns = [GridItem(.flexible(), spacing: Theme.verticalSpacing16), GridItem(.flexible(), spacing: Theme.verticalSpacing16)]
                LazyVGrid(columns: columns, spacing: Theme.verticalSpacing16) {
                    ForEach(favoriteDecks) { deck in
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
            .tonalGlassButton(height: 44, tint: Theme.accent)
        }
        .padding(16)
        .glassSurface(cornerRadius: Theme.cornerRadiusCard)
    }

    private var emptyState: some View {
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
            .tonalGlassButton(height: 44, tint: Theme.accent)
        }
        .padding(16)
        .glassSurface(cornerRadius: Theme.cornerRadiusCard)
        .padding(.top, Theme.verticalSpacing16)
    }
}

#Preview {
    NavigationStack { FavoritesTabView().environmentObject(ContentStore()) }
}
