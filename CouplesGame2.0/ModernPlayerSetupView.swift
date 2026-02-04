import SwiftUI

// MARK: - Setup Deck Theme + Background (scoped to Player Setup)
private struct SetupDeckTheme {
    let background: [Color]
    let accent: Color

    static func forDeck(_ deck: DeckModel?) -> SetupDeckTheme {
        guard let deck = deck else { return SetupDeckTheme(background: [Theme.accent.opacity(0.8), Theme.accent.opacity(0.4), .black], accent: Theme.accent) }
        let mode = (deck.vibe ?? "").lowercased()
        let mood = (deck.mood ?? "").lowercased()
        let accent: Color = {
            if mode == VibeMode.connect.rawValue {
                switch mood { case "warm": return Theme.accentSun; case "balanced": return Theme.accentPlum; case "deep": return Theme.accentTwilight; default: return Theme.accent }
            } else if mode == VibeMode.play.rawValue {
                switch mood { case "flirty": return Theme.accentSupport; case "bold": return Theme.accentOrange; case "spicy": return Theme.accentChili; default: return Theme.accent }
            } else { return Theme.accent }
        }()
        let baseDark = Color.black
        let background: [Color] = {
            if mode == VibeMode.connect.rawValue {
                switch mood {
                case "warm": return [Theme.accentSun.opacity(0.85), Color(red:0.98,green:0.74,blue:0.52).opacity(0.55), baseDark]
                case "balanced": return [Theme.accentPlum.opacity(0.85), Color(red:0.74,green:0.62,blue:0.86).opacity(0.50), baseDark]
                case "deep": return [Theme.accentTwilight.opacity(0.88), Color(red:0.44,green:0.52,blue:0.90).opacity(0.50), baseDark]
                default: return [accent.opacity(0.85), accent.opacity(0.45), baseDark]
                }
            } else {
                switch mood {
                case "flirty": return [Theme.accentSupport.opacity(0.85), Color(red:1.00,green:0.74,blue:0.68).opacity(0.55), baseDark]
                case "bold": return [Theme.accentOrange.opacity(0.88), Color(red:1.00,green:0.82,blue:0.54).opacity(0.55), baseDark]
                case "spicy": return [Theme.accentChili.opacity(0.90), Color(red:0.98,green:0.54,blue:0.52).opacity(0.52), baseDark]
                default: return [accent.opacity(0.85), accent.opacity(0.45), baseDark]
                }
            }
        }()
        return SetupDeckTheme(background: background, accent: accent)
    }
}

