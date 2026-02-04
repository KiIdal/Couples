//
//  CouplesGame2_0App.swift
//  CouplesGame2.0
//
//  Created by Even Kildal on 04/02/2026.
//

import SwiftUI
import SwiftData

@main
struct CouplesGame2_0App: App {
    @StateObject var contentStore = ContentStore()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            PreloadScreen()
                .environmentObject(contentStore)
        }
        .modelContainer(sharedModelContainer)
    }
}
