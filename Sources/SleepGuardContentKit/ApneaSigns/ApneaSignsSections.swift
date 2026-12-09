import SleepCore
import SwiftUI
import SleepGuardDesignKit
import SleepStrings

/// A bar per night: pauses per hour heard. Nights too quiet to hear are a
/// thin grey line; the rest are one colour, elevated or not, with the limit
/// as a dashed line.
struct ApneaSignsChart: View {
  let nights: [NightPauses]
  @Environment(\.theme) private var theme

  private static let height: CGFloat = 88

  var body: some View {
    let limit = ApneaSigns.pausesPerHourElevated
    let scale = max(limit * 2, nights.compactMap(\.perHour).max() ?? 0)
    VStack(alignment: .leading, spacing: 8) {
      ZStack(alignment: .bottom) {
        HStack(alignment: .bottom, spacing: nights.count > 14 ? 4 : 8) {
          ForEach(Array(nights.enumerated()), id: \.offset) { _, night in
            RoundedRectangle(cornerRadius: 3)
              .fill(night.perHour == nil ? theme.palette.bgElevated : theme.palette.accent)
              .frame(height: night.perHour.map { max(6, Self.height * $0 / scale) } ?? 3)
          }
        }
        theme.palette.textTertiary
          .frame(height: 1)
          .mask(HStack(spacing: 4) { ForEach(0..<60, id: \.self) { _ in Rectangle().frame(width: 4) } })
          .offset(y: -Self.height * limit / scale)
      }
      .frame(height: Self.height, alignment: .bottom)
      .clipped()
      HStack {
        if let first = nights.first, let last = nights.last {
          Text(first.start, format: .dateTime.month(.abbreviated).day())
          Spacer()
          Text(last.start, format: .dateTime.month(.abbreviated).day())
        }
      }
      Text(Strings.apneaSignsChartCaption)
    }
    .font(theme.typography.font(size: 12))
    .foregroundStyle(theme.palette.textTertiary)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Strings.a11yApneaSignsChart)
    .accessibilityValue(ApneaSignsText.chartValue(nights))
  }
}

/// When to see a doctor: the same for everyone, whatever the result.
struct ApneaSignsDoctor: View {
  /// `nil` while there is no report to share yet.
  let onShare: (() -> Void)?
  @Environment(\.theme) private var theme

  private var reasons: [String] {
    [Strings.apneaSignsDoctorSeen, Strings.apneaSignsDoctorLoud, Strings.apneaSignsDoctorSleepy,
     Strings.apneaSignsDoctorMornings, Strings.apneaSignsDoctorPressure]
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      Label(Strings.apneaSignsDoctorTitle, systemImage: "stethoscope")
        .font(theme.typography.font(size: 17, weight: .semibold))
        .foregroundStyle(theme.palette.textPrimary)
        .accessibilityAddTraits(.isHeader)
      Text(Strings.apneaSignsDoctorMessage)
        .font(theme.typography.font(size: 15))
        .foregroundStyle(theme.palette.textPrimary)
      VStack(alignment: .leading, spacing: 6) {
        ForEach(reasons, id: \.self) { reason in
          HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(verbatim: "•").accessibilityHidden(true)
            Text(reason)
          }
        }
      }
      .font(theme.typography.font(size: 15))
      .foregroundStyle(theme.palette.textSecondary)
      Text(Strings.apneaSignsDoctorFooter)
        .font(theme.typography.font(size: 13))
        .foregroundStyle(theme.palette.textTertiary)
      if let onShare {
        SnoringPatternsButton(title: Strings.apneaSignsShare, action: onShare)
          .padding(.top, 6)
      }
    }
    .fixedSize(horizontal: false, vertical: true)
    .modifier(ApneaSignsCardBackground())
  }
}

/// How it works, folded away.
struct ApneaSignsHow: View {
  @State private var isExpanded = false
  @Environment(\.theme) private var theme

  var body: some View {
    DisclosureGroup(isExpanded: $isExpanded) {
      VStack(alignment: .leading, spacing: 10) {
        ForEach(
          [Strings.apneaSignsHowListening, Strings.apneaSignsHowHeard, Strings.apneaSignsSignPausesWhat,
           Strings.apneaSignsHowReport, Strings.apneaSignsHowChecked], id: \.self) { Text($0) }
      }
      .font(theme.typography.font(size: 13))
      .foregroundStyle(theme.palette.textSecondary)
      .fixedSize(horizontal: false, vertical: true)
      .padding(.top, 10)
    } label: {
      Text(Strings.apneaSignsHowTitle)
        .font(theme.typography.font(size: 15, weight: .semibold))
        .foregroundStyle(theme.palette.textPrimary)
    }
    .tint(theme.palette.textTertiary)
  }
}

struct ApneaSignsKeepRecording: View {
  var body: some View {
    ApneaSignsPoint(icon: "calendar", title: Strings.apneaSignsKeepTitle, detail: ApneaSignsText.keepMessage)
  }
}
