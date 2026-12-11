import SleepCore
import SwiftUI
import SleepGuardDesignKit
import SleepStrings

/// Before it is turned on: what it listens for, where to put the phone,
/// who it's for, and Apple Watch data (`nil`: no switch).
struct ApneaSignsIntro: View {
  let usesAppleWatch: Binding<Bool>?
  let open: (ApneaSignsPage) -> Void
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 24) {
      SnoringPatternsHeadline(title: Strings.apneaSignsIntroHeadline, message: Strings.apneaSignsIntroMessage)
      ApneaSignsExplainerLink(title: Strings.apneaSignsExplainerIntroRow, open: open)
        .modifier(ApneaSignsCardBackground())
      VStack(alignment: .leading, spacing: 16) {
        ApneaSignsPoint(icon: "waveform", title: Strings.apneaSignsIntroListensTitle, detail: Strings.apneaSignsIntroListensDetail)
        ApneaSignsPoint(icon: "calendar", title: Strings.apneaSignsIntroNightsTitle, detail: ApneaSignsText.introNights)
        ApneaSignsPoint(icon: "iphone", title: Strings.apneaSignsIntroPrivateTitle, detail: Strings.apneaSignsIntroPrivateDetail)
        ApneaSignsPoint(
          icon: "stethoscope", title: Strings.apneaSignsIntroDiagnosisTitle, detail: Strings.apneaSignsIntroDiagnosisDetail)
      }
      ApneaSignsPlacement()
      ApneaSignsPoint(icon: "person", title: Strings.apneaSignsIntroWhoTitle, detail: Strings.apneaSignsIntroWhoDetail)
      if let usesAppleWatch { watch(usesAppleWatch) }
    }
    .padding(.top, 8)
  }

  private func watch(_ usesAppleWatch: Binding<Bool>) -> some View {
    Toggle(isOn: usesAppleWatch) {
      VStack(alignment: .leading, spacing: 2) {
        Text(Strings.apneaSignsIntroWatchTitle)
          .font(theme.typography.font(size: 15, weight: .semibold))
          .foregroundStyle(theme.palette.textPrimary)
        Text(Strings.apneaSignsIntroWatchDetail)
          .font(theme.typography.font(size: 13))
          .foregroundStyle(theme.palette.textSecondary)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
    .tint(theme.palette.accent)
    .modifier(ApneaSignsCardBackground())
  }
}

/// Where to put the phone: the animation, then the advice.
struct ApneaSignsPlacement: View {
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(Strings.apneaSignsPlacementTitle)
        .font(theme.typography.font(size: 17, weight: .semibold))
        .foregroundStyle(theme.palette.textPrimary)
        .accessibilityAddTraits(.isHeader)
      ApneaPlacementAnimation()
      Text(Strings.apneaSignsPlacementMessage)
        .font(theme.typography.font(size: 13))
        .foregroundStyle(theme.palette.textSecondary)
      Label(Strings.apneaSignsPlacementInterrupter, systemImage: "speaker.slash")
        .font(theme.typography.font(size: 13, weight: .medium))
        .foregroundStyle(theme.palette.textPrimary)
    }
    .fixedSize(horizontal: false, vertical: true)
    .modifier(ApneaSignsCardBackground())
  }
}
