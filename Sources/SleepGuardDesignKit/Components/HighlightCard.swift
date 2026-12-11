import SwiftUI

/// Makes one card stand out from the others: a face tinted with the theme's
/// `highlight`, a fine gradient border and a soft glow beneath it. The same
/// idea as the recording button's glow, with wider and fainter layers.
struct HighlightCardStyle: ViewModifier {
  @Environment(\.theme) private var theme

  func body(content: Content) -> some View {
    let color = theme.palette.highlight
    let shape = RoundedRectangle(cornerRadius: theme.radii.card)
    content
      .background {
        ZStack {
          theme.palette.bgCard
          LinearGradient(
            colors: [color.opacity(0.5), color.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        .clipShape(shape)
      }
      .overlay {
        shape.strokeBorder(
          LinearGradient(
            colors: [color.opacity(0.9), color.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing),
          lineWidth: 1)
      }
      .background {
        // Wide, faint halo, then a tighter glow just under the card.
        ZStack {
          shape.fill(color.opacity(0.18)).blur(radius: 28).offset(y: 12)
          shape.fill(color.opacity(0.3)).blur(radius: 12).offset(y: 6).padding(.horizontal, 16)
        }
        .accessibilityHidden(true)
      }
  }
}

public extension View {
  /// The theme's highlight look for the one card that should stand out.
  func highlightCard() -> some View {
    modifier(HighlightCardStyle())
  }
}
