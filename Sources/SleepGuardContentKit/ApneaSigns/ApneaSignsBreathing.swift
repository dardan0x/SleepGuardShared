import SleepCore
import SwiftUI
import SleepGuardDesignKit
import SleepStrings

/// The Breathing part: intro, collecting, report or failure. "When to see a
/// doctor" shows whatever the result.
struct ApneaSignsBreathing: View {
  let state: ApneaSignsState
  @Binding var usesAppleWatch: Bool
  let actions: ApneaSignsActions
  var pauseClips: [ApneaPauseClip] = []
  var playingClip: String?
  let open: (ApneaSignsPage) -> Void
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 24) {
      switch state {
      case .off:
        ApneaSignsIntro(usesAppleWatch: $usesAppleWatch, open: open)
        SnoringPatternsButton(title: Strings.apneaSignsTurnOn, action: actions.turnOn)
      case .loading:
        SnoringPatternsLoading()
          .accessibilityLabel(Strings.a11yApneaSignsLoading)
      case let .loaded(report) where report.outcome == .notEnoughData:
        ApneaSignsWaiting(report: report, open: open)
        clips
        ApneaSignsDoctor(onShare: nil)
        turnOff
      case let .loaded(report):
        ApneaSignsReportView(report: report, open: open)
        clips
        ApneaSignsDoctor(onShare: actions.share)
        ApneaSignsHow()
        ApneaSignsKeepRecording()
        turnOff
      case .failed:
        SnoringPatternsHeadline(title: Strings.apneaSignsFailedTitle, message: Strings.apneaSignsFailedMessage)
        SnoringPatternsButton(title: Strings.actionTryAgain, action: actions.retry)
      }
    }
  }

  @ViewBuilder private var clips: some View {
    if !pauseClips.isEmpty {
      ApneaSignsPauseClips(clips: pauseClips, playing: playingClip, play: actions.playClip)
    }
  }

  private var turnOff: some View {
    Button(action: actions.turnOff) {
      VStack(spacing: 4) {
        Text(Strings.apneaSignsTurnOff)
          .font(theme.typography.font(size: 15, weight: .medium))
          .foregroundStyle(theme.palette.accent)
        Text(Strings.apneaSignsTurnOffDetail)
          .font(theme.typography.font(size: 12))
          .foregroundStyle(theme.palette.textTertiary)
      }
      .frame(maxWidth: .infinity, minHeight: 44)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
  }
}

/// An icon, a title and a line under it.
struct ApneaSignsPoint: View {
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
      .fixedSize(horizontal: false, vertical: true)
    }
    .accessibilityElement(children: .combine)
  }
}

/// "What is sleep apnea?" as a link under results.
struct ApneaSignsExplainerLink: View {
  var title = Strings.apneaSignsExplainerTitle
  let open: (ApneaSignsPage) -> Void
  @Environment(\.theme) private var theme

  var body: some View {
    Button { open(.explainer) } label: {
      HStack(spacing: 6) {
        Image(systemName: "questionmark.circle").accessibilityHidden(true)
        Text(title)
        Spacer(minLength: 0)
        Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).accessibilityHidden(true)
      }
      .font(theme.typography.font(size: 15, weight: .medium))
      .foregroundStyle(theme.palette.accent)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
  }
}

/// A rounded card of the theme's card colour.
struct ApneaSignsCardBackground: ViewModifier {
  @Environment(\.theme) private var theme

  func body(content: Content) -> some View {
    content
      .padding(16)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(theme.palette.bgCard, in: .rect(cornerRadius: theme.radii.card))
  }
}
