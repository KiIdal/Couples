import SwiftUI

public struct GamesHubView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var path: [String] = []

    public init() {}

    public var body: some View {
        NavigationStack(path: $path) {
            List {
                NavigationLink("Tic‑Tac‑Toe", value: "TicTacToe")
                NavigationLink("Drinking Game", value: "DrinkingGame")
                NavigationLink("Memory Match (Couples)", value: "MemoryMatch")
            }
            .listStyle(.plain)
            .navigationTitle("Games")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
            .navigationDestination(for: String.self) { value in
                switch value {
                case "TicTacToe":
                    MicroGameTicTacToeView()
                case "DrinkingGame":
                    MicroGameDrinkingView()
                default:
                    EmptyView()
                }
            }
        }
    }
}

private struct MicroGameTicTacToeView: View {
    @State private var board: [[Int]] = Array(repeating: Array(repeating: 0, count: 3), count: 3)
    // 0 = blank, 1 = X, 2 = O

    var body: some View {
        VStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { col in
                        Button {
                            let current = board[row][col]
                            let next = (current + 1) % 3
                            board[row][col] = next
                        } label: {
                            Text(symbol(for: board[row][col]))
                                .font(.system(size: 48, weight: .bold, design: .monospaced))
                                .frame(width: 80, height: 80)
                                .background(Color(white: 0.9))
                                .cornerRadius(8)
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
        }
        .padding()
        .navigationTitle("Tic‑Tac‑Toe")
    }

    private func symbol(for state: Int) -> String {
        switch state {
        case 1: return "X"
        case 2: return "O"
        default: return ""
        }
    }
}

private struct MicroGameDrinkingView: View {
    @State private var currentRuleIndex = 0
    private let rules = [
        "Take a sip every time someone laughs.",
        "Finish your drink if you drop your cup.",
        "Make a rule that everyone must follow.",
        "Everyone drinks when the music stops.",
        "Choose someone to drink with you."
    ]

    var body: some View {
        VStack(spacing: 20) {
            ScrollView {
                Text(rules[currentRuleIndex])
                    .font(.title2)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            Button("Next rule") {
                currentRuleIndex = (currentRuleIndex + 1) % rules.count
            }
            .buttonStyle(.borderedProminent)
            .padding(.bottom)
        }
        .padding()
        .navigationTitle("Drinking Game")
    }
}

#Preview {
    NavigationStack {
        GamesHubView()
    }
}
