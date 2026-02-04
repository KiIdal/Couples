import SwiftUI
import Combine

// MARK: - Session context shown on the sheet
struct ActiveSessionContext {
    let deckName: String
    let current: Int
    let total: Int
}

// MARK: - Clear sheet host background (kept in case you ever present as .sheet)
struct ClearSheetBackground: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView { UIView() }
    func updateUIView(_ uiView: UIView, context: Context) {
        DispatchQueue.main.async {
            uiView.superview?.backgroundColor = .clear
            uiView.superview?.superview?.backgroundColor = .clear
        }
    }
}

// Local Intent enum for the sheet
private enum Intent: String {
    case reconnect = "reconnect"
    case reset_tension = "reset_tension"
    case spark = "spark"
}

// MARK: - AICreateSheet
struct AICreateSheet: View {
    var mode: Mode
    var mood: Vibe
    var activeSession: ActiveSessionContext? = nil

    var onSaveAndPlay: (DeckModel, [CardModel]) -> Void
    var onSaveToLibrary: (DeckModel, [CardModel]) -> Void
    var onResumeCurrent: () -> Void
    var onDismiss: () -> Void

    @Environment(\.dismiss) private var dismiss

    // Networking & persistence
    @State private var service = AIDeckService()
    @State private var envelope: AIDeckEnvelope? = nil
    @State private var currentDeckDetail: DeckDetail? = nil
    @State private var isLoading: Bool = false
    @State private var errorMessage: String? = nil
    @State private var refineTask: Task<Void, Never>? = nil

    // Flow state
    private enum Step { case intent, promptControls, generating, preview }
    @State private var step: Step = .promptControls

    // Intent + prompt
    @State private var selectedIntent: Intent? = nil
    @State private var customPrompt: String = ""

    // Controls
    @State private var length: Int = 5
    @State private var intensity: Double = 0.5

    // Generation output (network backed)
    @State private var generatedDeck: DeckModel? = nil
    @State private var previewCards: [CardModel] = []
    @State private var seed: String? = nil

    // Generating cues
    @State private var cueIndex: Int = 0
    private let cues = ["Choosing tone…", "Balancing prompts…", "Final polish…"]

    // Micro-refine toggles (-1, 0, 1)
    @State private var lighten: Int = 0
    @State private var daresBias: Int = 0

    // Session arbitration
    @State private var showDecision: Bool = false

    // Focus
    @FocusState private var promptFocused: Bool

    // Local mode state (INHERITED — not shown to user)
    @State private var selectedMode: Mode = .connect

    // Advanced disclosure on preview
    @State private var showAdvanced: Bool = false

    // Computed effective mood that matches selected mode
    private var effectiveMood: Vibe {
        let vm: VibeMode = (selectedMode == .connect ? .connect : .play)
        let options = Vibe.options(for: vm)
        return options.contains(mood) ? mood : vm.defaultMood
    }

    // Accent (used lightly)
    private var sheetAccent: Color {
        selectedMode == .connect ? Theme.accentSun : Theme.accentSupport
    }

