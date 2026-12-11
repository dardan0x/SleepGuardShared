import SleepCore
import SwiftUI
import SleepGuardDesignKit
import SleepStrings

/// The report: the result first, then each sign with its source, a bar per
/// night, snoring as context, and what couldn't be heard.
struct ApneaSignsReportView: View {
  let report: ApneaSignsReport
  let open: (ApneaSignsPage) -> Void
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 20) {
      Text(ApneaSignsText.window(report))
        .font(theme.typography.font(size: 12, weight: .semibold))
        .foregroundStyle(theme.palette.textTertiary)
        .textCase(.uppercase)
        .tracking(1)
      ApneaSignsResult(outcome: report.outcome)
      ApneaSignsExplainerLink(open: open)
      if let pauses = ApneaSignsText.pauses(report) {
        ApneaSignsRow(row: pauses, footnote: Strings.apneaSignsSignPausesWhat)
      }
      ApneaSignsApple(report: report)
      if let disagreement = ApneaSignsText.disagreement(report) {
        Text(disagreement)
          .font(theme.typography.font(size: 13))
          .foregroundStyle(theme.palette.textSecondary)
      }
      if !report.nights.isEmpty {
        ApneaSignsChart(nights: report.nights)
      }
      if let snoring = ApneaSignsText.snoring(report) {
        ApneaSignsPoint(icon: "waveform.path", title: Strings.apneaSignsSegmentSnoring, detail: snoring)
      }
      VStack(alignment: .leading, spacing: 6) {
        ForEach(report.limitations.map(ApneaSignsText.limitation) + [Strings.apneaSignsLimitMisses], id: \.self) { text in
          HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(verbatim: "•").accessibilityHidden(true)
            Text(text)
          }
        }
      }
      .font(theme.typography.font(size: 13))
      .foregroundStyle(theme.palette.textSecondary)
    }
    .fixedSize(horizontal: false, vertical: true)
    .padding(.top, 8)
  }
}

/// The answer at a glance. Neutral for every result, no green or red;
/// signs found uses the theme's highlight.
struct ApneaSignsResult: View {
  let outcome: ApneaSignsOutcome
  @Environment(\.theme) private var theme

  var body: some View {
    let text = ApneaSignsText.result(outcome)
    HStack(alignment: .top, spacing: 14) {
      Image(systemName: outcome == .signsFound ? "lungs.fill" : outcome == .noSigns ? "lungs" : "ear")
        .font(.system(size: 24))
        .foregroundStyle(theme.palette.textPrimary)
        .frame(width: 44, height: 44)
        .background(
          (outcome == .signsFound ? theme.palette.highlight : theme.palette.bgElevated).opacity(0.6), in: .circle)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 6) {
        Text(text.title)
          .font(theme.typography.font(size: 22, weight: .bold))
          .foregroundStyle(theme.palette.textPrimary)
          .accessibilityAddTraits(.isHeader)
        Text(text.detail)
          .font(theme.typography.font(size: 15))
          .foregroundStyle(theme.palette.textSecondary)
      }
    }
    .padding(18)
    .frame(maxWidth: .infinity, alignment: .leading)
    .modifier(ResultFace(highlighted: outcome == .signsFound))
    .accessibilityElement(children: .combine)
  }
}

private struct ResultFace: ViewModifier {
  let highlighted: Bool
  @Environment(\.theme) private var theme

  func body(content: Content) -> some View {
    if highlighted {
      content.highlightCard()
    } else {
      content.background(theme.palette.bgCard, in: .rect(cornerRadius: theme.radii.card))
    }
  }
}

/// One sign or check, with where it comes from.
struct ApneaSignsRow: View {
  let row: ApneaSignsText.Row
  var footnote: String?
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(row.source)
        .font(theme.typography.font(size: 11, weight: .semibold))
        .foregroundStyle(theme.palette.textTertiary)
        .textCase(.uppercase)
        .tracking(0.8)
      Text(row.title)
        .font(theme.typography.font(size: 17, weight: .semibold))
        .foregroundStyle(theme.palette.textPrimary)
      Text(row.detail)
        .font(theme.typography.font(size: 13))
        .foregroundStyle(theme.palette.textSecondary)
      if let footnote {
        Text(footnote)
          .font(theme.typography.font(size: 12))
          .foregroundStyle(theme.palette.textTertiary)
          .padding(.top, 6)
      }
    }
    .modifier(ApneaSignsCardBackground())
    .accessibilityElement(children: .combine)
  }
}

/// Apple Watch's part: its sign or check, a notification, or that none was found.
struct ApneaSignsApple: View {
  let report: ApneaSignsReport
  @Environment(\.theme) private var theme

  var body: some View {
    if let check = report.apple {
      VStack(alignment: .leading, spacing: 8) {
        if let row = ApneaSignsText.apple(check) {
          ApneaSignsRow(row: row, footnote: Strings.apneaSignsAppleCredit)
        }
        if let notified = check.notified {
          Label(ApneaSignsText.notified(notified), systemImage: "applewatch")
            .font(theme.typography.font(size: 15, weight: .semibold))
            .foregroundStyle(theme.palette.textPrimary)
            .modifier(ApneaSignsCardBackground())
        }
      }
    } else {
      ApneaSignsPoint(icon: "applewatch", title: Strings.apneaSignsAppleNoneTitle, detail: Strings.apneaSignsAppleNoneDetail)
    }
  }
}