// MARK: - Player Setup (premium, minimal, consistent with Play)
struct ModernPlayerSetupView: View {
    let deck: DeckModel?
    let initialPlayerCount: Int
    let initialPlayerNames: [String]
    let initialGenders: [Gender]
    let onDone: ([Player]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var players: [PlayerConfig] = []
    @FocusState private var focusedPlayerID: UUID?

    private let minPlayers = 2
    private let maxPlayers = 6

    private var setupTheme: SetupDeckTheme { SetupDeckTheme.forDeck(deck) }

    init(deck: DeckModel,
         initialPlayerCount: Int,
         initialPlayerNames: [String],
         initialGenders: [Gender],
         onDone: @escaping ([Player]) -> Void) {
        self.deck = deck
        self.initialPlayerCount = initialPlayerCount
        self.initialPlayerNames = initialPlayerNames
        self.initialGenders = initialGenders
        self.onDone = onDone
        // _players will be set in onAppear to allow FocusState wiring
    }
    
    init(
         initialPlayerCount: Int,
         initialPlayerNames: [String],
         initialGenders: [Gender],
         onDone: @escaping ([Player]) -> Void
    ) {
        self.deck = nil
        self.initialPlayerCount = initialPlayerCount
        self.initialPlayerNames = initialPlayerNames
        self.initialGenders = initialGenders
        self.onDone = onDone
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.clear
                    .liquidGradientBackground()
                    .ignoresSafeArea()

                VStack(spacing: Theme.verticalSpacing16) {
                    ScrollView {
                        VStack(spacing: Theme.verticalSpacing16) {
                            if let deck {
                                DeckSummaryHeaderCard(deck: deck)
                                    .padding(.horizontal, Theme.screenMargin)
                            }

                            PlayersCard(players: $players,
                                        focusedPlayerID: _focusedPlayerID,
                                        minPlayers: minPlayers,
                                        maxPlayers: maxPlayers,
                                        accent: setupTheme.accent,
                                        onIncrement: { hapticBump(); addPlayer() },
                                        onDecrement: { hapticBump(); removePlayer() })
                                .padding(.horizontal, Theme.screenMargin)
                                .padding(.bottom, Theme.verticalSpacing24)
                        }
                        .padding(.top, 4)
                    }
                    .scrollIndicators(.hidden)
                    .background(Color.clear)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top) {
                HStack {
                    ZStack {
                        Button(action: {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            dismiss()
                        }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .semibold))
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular, in: .circle)
                        .overlay(Circle().stroke(Color.white.opacity(0.16), lineWidth: 1))
                        .overlay(Circle().stroke(Color.black.opacity(0.06), lineWidth: 1).blendMode(.multiply))
                    }
                    .zIndex(10)
                    .allowsHitTesting(true)

                    Spacer()
                }
                .padding(.horizontal, Theme.screenMargin)
                .padding(.top, 6)
            }
            .safeAreaInset(edge: .bottom) {
                BottomActionBar(enabled: canStart, tint: setupTheme.accent, action: startTapped)
                    .background(Color.clear)
            }
            .onAppear(perform: configureInitialPlayers)
        }
    }

    private var canStart: Bool {
        players.allSatisfy { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private func configureInitialPlayers() {
        var result: [PlayerConfig] = []
        let count = max(minPlayers, min(maxPlayers, initialPlayerCount))
        for i in 0..<count {
            let name = i < initialPlayerNames.count ? initialPlayerNames[i] : ""
            let g: Gender = i < initialGenders.count ? initialGenders[i] : .undisclosed
            let pronouns = PronounsChoice.from(gender: g)
            result.append(PlayerConfig(name: name, pronouns: pronouns))
        }
        players = result
        // Focus first empty on appear
        if let idx = players.firstIndex(where: { $0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            focusedPlayerID = players[idx].id
        }
    }

    private func addPlayer() {
        guard players.count < maxPlayers else { return }
        let new = PlayerConfig(name: "", pronouns: .unspecified)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            players.append(new)
        }
        // focus the newly added player
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            focusedPlayerID = new.id
        }
    }

    private func removePlayer() {
        guard players.count > minPlayers else { return }
        focusedPlayerID = nil
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            _ = players.popLast()
        }
        DispatchQueue.main.async {
            if let last = players.last { focusedPlayerID = last.id }
        }
    }

    private func startTapped() {
        guard canStart else { return }
        let output: [Player] = players.map { cfg in
            // Assuming Player has an initializer (name: String, gender: Gender)
            Player(name: cfg.name.trimmingCharacters(in: .whitespacesAndNewlines), gender: cfg.pronouns.toGender())
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        onDone(output)
    }

    private func hapticBump() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

// MARK: - Deck Summary Header Card
private struct DeckSummaryHeaderCard: View {
    let deck: DeckModel

    private var modeLabel: String {
        if let vibe = deck.vibe?.lowercased() {
            if vibe == VibeMode.connect.rawValue {
                return "Connect"
            } else if vibe == VibeMode.play.rawValue {
                return "Play"
            }
        }
        return ""
    }

    private var pills: [String] {
        var out: [String] = []
        if let m = deck.defaultLengthMinutes {
            out.append("\(m) min")
        }
        out.append("2\u{00A0}players")
        if !modeLabel.isEmpty {
            out.append(modeLabel)
        }
        var tags: [String] = []
        if let cat = deck.category, !cat.isEmpty {
            tags.append(cat)
        }
        if let mood = deck.mood, !mood.isEmpty {
            tags.append(mood.capitalized)
        }
        if !tags.isEmpty {
            out.append(contentsOf: tags.prefix(2))
        }
        return out
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                DeckCoverView(deckId: deck.id, corner: 12, remoteURL: deck.cover)
                    .frame(width: 60, height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(deck.title ?? deck.gridTitle)
                        .font(.headline.weight(.semibold))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    if let subtitle = deck.subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
            }

            ScrollView(.horizontal, showsIndicators: false) {
                GlassEffectContainer(spacing: 8) {
                    HStack(spacing: 8) {
                        ForEach(pills, id: \.self) { pill in
                            Text(pill)
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .padding(.horizontal, 10)
                                .frame(minHeight: 28)
                                .glassEffect(.regular, in: .capsule)
                                .overlay(Capsule(style: .continuous).stroke(Color.white.opacity(0.18), lineWidth: 1))
                        }
                    }
                }
                .padding(.vertical, 2)
                .contentMargins(.horizontal, 2)
            }
        }
        .padding(12)
        .liquidGlass(.card, radius: Theme.cornerRadiusCard)
    }
}

