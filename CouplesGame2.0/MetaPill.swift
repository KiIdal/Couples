import SwiftUI

struct MetaPill: View {
    let text: String
    let systemImage: String?
    let font: Font

    init(text: String, systemImage: String? = nil, font: Font = .subheadline.weight(.semibold)) {
        self.text = text
        self.systemImage = systemImage
        self.font = font
    }

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage)
            }
            Text(text)
                .lineLimit(1)
                .truncationMode(.tail)
                .fixedSize(horizontal: true, vertical: false)
        }
        .font(font)
        .padding(.horizontal, 10)
        .frame(height: 28)
        .background(.thinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
        .fixedSize(horizontal: true, vertical: false)
        .contentShape(Capsule())
    }
}

#Preview(traits: .sizeThatFitsLayout) {
    HStack(spacing: 12) {
        MetaPill(text: "Supercalifragilisticexpialidocious")
        MetaPill(text: "Hyphen-ated-Word-Test", systemImage: "tag", font: .caption.weight(.semibold))
        MetaPill(text: "AnotherExtremelyLongWordWithoutSpaces")
    }
    .padding()
}
