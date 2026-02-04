import SwiftUI

struct LibraryView: View {
    @StateObject var aiStore = AIDeckStore.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !aiStore.saved.isEmpty {
                    Text("Your AI decks")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, Theme.screenMargin)
                    LazyVStack(spacing: 12) {
                        ForEach(aiStore.asDeckModels(), id: \.deck.id) { item in
                            DeckRow(deck: item.deck, vibe: VibeMode.connect, onTap: {}, onQuickPlay: {})
                                .padding(.horizontal, Theme.screenMargin)
                        }
                    }
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 48, weight: .semibold))
                            .foregroundStyle(Theme.accent)
                        Text("No saved AI decks yet")
                            .font(.title3.weight(.semibold))
                        Text("Create with AI from Play or Decks to save your custom decks here.")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 300)
                    .glassEffect(.regular, in: .rect(cornerRadius: Theme.cornerRadiusCard))
                    .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadiusCard).stroke(Color.white.opacity(0.16), lineWidth: 1))
                    .padding(Theme.screenMargin)
                }
            }
        }
        .liquidGradientBackground()
        .navigationTitle("Games")
    }
}

#Preview {
    NavigationStack { LibraryView() }
}