    // MARK: - Body (true overlay)
    var body: some View {
        ZStack {
            RadialGradient(
                gradient: Gradient(colors: [Color.black.opacity(0.08), .clear]),
                center: .center,
                startRadius: 0,
                endRadius: 800
            )
            .ignoresSafeArea()
            .onTapGesture { onDismiss() }

            floatingCard
                .transition(.scale(scale: 0.985).combined(with: .opacity))
        }
        .onAppear {
            selectedMode = mode
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                if step == .promptControls { promptFocused = true }
            }
        }
    }

    // MARK: - Floating card (single surface)
    private var floatingCard: some View {
        VStack(spacing: 12) {
            headerRow

            if let ctx = activeSession { sessionStrip(ctx) }

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    switch step {
                    case .intent: intentStep
                    case .promptControls: promptControlsStep
                    case .generating: generatingStep
                    case .preview: previewStep
                    }
                }
                .padding(.top, 6)
                .padding(.bottom, 10)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .padding(18)
        .frame(maxWidth: 520)
        .frame(maxHeight: 640)
        .glassEffect(.regular, in: .rect(cornerRadius: 30))
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(Color.white.opacity(0.20), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 28, y: 14)
        .padding(.horizontal, 18)
        .onTapGesture { } // consume taps inside card
    }

    // MARK: - Header (no Connect/Play UI here)
    private var headerRow: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("AI Deck")
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.secondary)

                Text(step == .preview ? "Preview" : "Create")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)
            }

            Spacer()

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary.opacity(0.75))
                    .padding(10)
                    .background(
                        Circle()
                            .fill(.ultraThinMaterial)
                            .opacity(0.60)
                    )
                    .overlay(
                        Circle().stroke(Color.white.opacity(0.10), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Session strip (quiet)
    private func sessionStrip(_ ctx: ActiveSessionContext) -> some View {
        HStack(spacing: 10) {
            Text("You’re mid-deck: \(ctx.deckName) (\(ctx.current)/\(ctx.total)).")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer(minLength: 8)

            Button("Resume", action: onResumeCurrent)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.primary.opacity(0.80))
                .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            Capsule(style: .continuous)
                .fill(Color.white.opacity(0.04))
        )
        .overlay(
            Capsule(style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: - Step 1: Intent (kept for future; not default)
    private var intentStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What do you want right now?")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)

            groupedIntentTiles

            promptField
        }
    }

    private var groupedIntentTiles: some View {
        let items: [(Intent, String, String)] = [
            (.reconnect, "Reconnect", "Gentle check-in"),
            (.reset_tension, "Reset tension", "Repair-first"),
            (.spark, "Spark", "Flirty energy")
        ]

        return HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { index in
                let item = items[index]
                Button {
                    if shouldPlayHaptics { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
                    selectedIntent = item.0
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.90)) { step = .promptControls }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) { promptFocused = true }
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.1).font(.headline).foregroundStyle(.primary)
                        Text(item.2).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(
                        Group {
                            if selectedIntent == item.0 {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color.white.opacity(0.09))
                            } else {
                                Color.clear
                            }
                        }
                    )
                }
                .buttonStyle(.plain)

                if index < items.count - 1 {
                    Rectangle()
                        .fill(Color.white.opacity(0.04))
                        .frame(width: 1)
                        .padding(.vertical, 10)
                }
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: - Prompt field (shared)
    private var promptField: some View {
        HStack(spacing: 10) {
            Image(systemName: "wand.and.stars")
                .font(.callout.weight(.semibold))
                .foregroundStyle(.secondary.opacity(0.85))

            TextField("Describe what you need…", text: $customPrompt)
                .textInputAutocapitalization(.sentences)
                .focused($promptFocused)
        }
        .padding(.horizontal, 14)
        .frame(height: 54)
        .background(
            Capsule(style: .continuous)
                .fill(Color.white.opacity(promptFocused ? 0.10 : 0.07))
        )
        .overlay(
            Capsule(style: .continuous)
                .stroke(promptFocused ? sheetAccent.opacity(0.35) : Color.gray.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: sheetAccent.opacity(promptFocused ? 0.12 : 0.0),
                radius: promptFocused ? 10 : 0,
                x: 0, y: 6)
        .animation(.easeInOut(duration: 0.18), value: promptFocused)
    }

    // MARK: - Step 2: Prompt + Controls (default)
    private var promptControlsStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Describe it in one line")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary.opacity(0.75))

            promptField

            suggestionRow

            controlPanel

            Button(action: generate) {
                HStack(spacing: 10) {
                    Image(systemName: "wand.and.stars")
                        .font(.headline)
                    Text("Generate deck")
                        .font(.headline)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
            }
            .buttonStyle(.plain)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.accentPlum)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Color.white.opacity(0.10), lineWidth: 1)
                    )
            )
            .shadow(color: Theme.accentPlum.opacity(0.20), radius: 18, y: 8)
        }
    }

    private var suggestionRow: some View {
        let hints = smartSuggestions()
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(hints, id: \.self) { hint in
                    Button {
                        if shouldPlayHaptics { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
                        customPrompt = hint
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { promptFocused = true }
                    } label: {
                        Text(hint)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color.white.opacity(0.045)))
                            .overlay(
                                Capsule().stroke(Color.gray.opacity(0.12), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 2)
        }
        .scrollClipDisabled(true)
        .padding(.horizontal, 2)
    }

    private var controlPanel: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Length")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            Picker("Length", selection: $length) {
                Text("3 min").tag(3)
                Text("5 min").tag(5)
                Text("8 min").tag(8)
                Text("12 min").tag(12)
            }
            .pickerStyle(.segmented)
            .tint(sheetAccent.opacity(0.55))

            Text("Intensity")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Text(selectedMode == .connect ? "Warm" : "Flirty")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Slider(value: $intensity, in: 0...1)
                    .controlSize(.small)
                    .tint(sheetAccent.opacity(0.22))

                Text(selectedMode == .connect ? "Deep" : "Spicy")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
        )
    }

    // MARK: - Step 3: Generating
    private var generatingStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(cues[min(cueIndex, cues.count - 1)])
                .font(.headline)
                .foregroundStyle(.primary)

            HStack(spacing: 10) { skeletonCard; skeletonCard; skeletonCard }

            if let errorMessage {
                VStack(spacing: 10) {
                    Text("Error: \(errorMessage)")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)

                    Button(action: generate) {
                        Text("Retry")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                    }
                    .buttonStyle(SecondaryGlassCTA())
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.white.opacity(0.10), lineWidth: 1)
                )
                .padding(.top, 8)
            }
        }
        .task(id: step) { await runCueAnimation() }
    }

    private var skeletonCard: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(Color.white.opacity(0.10))
            .frame(height: 120)
            .overlay(
                LinearGradient(
                    colors: [Color.clear, Color.white.opacity(0.18), Color.clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .offset(x: 180)
                .mask(RoundedRectangle(cornerRadius: 18).fill(Color.white.opacity(0.7)))
            )
    }

    // MARK: - Step 4: Preview (updated per instructions)
    private var previewStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let deck = generatedDeck,
               let detail = currentDeckDetail {

                previewHeader(deck: deck, detail: detail)

                previewCardPrimary

                advancedSection

                actionButtons
            }
        }
        .sheet(isPresented: $showDecision) { decisionSheet }
    }

    private func previewHeader(deck: DeckModel, detail: DeckDetail) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(cleanedTitle(deck.title ?? deck.gridTitle))
                .font(.title2.weight(.semibold))
                .foregroundStyle(.primary)

            HStack(spacing: 10) {
                MetaPill(text: "\(detail.defaultLengthMinutes ?? 3) min",
                         systemImage: "clock",
                         font: .caption.weight(.semibold))

                if let moodText = detail.mood, !moodText.isEmpty {
                    MetaPill(text: moodText.capitalized,
                             systemImage: "sparkles",
                             font: .caption.weight(.semibold))
                }

                MetaPill(text: "2 players",
                         systemImage: "person.2",
                         font: .caption.weight(.semibold))
            }
        }
    }

    private var previewCardPrimary: some View {
        Group {
            if let first = previewCards.first {
                VStack(alignment: .leading, spacing: 10) {
                    Text(curatedPreviewText(first.text))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("Swipe stack in game")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                )
            }
        }
    }

    private var advancedSection: some View {
        DisclosureGroup(isExpanded: $showAdvanced) {
            VStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Tone", systemImage: "sun.max")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Picker("Tone", selection: $lighten) {
                        Text("Lighter").tag(-1)
                        Text("Default").tag(0)
                        Text("Deeper").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .tint(sheetAccent.opacity(0.55))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Label("Format", systemImage: "flame")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Picker("Format", selection: $daresBias) {
                        Text("Dares").tag(1)
                        Text("Default").tag(0)
                        Text("Questions").tag(-1)
                    }
                    .pickerStyle(.segmented)
                    .tint(sheetAccent.opacity(0.55))
                }
            }
            .padding(.top, 8)
        } label: {
            HStack {
                Text("Advanced")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .onChange(of: lighten) { _, _ in scheduleRefine() }
        .onChange(of: daresBias) { _, _ in scheduleRefine() }
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {
                guard let id = currentDeckDetail?.id, let envelope = envelope else { return }
                AIDeckStore.shared.upsert(envelope)
                if let (deck, cards) = AIDeckStore.shared.model(for: id) {
                    if activeSession != nil {
                        showDecision = true
                    } else {
                        onSaveAndPlay(deck, cards)
                    }
                }
            } label: {
                Label("Save & Play", systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.accentPlum)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Color.white.opacity(0.10), lineWidth: 1)
                    )
            )
            .shadow(color: Theme.accentPlum.opacity(0.18), radius: 18, x: 0, y: 10)

            Button {
                guard let id = currentDeckDetail?.id, let envelope = envelope else { return }
                AIDeckStore.shared.upsert(envelope)
                if let (deck, cards) = AIDeckStore.shared.model(for: id) {
                    onSaveToLibrary(deck, cards)
                }
            } label: {
                Label("Save", systemImage: "folder")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
            }
            .buttonStyle(SecondaryGlassCTA())

            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.88)) { step = .promptControls }
            } label: {
                Text("Refine")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary.opacity(0.80))
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
    }

    private func curatedPreviewText(_ text: String?) -> String {
        let raw = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return "—" }

        var t = raw
        let removals = ["Player A:", "Player B:", "Both:", "Players:", "A:", "B:"]
        for r in removals { t = t.replacingOccurrences(of: r, with: "") }

        t = t.replacingOccurrences(of: "\n", with: " ")
        while t.contains("  ") { t = t.replacingOccurrences(of: "  ", with: " ") }
        t = t.trimmingCharacters(in: .whitespacesAndNewlines)

        let firstSentence: String = {
            if let dot = t.firstIndex(of: ".") {
                let s = String(t[..<dot]).trimmingCharacters(in: .whitespacesAndNewlines)
                if s.count >= 28 { return s + "." }
            }
            return t
        }()

        if firstSentence.count > 140 {
            let idx = firstSentence.index(firstSentence.startIndex, offsetBy: 140)
            return String(firstSentence[..<idx]).trimmingCharacters(in: .whitespacesAndNewlines) + "…"
        }
        return firstSentence
    }

    // MARK: - Advanced disclosure
    private var advancedRefineSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Advanced")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { showAdvanced.toggle() }
                } label: {
                    HStack(spacing: 6) {
                        Text(showAdvanced ? "Hide" : "Show")
                            .font(.footnote.weight(.semibold))
                        Image(systemName: showAdvanced ? "chevron.up" : "chevron.down")
                            .font(.footnote.weight(.semibold))
                    }
                    .foregroundStyle(.primary.opacity(0.75))
                }
                .buttonStyle(.plain)
            }

            if showAdvanced {
                refineControls11
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.030))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    // MARK: - Refine controls (kept; shown only inside Advanced)
    private var refineControls11: some View {
        VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Tone", systemImage: "sun.max")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)

                Picker("Tone", selection: $lighten) {
                    Text("Lighter").tag(-1)
                    Text("Default").tag(0)
                    Text("Deeper").tag(1)
                }
                .pickerStyle(.segmented)
                .tint(sheetAccent.opacity(0.55))
            }

            VStack(alignment: .leading, spacing: 8) {
                Label("Format", systemImage: "flame")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)

                Picker("Format", selection: $daresBias) {
                    Text("Dares").tag(1)
                    Text("Default").tag(0)
                    Text("Questions").tag(-1)
                }
                .pickerStyle(.segmented)
                .tint(sheetAccent.opacity(0.55))
            }
        }
        .onChange(of: lighten) { _, _ in scheduleRefine() }
        .onChange(of: daresBias) { _, _ in scheduleRefine() }
    }

    // MARK: - Refine scheduling (unchanged)
    private func scheduleRefine() {
        refineTask?.cancel()
        refineTask = Task {
            try? await Task.sleep(nanoseconds: 200_000_000)
            if !Task.isCancelled {
                await refine()
            }
        }
    }

    private func refine() async {
        guard let seed = seed,
              let detail = currentDeckDetail,
              let envelope = envelope else { return }

        var ops: [AIRefineOp] = []
        if lighten != 0 {
            ops.append(.init(type: "tone", value: lighten < 0 ? "lighter" : "deeper"))
        }
        if daresBias != 0 {
            ops.append(.init(type: "mix", value: daresBias > 0 ? "dares" : "questions"))
        }

        let keepIds = Array(previewCards.prefix(3).map { $0.id })
        let req = AIRefineRequest(seed: seed, ops: ops, keepIds: keepIds, deck: detail)

        do {
            let newEnvelope = try await service.refineDeck(req)
            await MainActor.run {
                self.envelope = newEnvelope
                self.currentDeckDetail = newEnvelope.deck

                let d = newEnvelope.deck
                let deckModel = DeckModel(
                    id: d.id,
                    title: d.title,
                    subtitle: d.subtitle,
                    vibe: d.vibe ?? d.mode,
                    mood: d.mood,
                    category: d.category,
                    cover: d.cover?.url,
                    defaultLengthMinutes: d.defaultLengthMinutes,
                    pacingProfile: nil,
                    cardIds: nil,
                    displayTitle: nil
                )

                let cards = d.cards.map {
                    CardModel(id: $0.id, deckId: d.id, type: $0.type, intensity: $0.intensity, tags: $0.tags, text: $0.text)
                }

                withAnimation(.easeInOut(duration: 0.15)) {
                    self.generatedDeck = deckModel
                    self.previewCards = cards
                }
                self.errorMessage = nil
            }
        } catch {
            await MainActor.run { self.errorMessage = error.localizedDescription }
        }
    }

    // MARK: - Generate (unchanged behavior except intensity passed only in Play mode)
    private func generate() {
        let intentString: String = selectedIntent?.rawValue ?? Intent.spark.rawValue
        let prompt = customPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? dynamicPlaceholder()
            : customPrompt.trimmingCharacters(in: .whitespacesAndNewlines)

        let req = AIGenerateRequest(
            mode: selectedMode == .connect ? "connect" : "play",
            mood: effectiveMood.rawValue.lowercased(),
            minutes: length,
            intent: intentString,
            players: 2,
            prompt: prompt,
            intensity: (selectedMode == .play ? intensity : nil)
        )
        
        #if DEBUG
            do {
                let dbg = JSONEncoder()
                if #available(iOS 13.0, *) {
                    dbg.outputFormatting = [.prettyPrinted, .sortedKeys]
                } else {
                    dbg.outputFormatting = [.prettyPrinted]
                }
                let data = try dbg.encode(req)
                if let json = String(data: data, encoding: .utf8) {
                    print("[AICreateSheet] Generate request payload:\n\(json)")
                }
            } catch {
                print("[AICreateSheet] Failed to encode generate request: \(error)")
            }
        #endif

        errorMessage = nil
        isLoading = true
        cueIndex = 0
        step = .generating

        Task {
            do {
                let envelope = try await service.generateDeck(req)
                await MainActor.run {
                    self.envelope = envelope
                    self.currentDeckDetail = envelope.deck
                    self.seed = envelope.seed

                    let d = envelope.deck
                    let deckModel = DeckModel(
                        id: d.id,
                        title: d.title,
                        subtitle: d.subtitle,
                        vibe: d.vibe ?? d.mode,
                        mood: d.mood,
                        category: d.category,
                        cover: d.cover?.url,
                        defaultLengthMinutes: d.defaultLengthMinutes,
                        pacingProfile: nil,
                        cardIds: nil,
                        displayTitle: nil
                    )

                    let cards = d.cards.map {
                        CardModel(id: $0.id, deckId: d.id, type: $0.type, intensity: $0.intensity, tags: $0.tags, text: $0.text)
                    }

                    self.generatedDeck = deckModel
                    self.previewCards = cards
                    self.isLoading = false
                    self.step = .preview
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }

    private func runCueAnimation() async {
        cueIndex = 0
        for i in 0..<cues.count {
            try? await Task.sleep(nanoseconds: UInt64(450_000_000))
            cueIndex = i
        }
    }

    private func cleanedTitle(_ s: String) -> String {
        var t = s
        if t.hasPrefix("AI:") { t.removeFirst(3) }
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func dynamicPlaceholder() -> String {
        if selectedMode == .connect {
            switch effectiveMood {
            case .warm: return "We had a long day—make it gentle."
            case .balanced: return "We need to talk about money without spiraling."
            case .deep: return "Something meaningful, but not heavy."
            default: return "We had a long day—make it gentle."
            }
        } else {
            switch effectiveMood {
            case .flirty: return "Cute dares, confidence, consent-first."
            case .bold: return "Bold games, still respectful."
            case .spicy: return "Spicy but safe—no cringe."
            default: return "Cute dares, confidence, consent-first."
            }
        }
    }

    private var shouldPlayHaptics: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        return true
        #endif
    }

    // MARK: - Decision sheet (kept as-is)
    private var decisionSheet: some View {
        VStack(spacing: 16) {
            ThemedSheetContainer {
                VStack(spacing: 12) {
                    if let active = activeSession {
                        Text("You’re mid-deck: \(active.deckName) (\(active.current)/\(active.total))")
                            .font(.headline)
                    }

                    PrimaryPillButton(action: {
                        showDecision = false
                        onResumeCurrent()
                    }) {
                        Text("Resume current deck").frame(maxWidth: .infinity)
                    }

                    SecondaryPillButton(action: {
                        showDecision = false
                        if let id = currentDeckDetail?.id,
                           let envelope = envelope {
                            AIDeckStore.shared.upsert(envelope)
                            if let (deck, cards) = AIDeckStore.shared.model(for: id) {
                                onSaveAndPlay(deck, cards)
                            }
                        }
                    }) {
                        Text("Start AI deck").frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: 520)
        }
        .padding()
        .background(Color.clear.liquidGradientBackground())
    }

    // MARK: - Suggestions (unchanged)
    private func smartSuggestions() -> [String] {
        if selectedMode == .connect {
            switch effectiveMood {
            case .warm: return ["Date night check-in", "Gratitude prompts", "Soft conversation"]
            case .balanced: return ["Thoughtful questions", "Weekly sync", "Reflect & plan"]
            case .deep: return ["Vulnerable talk", "Life goals", "Values & meaning"]
            default: return ["Thoughtful questions", "Weekly sync", "Reflect & plan"]
            }
        } else {
            switch effectiveMood {
            case .flirty: return ["Flirty Qs", "Truth or dare (light)", "Spice it up"]
            case .bold: return ["Bold dares", "Saucy truths", "Double or nothing"]
            case .spicy: return ["Spicy dares", "After dark", "No-holds-barred"]
            default: return ["Flirty Qs", "Truth or dare (light)", "Spice it up"]
            }
        }
    }
}
