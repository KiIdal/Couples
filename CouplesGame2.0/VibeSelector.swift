import SwiftUI

struct MoodSelector: View {
    let mode: Mode
    @Binding var selectedMood: Mood
    let namespace: Namespace.ID
    var compact: Bool = false

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Mood.options(for: (mode == .connect ? .connect : .play))) { mood in
                    Button {
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) {
                            selectedMood = mood
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: mood.symbol)
                                .font(.footnote.weight(.semibold))
                            Text(mood.label)
                                .font(.footnote.weight(selectedMood == mood ? .semibold : .medium))
                        }
                        .foregroundStyle(selectedMood == mood ? .primary : .secondary)
                        .padding(.horizontal, compact ? 10 : 12)
                        .frame(height: compact ? 30 : 36)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(selectedMood == mood ? 0.18 : 0.10))
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(Color.white.opacity(selectedMood == mood ? 0.55 : 0.22), lineWidth: 1)
                        )
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }
}

