import SwiftUI
import SleepGuardDesignKit
import SleepStrings

/// The card on Statistics that opens the Snoring Patterns sheet. It says the
/// same whatever the nights hold: results are only in the sheet.
public struct SnoringPatternsCard: View {
  let onOpen: () -> Void
  @Environment(\.theme) private var theme

  public init(onOpen: @escaping () -> Void) {
    self.onOpen = onOpen
  }

  public var body: some View {
    Button(action: onOpen) {
      VStack(alignment: .leading, spacing: 6) {
        HStack {
          Text(Strings.snoringPatternsTitle)
            .font(theme.typography.font(size: 16, weight: .semibold))
            .foregroundStyle(theme.palette.textPrimary)
          Spacer()
          Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(theme.palette.textTertiary)
            .accessibilityHidden(true)
        }
        Text(Strings.snoringPatternsCardSubtitle)
          .font(theme.typography.font(size: 13, weight: .medium))
          .foregroundStyle(theme.palette.textSecondary)
          .multilineTextAlignment(.leading)
      }
      .padding(16)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(theme.palette.bgCard, in: .rect(cornerRadius: theme.radii.card))
    }
    .buttonStyle(ScaleButtonStyle())
  }
}
