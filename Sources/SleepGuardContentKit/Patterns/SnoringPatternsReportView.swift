import SleepCore
import SwiftUI
import SleepGuardDesignKit
import SleepStrings

/// The report: how often, a bar per night, the findings, then how much was
/// heard and what wasn't.
struct SnoringPatternsReportView: View {
  let report: SnoringPatternReport
  @Environment(\.theme) private var theme

  var body: some View {
    let rows = report.findings.compactMap(SnoringPatternsText.row)
    VStack(alignment: .leading, spacing: 24) {
      VStack(alignment: .leading, spacing: 6) {
        Text(SnoringPatternsText.window)
          .font(theme.typography.font(size: 12, weight: .semibold))
          .foregroundStyle(theme.palette.textTertiary)
          .textCase(.uppercase)
          .tracking(1)
        ForEach(report.findings.compactMap(SnoringPatternsText.headline), id: \.title) { headline in
          SnoringPatternsHeadline(title: headline.title, message: headline.message)
        }
      }
      if report.nights.contains(where: { $0.share > 0 }) {
        SnoringPatternsChart(nights: report.nights)
      }
      if !rows.isEmpty {
        SnoringPatternsFindings(rows: rows)
      }
      SnoringPatternsQuality(quality: report.dataQuality, limitations: report.limitations)
    }
  }
}

/// A bar per night in one colour, scaled to the night with the most snoring,
/// or to `smallestScale` so a little snoring looks like a little.
struct SnoringPatternsChart: View {
  let nights: [NightSnoring]
  @Environment(\.theme) private var theme

  private static let height: CGFloat = 88
  /// A full bar is at least this share of the night.
  static let smallestScale = 0.2

  var body: some View {
    let highest = nights.map(\.share).max() ?? 0
    VStack(alignment: .leading, spacing: 8) {
      HStack(alignment: .bottom, spacing: nights.count > 14 ? 4 : 8) {
        ForEach(Array(nights.enumerated()), id: \.offset) { _, night in
          RoundedRectangle(cornerRadius: 3)
            .fill(night.share > 0 ? theme.palette.accent : theme.palette.bgElevated)
            .frame(height: Self.barHeight(night.share, highest: highest))
        }
      }
      .frame(height: Self.height, alignment: .bottom)
      HStack {
        if let first = nights.first, let last = nights.last {
          Text(first.start, format: .dateTime.month(.abbreviated).day())
          Spacer()
          Text(last.start, format: .dateTime.month(.abbreviated).day())
        }
      }
      Text(Strings.snoringPatternsChartCaption)
    }
    .font(theme.typography.font(size: 12))
    .foregroundStyle(theme.palette.textTertiary)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Strings.a11ySnoringPatternsChart)
    .accessibilityValue(SnoringPatternsText.chartValue(nights))
  }

  /// A night without snoring is a thin line; one with a little stays taller.
  static func barHeight(_ share: Double, highest: Double) -> CGFloat {
    guard share > 0 else { return 3 }
    return max(8, height * share / max(highest, smallestScale))
  }
}

private struct SnoringPatternsFindings: View {
  let rows: [SnoringPatternsText.Row]
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      ForEach(rows, id: \.title) { row in
        if row != rows.first {
          theme.palette.border.frame(height: 1)
        }
        VStack(alignment: .leading, spacing: 3) {
          Text(row.title)
            .font(theme.typography.font(size: 15, weight: .semibold))
            .foregroundStyle(theme.palette.textPrimary)
          Text(row.detail)
            .font(theme.typography.font(size: 13))
            .foregroundStyle(theme.palette.textSecondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
      }
    }
    .padding(.horizontal, 16)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(theme.palette.bgCard, in: .rect(cornerRadius: theme.radii.card))
  }
}

private struct SnoringPatternsQuality: View {
  let quality: DataQuality
  let limitations: [PatternLimitation]
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text(Strings.snoringPatternsQualityTitle)
        Spacer()
        Text(SnoringPatternsText.quality(quality))
      }
      .font(theme.typography.font(size: 15, weight: .semibold))
      .foregroundStyle(theme.palette.textPrimary)
      .accessibilityElement(children: .combine)
      Text(Strings.snoringPatternsQualityDetail)
      ForEach(limitations.map(SnoringPatternsText.limitation), id: \.self) { limitation in
        HStack(alignment: .firstTextBaseline, spacing: 8) {
          Text(verbatim: "•").accessibilityHidden(true)
          Text(limitation).fixedSize(horizontal: false, vertical: true)
        }
      }
    }
    .font(theme.typography.font(size: 13))
    .foregroundStyle(theme.palette.textSecondary)
  }
}