// MARK: - Players Card
private struct PlayersCard: View {
    @Binding var players: [PlayerConfig]
    @FocusState var focusedPlayerID: UUID?
    let minPlayers: Int
    let maxPlayers: Int
    let accent: Color
    let onIncrement: () -> Void
    let onDecrement: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Players")
                    .font(.title3.weight(.semibold))
                    .foregroundColor(.primary)
                Spacer()
                PlayersCountRow(count: players.count, min: minPlayers, max: maxPlayers, accent: accent, onDecrement: onDecrement, onIncrement: onIncrement)
            }

            VStack(spacing: 8) {
                ForEach(players, id: \.id) { player in
                    PlayerRow(player: binding(for: player.id))
                        .focused($focusedPlayerID, equals: player.id)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.85), value: players.map(\.id))
        }
        .padding(12)
        .liquidGlass(.card, radius: Theme.cornerRadiusCard)
    }

    private func binding(for id: UUID) -> Binding<PlayerConfig> {
        Binding(
            get: {
                players.first(where: { $0.id == id }) ?? PlayerConfig(name: "", pronouns: .unspecified)
            },
            set: { newValue in
                if let index = players.firstIndex(where: { $0.id == id }) {
                    players[index] = newValue
                }
            }
        )
    }
}

private struct PlayersCountRow: View {
    let count: Int
    let min: Int
    let max: Int
    let accent: Color
    let onDecrement: () -> Void
    let onIncrement: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: onDecrement) {
                Image(systemName: "minus")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 36, height: 36)
                    .foregroundColor(.primary)
            }
            .disabled(count <= min)
            .opacity(count <= min ? 0.4 : 1)

            Divider().frame(height: 20).opacity(0.18)

            Text("\(count)")
                .font(.headline.weight(.semibold))
                .frame(minWidth: 44)

            Divider().frame(height: 20).opacity(0.18)

            Button(action: onIncrement) {
                Image(systemName: "plus")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 36, height: 36)
                    .foregroundColor(accent)
            }
            .disabled(count >= max)
            .opacity(count >= max ? 0.4 : 1)
        }
        .padding(4)
        .glassEffect(.regular, in: .capsule)
        .overlay(Capsule(style: .continuous).stroke(accent.opacity(0.3), lineWidth: 1))
    }
}

