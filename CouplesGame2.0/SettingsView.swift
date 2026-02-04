import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var contentStore: ContentStore
    @State private var showPlayerSetup = false
    @State private var showClearFavsConfirm = false

    var body: some View {
        List {
            Section(header: Text("Players")) {
                Button {
                    showPlayerSetup = true
                } label: {
                    Label("Edit players", systemImage: "person.2")
                }
            }
            Section(header: Text("Favorites")) {
                Button(role: .destructive) {
                    showClearFavsConfirm = true
                } label: {
                    Label("Clear favorites", systemImage: "heart.slash")
                }
            }
#if DEBUG
            Section(header: Text("Remote Content")) {
                Button("Refresh content now") {
                    Task { await contentStore.refreshRemote(force: true) }
                }
            }
#endif
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.clear.liquidGradientBackground())
        .tint(BrandColors.accent)
        .listRowBackground(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Material.ultraThinMaterial)
        )
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle("Settings")
        .sheet(isPresented: $showPlayerSetup) {
            let saved = WarmUpPersistence.loadPlayers()
            let initialCount = max(2, min(8, saved.isEmpty ? 2 : saved.count))
            let names = saved.isEmpty ? ["You", "Partner"] : saved.map { $0.name }
            let genders = saved.isEmpty ? [.undisclosed, .undisclosed] : saved.map { $0.gender }
            ModernPlayerSetupView(
                initialPlayerCount: initialCount,
                initialPlayerNames: names,
                initialGenders: genders,
                onDone: { newPlayers in
                    WarmUpPersistence.savePlayers(newPlayers)
                    showPlayerSetup = false
                }
            )
        }
        .alert("Clear all favorite prompts?", isPresented: $showClearFavsConfirm) {
            Button("Clear Favorites", role: .destructive) {
                WarmUpPersistence.clearFavorites()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

#Preview {
    NavigationStack { SettingsView() }
}
