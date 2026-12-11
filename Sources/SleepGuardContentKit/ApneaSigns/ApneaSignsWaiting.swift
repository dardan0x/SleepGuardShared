import SleepCore
import SwiftUI
import SleepGuardDesignKit
import SleepStrings

/// Collecting: how many nights, why several, a tip when last night was
/// hard to hear, and Apple's data straight away if there is some.
struct ApneaSignsWaiting: View {
  let report: ApneaSignsReport
  let open: (ApneaSignsPage) -> Void
  @Environment(\.theme) private var theme

  var body: some View {
    let coverage = report.coverage
    VStack(alignment: .leading, spacing: 20) {
      VStack(alignment: .leading, spacing: 12) {
        SnoringPatternsHeadline(title: ApneaSignsText.waitingHeadline(coverage))
        HStack(spacing: 6) {
          ForEach(0..<coverage.required, id: \.self) { index in
            Capsule()
              .fill(index < coverage.recorded ? theme.palette.accent : theme.palette.bgElevated)
              .frame(height: 6)
          }
        }
        .accessibilityHidden(true)
        Text(ApneaSignsText.waitingMessage(coverage))
          .font(theme.typography.font(size: 15))
          .foregroundStyle(theme.palette.textSecondary)
      }
      if let last = report.nights.last, last.perHour == nil {
        VStack(alignment: .leading, spacing: 10) {
          Label(Strings.apneaSignsWaitingQuiet, systemImage: "ear")
            .font(theme.typography.font(size: 13))
            .foregroundStyle(theme.palette.textPrimary)
          Button(Strings.apneaSignsWaitingQuietButton) { open(.placement) }
            .font(theme.typography.font(size: 15, weight: .semibold))
            .foregroundStyle(theme.palette.accent)
            .buttonStyle(.plain)
        }
        .modifier(ApneaSignsCardBackground())
      }
      ApneaSignsPoint(icon: "moon.stars", title: Strings.apneaSignsWaitingWhyTitle, detail: Strings.apneaSignsWaitingWhyDetail)
      ApneaSignsApple(report: report)
      ApneaSignsExplainerLink(open: open)
    }
    .fixedSize(horizontal: false, vertical: true)
    .padding(.top, 8)
  }
}
