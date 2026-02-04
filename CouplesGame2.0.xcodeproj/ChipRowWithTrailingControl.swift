import SwiftUI

struct ChipRowWithTrailingControl<Trailing: View>: View {
    let chips: [ChipModel]
    var selectedID: String? = nil
    var height: CGFloat = 32
    var onTap: ((ChipModel) -> Void)? = nil
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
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
                .padding(.vertical, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            trailing()
                .frame(width: 86)
        }
        .padding(.horizontal, Theme.screenMargin)
    }
}

#Preview(traits: .sizeThatFitsLayout) {
    ChipRowWithTrailingControl(
        chips: [
            ChipModel(id: "all", label: "All"),
            ChipModel(id: "foundation", label: "Foundation"),
            ChipModel(id: "intimacy", label: "Intimacy"),
            ChipModel(id: "long-term", label: "Long-Term"),
            ChipModel(id: "playful", label: "Playful")
        ],
        selectedID: "intimacy",
        height: 30,
        onTap: { _ in }
    ) {
        HStack(spacing: 6) {
            Image(systemName: "arrow.up.arrow.down").font(.subheadline.weight(.semibold))
            Text("Sort").font(.footnote.weight(.semibold))
        }
        .padding(.horizontal, 10)
        .frame(height: 32)
        .background(.thinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
    }
}
