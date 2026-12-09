import SwiftUI
import SleepGuardDesignKit
import SleepStrings

/// The card on Statistics that opens the Sleep Apnea Signs sheet. It stands
/// out with the theme's highlight, and says the same whatever the nights
/// hold: results are only in the sheet.
public struct SleepApneaSignsCard: View {
  let onOpen: () -> Void
  @Environment(\.theme) private var theme

  public init(onOpen: @escaping () -> Void) {
    self.onOpen = onOpen
  }

  public var body: some View {
    Button(action: onOpen) {
      HStack(spacing: 14) {
        Image(systemName: "lungs.fill")
          .font(.system(size: 18, weight: .semibold))
          .foregroundStyle(theme.palette.textPrimary)
          .frame(width: 40, height: 40)
          .background(theme.palette.highlight.opacity(0.45), in: .circle)
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 4) {
          Text(Strings.apneaSignsCardTitle)
            .font(theme.typography.font(size: 17, weight: .semibold))
            .foregroundStyle(theme.palette.textPrimary)
          Text(Strings.apneaSignsCardSubtitle)
            .font(theme.typography.font(size: 13, weight: .medium))
            .foregroundStyle(theme.palette.textSecondary)
            .multilineTextAlignment(.leading)
        }
        Spacer(minLength: 0)
        Image(systemName: "chevron.right")
          .font(.system(size: 13, weight: .semibold))
          .foregroundStyle(theme.palette.textPrimary.opacity(0.6))
          .accessibilityHidden(true)
      }
      .padding(16)
      .frame(maxWidth: .infinity, alignment: .leading)
      .highlightCard()
    }
    .buttonStyle(ScaleButtonStyle())
  }
}
