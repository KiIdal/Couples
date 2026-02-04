import SwiftUI

struct ChipModel: Identifiable, Hashable {
    let id: String
    let label: String
    var systemImage: String? = nil

    init(id: String, label: String, systemImage: String? = nil) {
        self.id = id
        self.label = label
        self.systemImage = systemImage
    }
}

struct ChipPill: View {
    let model: ChipModel
    var selected: Bool = false
    var height: CGFloat = 32

    var body: some View {
        HStack(spacing: 6) {
            if let sys = model.systemImage {
                Image(systemName: sys)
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
    VStack(alignment: .leading, spacing: 8) {
        ChipPill(model: ChipModel(id: "1", label: "First date ideas"), selected: false, height: 30)
        ChipPill(model: ChipModel(id: "2", label: "Deep talk"), selected: true, height: 32)
    }
    .padding()
}
