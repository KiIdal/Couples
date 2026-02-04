import SwiftUI
import UIKit

struct DeckTile: View {
    let deck: DeckModel
    let vibe: VibeMode
    var badgeText: String? = nil
    var onTap: () -> Void
    var onQuickPlay: () -> Void
    var isFavorite: Bool = false

    private let corner = Theme.cornerRadiusCard
    private let imageHeight: CGFloat = 124

    var body: some View {
        VStack(spacing: 0) {
            // Cover
            ZStack {
                DeckCoverView(deckId: deck.id, corner: corner, remoteURL: deck.cover, showsBorder: false)
                    .frame(maxWidth: .infinity)
                    .frame(height: imageHeight, alignment: .top)  // important
                    .clipped()
                    .clipShape(TopCornerClip(radius: corner, corners: [.topLeft, .topRight]))


                // Top overlays: badge (top-left)
                // Badge top-left
                VStack { HStack { if let badge = badgeText {
                    Text(badge)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.white.opacity(0.16))
                                .overlay(Capsule(style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 1))
                        )
                }
                Spacer() }
                Spacer() }
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                // CTA play button bottom-right inside cover
                HStack {
                    Spacer()
                    VStack { Spacer()
                        GlassPlayButton(tint: .white, diameter: 48, action: onQuickPlay)
                    }
                }
                .padding(12)
            }

            // Content
            VStack(alignment: .leading, spacing: 6) {
                Text(deck.gridTitle)
                    .font(.headline)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .minimumScaleFactor(0.92)

                Text(deck.subtitle ?? deck.mood?.capitalized ?? deck.category ?? "")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.92)

                // Meta row (compact)
                HStack(spacing: 8) {
                    if let minutes = deck.defaultLengthMinutes {
                        MetaPill(text: "\(minutes) min", systemImage: "clock", font: .caption.weight(.semibold))
                    }
                    Spacer(minLength: 0)
                    Button(action: { /* favorite action */ }) {
                        Image(systemName: isFavorite ? "heart.fill" : "heart")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 10)
                            .frame(height: 22)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(.ultraThinMaterial)
                                    .overlay(Capsule(style: .continuous).stroke(Color.white.opacity(0.16), lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14)
        }
        .liquidGlass(.card, radius: corner)
        .contentShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .onTapGesture { onTap() }
    }
}
// Rounded corner helper for top-only clipping (local to this file)
struct TopCornerClip: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

