import SleepCore
import SwiftUI
import SleepGuardDesignKit
import SleepStrings

/// Before it is turned on: what the report uses and what it isn't.
struct SnoringPatternsIntro: View {
  var body: some View {
    VStack(alignment: .leading, spacing: 24) {
      SnoringPatternsHeadline(title: Strings.snoringPatternsIntroHeadline, message: Strings.snoringPatternsIntroMessage)
      VStack(alignment: .leading, spacing: 16) {
        SnoringPatternsPoint(
          icon: "calendar", title: SnoringPatternsText.introWindow, detail: SnoringPatternsText.introNeeds)
        SnoringPatternsPoint(
          icon: "iphone", title: Strings.snoringPatternsIntroPrivateTitle, detail: Strings.snoringPatternsIntroPrivateDetail)
        SnoringPatternsPoint(
          icon: "info.circle", title: Strings.snoringPatternsIntroSoundsTitle, detail: Strings.snoringPatternsIntroSoundsDetail)
      }
    }
    .padding(.top, 16)
  }
}

private struct SnoringPatternsPoint: View {
  let icon: String
  let title: String
  let detail: String
  @Environment(\.theme) private var theme

  var body: some View {
    HStack(alignment: .top, spacing: 14) {
      Image(systemName: icon)
        .font(.system(size: 18))
        .foregroundStyle(theme.palette.accent)
        .frame(width: 22)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 2) {
        Text(title)
          .font(theme.typography.font(size: 15, weight: .semibold))
          .foregroundStyle(theme.palette.textPrimary)
        Text(detail)
          .font(theme.typography.font(size: 13))
          .foregroundStyle(theme.palette.textSecondary)
      }
    }
    .accessibilityElement(children: .combine)
  }
}

/// Too few nights: how many there are and how many it takes.
struct SnoringPatternsWaiting: View {
  let coverage: NightCoverage
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      SnoringPatternsHeadline(title: SnoringPatternsText.waitingHeadline(coverage))
      HStack(spacing: 6) {
        ForEach(0..<coverage.required, id: \.self) { index in
          Capsule()
            .fill(index < coverage.usable ? theme.palette.accent : theme.palette.bgElevated)
            .frame(height: 6)
        }
      }
      .accessibilityHidden(true)
      Text(SnoringPatternsText.waitingMessage(coverage))
        .font(theme.typography.font(size: 15))
        .foregroundStyle(theme.palette.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
      if coverage.recorded > coverage.usable {
        Text(SnoringPatternsText.limitation(.shortNights(coverage.recorded - coverage.usable)))
          .font(theme.typography.font(size: 13))
          .foregroundStyle(theme.palette.textTertiary)
      }
    }
    .padding(.top, 16)
  }
}

/// Placeholder shapes in the report's layout.
struct SnoringPatternsLoading: View {
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 24) {
      RoundedRectangle(cornerRadius: theme.radii.small).fill(theme.palette.bgCard).frame(width: 260, height: 34)
      RoundedRectangle(cornerRadius: theme.radii.small).fill(theme.palette.bgCard).frame(height: 88)
      RoundedRectangle(cornerRadius: theme.radii.card).fill(theme.palette.bgCard).frame(height: 200)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Strings.a11ySnoringPatternsLoading)
  }
}
