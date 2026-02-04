//
//  ContentView.swift
//  CouplesGame2.0
//
//  Created by Even Kildal on 04/02/2026.
//

import SwiftUI
import SwiftData
import Combine

struct ContentView: View {
    @EnvironmentObject var contentStore: ContentStore
    private enum Tab: Hashable { case play, decks, favorites, games, settings }
    @State private var selectedTab: Tab = .play

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack { PlayView() }
                .tabItem { Label("Play", systemImage: "sparkles") }
                .tag(Tab.play)

            NavigationStack { DecksView() }
                .tabItem { Label("Decks", systemImage: "square.stack.3d.up") }
                .tag(Tab.decks)

            NavigationStack { FavoritesView() }
                .tabItem { Label("Favorites", systemImage: "heart") }
                .tag(Tab.favorites)

            NavigationStack { GamesView() }
                .tabItem { Label("Games", systemImage: "gamecontroller") }
                .tag(Tab.games)

            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(Tab.settings)
        }
        .tint(BrandColors.accent)
        .liquidGradientBackground()
        .task {
            await contentStore.loadInitial()
            await contentStore.refreshRemote(force: false)
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("ShowDecks"))) { _ in
            selectedTab = .decks
        }
    }
}

#Preview {
    ContentView()
}

