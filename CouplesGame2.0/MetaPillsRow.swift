import SwiftUI

struct ChipModel: Identifiable, Hashable {
    let id: String
    let label: String
    var systemImage: String? = nil
}

struct ChipsRow: View {
    let chips: [ChipModel]
    var selectedID: String? = nil
    var onTap: ((ChipModel) -> Void)? = nil
    var height: CGFloat = 32

    init(chips: [ChipModel], selectedID: String? = nil, onTap: ((ChipModel) -> Void)? = nil, height: CGFloat = 32) {
        self.chips = chips
        self.selectedID = selectedID
        self.onTap = onTap
        self.height = height
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { chipViews }
                .padding(.horizontal, 2)
                .frame(maxWidth: .infinity, alignment: .leading)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) { chipViews }
                    .padding(.vertical, 2)
                    .contentMargins(.horizontal, 8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var chipViews: some View {
        ForEach(chips) { model in
            if let onTap {
                Button(action: { onTap(model) }) {
                    ChipPill(model: model, selected: selectedID == model.id, height: height)
                }
                .buttonStyle(.plain)
            } else {
                ChipPill(model: model, selected: selectedID == model.id, height: height)
            }
        }
    }
}

struct ChipPill: View {
    let model: ChipModel
    var selected: Bool = false
    var height: CGFloat = 32

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage = model.systemImage {
                Image(systemName: systemImage)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(selected ? .white : .primary)
            }
            Text(model.label)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(selected ? .white : .primary)
        }
        .padding(.horizontal, 10)
        .frame(minHeight: height)
        .background(background)
        .overlay(border)
        .clipShape(Capsule(style: .continuous))
        .contentShape(Capsule(style: .continuous))
    }

    private var background: some ShapeStyle {
        if selected {
            return AnyShapeStyle(LinearGradient(colors: [Theme.accent, Theme.accentSupport], startPoint: .topLeading, endPoint: .bottomTrailing))
        } else {
            return AnyShapeStyle(.ultraThinMaterial)
        }
    }

    private var border: some View {
        Capsule(style: .continuous)
            .stroke(selected ? Theme.accent.opacity(0.45) : Color.white.opacity(0.16), lineWidth: 1)
    }
}

#Preview(traits: .sizeThatFitsLayout) {
    VStack(alignment: .leading, spacing: 12) {
        ChipsRow(chips: [
            ChipModel(id: "m1", label: "5–10 min", systemImage: "clock"),
            ChipModel(id: "m2", label: "2 players", systemImage: "person.2"),
            ChipModel(id: "m3", label: "Balanced", systemImage: "sparkles")
        ], height: 28)
        ChipsRow(chips: [
            ChipModel(id: "l1", label: "Supercalifragilisticexpialidocious"),
            ChipModel(id: "l2", label: "Hyphen-ated-Word-Test"),
            ChipModel(id: "l3", label: "AnotherExtremelyLongWordWithoutSpaces")
        ])
        ChipsRow(chips: [
            ChipModel(id: "c1", label: "All"),
            ChipModel(id: "c2", label: "Foundation"),
            ChipModel(id: "c3", label: "Intimacy"),
            ChipModel(id: "c4", label: "Long-Term"),
            ChipModel(id: "c5", label: "Playful")
        ], selectedID: "c3", onTap: { _ in })
    }
    .padding()
}
