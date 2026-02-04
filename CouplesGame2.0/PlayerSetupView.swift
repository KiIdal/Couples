// Reminder: Update the Theme struct to have proper accent color fallback as previously described.

import SwiftUI
import UIKit

struct PlayerSetupView: View {
    @State private var playerCount: Int = 2
    @State private var players: [Player] = []
    @State private var randomizeTurnOrder: Bool = false
    @State private var isLoading: Bool = true
    @State private var loadError: String? = nil

    var onDone: (_ players: [Player], _ randomizeTurnOrder: Bool) -> Void
    @Environment(\.dismiss) private var dismiss

    let minPlayers = 2
    let maxPlayers = 6

    // Default player names for first two players
    private func defaultName(for index: Int) -> String {
        switch index {
        case 0: return "You"
        case 1: return "Partner"
        default: return "Player \(index + 1)"
        }
    }

    var body: some View {
        ZStack {
            // Background with ultraThinMaterial
            Color.clear
                .background(.ultraThinMaterial)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text("Player Setup")
                    .font(.largeTitle.bold())
                    .foregroundColor(Theme.accent)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 16)

                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: Theme.accent))
                        .frame(minHeight: 120)
                } else if let error = loadError {
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 48))
                            .foregroundColor(.red)
                        Text(error)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        SecondaryGlassButton(title: "Retry", systemImage: "arrow.clockwise") {
                            loadOrInit()
                        }
                        .frame(minHeight: 44)
                    }
                    .padding()
                } else {
                    Form {
                        GroupedFormSection(header: "Number of Players") {
                            Picker("Players", selection: Binding(
                                get: { playerCount },
                                set: { newValue in
                                    playerCount = newValue
                                    resizeList(newValue)
                                }
                            )) {
                                ForEach(minPlayers...maxPlayers, id: \.self) { n in
                                    Text("\(n) players")
                                        .tag(n)
                                }
                            }
                            .pickerStyle(.menu)
                            .frame(minHeight: 44)
                            .accessibilityLabel("Number of Players")
                        }

                        GroupedFormSection(header: "Player Details") {
                            ForEach(0..<playerCount, id: \.self) { ix in
                                HStack(spacing: 12) {
                                    Text("Player \(ix + 1):")
                                        .font(.callout.weight(.medium))
                                        .frame(minWidth: 80, alignment: .leading)
                                        .accessibilityHidden(true)

                                    TextField("", text: Binding(
                                        get: {
                                            if players.indices.contains(ix) {
                                                if players[ix].name.isEmpty {
                                                    return defaultName(for: ix)
                                                }
                                                return players[ix].name
                                            } else {
                                                return defaultName(for: ix)
                                            }
                                        },
                                        set: { newVal in
                                            guard players.indices.contains(ix) else { return }
                                            players[ix].name = newVal
                                        }
                                    ))
                                    .textFieldStyle(.roundedBorder)
                                    .frame(minHeight: 44)
                                    .accessibilityLabel("Name for player \(ix + 1)")
                                    .disableAutocorrection(true)
                                    .textInputAutocapitalization(.words)
                                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)

                                    Picker("Gender", selection: Binding(
                                        get: {
                                            players.indices.contains(ix) ? players[ix].gender : .undisclosed
                                        },
                                        set: { newVal in
                                            if players.indices.contains(ix) {
                                                players[ix].gender = newVal
                                            }
                                        }
                                    )) {
                                        ForEach(Gender.allCases) { g in
                                            Text(g.label).tag(g)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                    .frame(width: 90)
                                    .frame(minHeight: 44)
                                    .accessibilityLabel("Gender for player \(ix + 1)")
                                }
                                .padding(.vertical, 6)
                            }
                        }

                        GroupedFormSection(header: "") {
                            VStack(alignment: .leading, spacing: 0) {
                                Toggle(isOn: $randomizeTurnOrder) {
                                    Text("Randomize turn order")
                                        .font(.body)
                                }
                                .toggleStyle(SwitchToggleStyle(tint: Theme.accent))
                                .frame(minHeight: 44)
                            }
                        }

                        GroupedFormSection(header: "") {
                            VStack(alignment: .leading, spacing: 12) {
                                GlassButton(title: "Save & Start", systemImage: "play.fill") {
                                    let trimmed = players.prefix(playerCount).map { p in
                                        Player(id: p.id, name: p.name.trimmingCharacters(in: .whitespaces), gender: p.gender)
                                    }.filter { !$0.name.isEmpty }
                                    if trimmed.count == playerCount {
                                        onDone(trimmed, randomizeTurnOrder)
                                    }
                                }
                                .disabled(players.prefix(playerCount).contains { $0.name.trimmingCharacters(in: .whitespaces).isEmpty })
                                .frame(minHeight: 44)

                                SecondaryGlassButton(title: "Cancel", systemImage: "xmark") {
                                    dismiss()
                                }
                                .frame(minHeight: 44)
                            }
                        }
                    }
                    .formStyle(.grouped)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                }
            }
            .padding(20)
            .onChange(of: randomizeTurnOrder) { oldValue, newValue in
                let generator = UIImpactFeedbackGenerator(style: .medium)
                generator.impactOccurred()
            }
            .onAppear {
                loadOrInit()
            }
        }
    }

    private func loadOrInit() {
        isLoading = true
        loadError = nil
        DispatchQueue.global(qos: .userInitiated).async {
            // Simulate loading delay
            Thread.sleep(forTimeInterval: 0.3)
            let saved = WarmUpPersistence.loadPlayers()
            DispatchQueue.main.async {
                if saved.count >= minPlayers && saved.count <= maxPlayers {
                    players = saved
                    playerCount = saved.count
                } else {
                    players = (0..<maxPlayers).map { _ in
                        Player(id: UUID(), name: "", gender: .undisclosed)
                    }
                    playerCount = minPlayers
                }
                randomizeTurnOrder = false
                isLoading = false
            }
        }
    }

    private func resizeList(_ to: Int) {
        if players.count < to {
            players.append(contentsOf: (players.count..<to).map { _ in Player(id: UUID(), name: "", gender: .undisclosed) })
        } else if players.count > to {
            players = Array(players.prefix(to))
        }
    }
}

