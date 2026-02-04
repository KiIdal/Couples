import SwiftUI

struct ChipRowWithTrailingControl<Trailing: View>: View {
    let chips: [ChipModel]
    var selectedID: String? = nil
    var height: CGFloat = 32
    var onTap: ((ChipModel) -> Void)? = nil
    @ViewBuilder var trailing: () -> Trailing?

    init(
        chips: [ChipModel],
        selectedID: String? = nil,
        height: CGFloat = 32,
        onTap: ((ChipModel) -> Void)? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing?
    ) {
        self.chips = chips
        self.selectedID = selectedID
        self.height = height
        self.onTap = onTap
        self.trailing = trailing
    }

    var body: some View {
        HStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(chips) { model in
                        if let onTap {
                            Button(action: { onTap(model) }) {
                                ChipPill(model: model, selected: selectedID == model.id, height: height)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            .buttonStyle(.plain)
                        } else {
                            ChipPill(model: model, selected: selectedID == model.id, height: height)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let trailingView = trailing() {
                trailingView
                    .frame(width: 86)
            }
        }
        .padding(.horizontal, 18)
    }
}

#Preview("ChipRowWithTrailingControl") {
    ChipRowWithTrailingControl(
        chips: [
            ChipModel(id: "all", label: "All"),
            ChipModel(id: "foundation", label: "Foundation"),
            ChipModel(id: "intimacy", label: "Intimacy"),
            ChipModel(id: "longterm", label: "Long-Term"),
            ChipModel(id: "playful", label: "Playful")
        ],
        selectedID: "intimacy",
        height: 30,
        onTap: { _ in }
    ) {
        Button(action: {}) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.up.arrow.down").font(.subheadline.weight(.semibold))
                Text("Sort").font(.footnote.weight(.semibold))
            }
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(.thinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