private struct PlayerRow: View {
    @Binding var player: PlayerConfig

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(initials: player.initials)
            VStack(alignment: .leading, spacing: 6) {
                TextField("Name", text: $player.name)
                    .font(.headline)
                    .textContentType(.name)
                    .textInputAutocapitalization(.words)
                    .disableAutocorrection(true)
                    .submitLabel(.done)
                Rectangle()
                    .fill(Color.primary.opacity(0.12))
                    .frame(height: 1)
            }
            PronounsMenuPill(selection: $player.pronouns)
        }
        .padding(10)
        .glassEffect(.regular, in: .rect(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
    }
}

private struct AvatarView: View {
    let initials: String

    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [Theme.accent.opacity(0.6), Theme.accent.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing))
            Text(initials)
                .font(.headline.weight(.bold))
                .foregroundStyle(.primary)
        }
        .frame(width: 36, height: 36)
    }
}

private struct PronounsMenuPill: View {
    @Binding var selection: PronounsChoice
    @State private var showCustomSheet = false
    @State private var customText: String = ""

    var body: some View {
        Menu {
            Button("He/Him") { select(.heHim) }
            Button("She/Her") { select(.sheHer) }
            Button("They/Them") { select(.theyThem) }
            Button("Name only") { select(.unspecified) }
            Button("Custom…") { showCustomSheet = true }
        } label: {
            HStack(spacing: 6) {
                Text(selectionLabel)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .minimumScaleFactor(0.9)
                    .frame(minWidth: 110, alignment: .center)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
            }
            .padding(.horizontal, 12)
            .frame(minWidth: 120, minHeight: 32)
            .glassEffect(.regular, in: .capsule)
            .overlay(Capsule(style: .continuous).stroke(Color.white.opacity(0.16), lineWidth: 1))
            .contentShape(Rectangle())
            .fixedSize(horizontal: false, vertical: true)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showCustomSheet) {
            NavigationStack {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Custom pronouns")
                        .font(.headline)
                    TextField("Enter pronouns", text: $customText)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                        .padding(8)
                        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 1))
                    Spacer()
                    Button("Use") {
                        selection = .unspecified
                        showCustomSheet = false
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
                .navigationTitle("Pronouns")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showCustomSheet = false } } }
            }
            .presentationDetents([.medium])
        }
    }

    private var selectionLabel: String {
        selection.label
    }

    private func select(_ value: PronounsChoice) {
        UISelectionFeedbackGenerator().selectionChanged()
        selection = value
    }
}

private struct BottomActionBar: View {
    let enabled: Bool
    let tint: Color
    let action: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text("You can change names anytime in Settings.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Button {
                if enabled { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
                action()
            } label: {
                Text("Start")
                    .font(Theme.sectionFont)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryGlassCTA())
            .disabled(!enabled)
            .opacity(enabled ? 1 : 0.6)
        }
        .padding(.horizontal, Theme.screenMargin)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }
}

// MARK: - Supporting types
struct PlayerConfig: Identifiable, Hashable {
    let id: UUID = UUID()
    var name: String
    var pronouns: PronounsChoice

    var initials: String {
        let parts = name.split(separator: " ")
        let first = parts.first?.first.map { String($0) } ?? ""
        let second = parts.dropFirst().first?.first.map { String($0) } ?? ""
        let combined = (first + second)
        return combined.isEmpty ? "🙂" : combined.uppercased()
    }
}

enum PronounsChoice: Hashable {
    case heHim, sheHer, theyThem, unspecified

    var label: String {
        switch self {
        case .heHim: return "He/Him"
        case .sheHer: return "She/Her"
        case .theyThem: return "They/Them"
        case .unspecified: return "Name only"
        }
    }

    static func from(gender: Gender) -> PronounsChoice {
        switch gender {
        case .male: return .heHim
        case .female: return .sheHer
        default: return .unspecified
        }
    }

    func toGender() -> Gender {
        switch self {
        case .heHim: return .male
        case .sheHer: return .female
        case .theyThem: return .undisclosed
        case .unspecified: return .undisclosed
        }
    }
}

