import SleepCore
import SwiftUI
import SleepGuardDesignKit
import SleepStrings

/// What the Snoring Patterns sheet shows.
public enum SnoringPatternsState: Equatable, Sendable {
  /// Not turned on yet: what the report is, and Turn On.
  case off
  case loading
  case loaded(SnoringPatternResult)
  case failed
}

/// The Snoring Patterns sheet. It describes recorded sounds, so it has no
/// score, risk level or good/bad colours, and the note about seeing a doctor
/// is the same for everyone (SleepGuard's ADR 0012).
public struct SnoringPatternsContent: View {
  let state: SnoringPatternsState
  let onTurnOn: () -> Void
  let onTurnOff: () -> Void
  let onRetry: () -> Void
  let onClose: () -> Void
  @Environment(\.theme) private var theme

  public init(
    state: SnoringPatternsState, onTurnOn: @escaping () -> Void, onTurnOff: @escaping () -> Void,
    onRetry: @escaping () -> Void, onClose: @escaping () -> Void)
  {
    self.state = state
    self.onTurnOn = onTurnOn
    self.onTurnOff = onTurnOff
    self.onRetry = onRetry
    self.onClose = onClose
  }

  public var body: some View {
    ScrollView {
      SnoringPatternsStack(state: state, onTurnOn: onTurnOn, onTurnOff: onTurnOff, onRetry: onRetry, onClose: onClose)
    }
    .background(theme.palette.bgPrimary.ignoresSafeArea())
  }
}

/// The sheet without its scroll view (render tests can't draw a ScrollView).
struct SnoringPatternsStack: View {
  let state: SnoringPatternsState
  let onTurnOn: () -> Void
  let onTurnOff: () -> Void
  let onRetry: () -> Void
  let onClose: () -> Void
  /// False inside the Sleep Apnea Signs sheet, which has its own header.
  var showsHeader = true
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 24) {
      if showsHeader {
        header
      }
      switch state {
      case .off:
        SnoringPatternsIntro()
        SnoringPatternsAbout()
        SnoringPatternsButton(title: Strings.snoringPatternsTurnOn, action: onTurnOn)
      case .loading:
        SnoringPatternsLoading()
      case let .loaded(.notEnoughData(coverage)):
        SnoringPatternsWaiting(coverage: coverage)
        SnoringPatternsAbout()
      case let .loaded(.report(report)):
        SnoringPatternsReportView(report: report)
        SnoringPatternsAbout()
        Button(action: onTurnOff) {
          Text(Strings.snoringPatternsTurnOff)
            .font(theme.typography.font(size: 15, weight: .medium))
            .foregroundStyle(theme.palette.accent)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
      case .failed:
        SnoringPatternsHeadline(title: Strings.snoringPatternsFailedTitle, message: Strings.snoringPatternsFailedMessage)
        SnoringPatternsButton(title: Strings.actionTryAgain, action: onRetry)
      }
    }
    .padding(showsHeader ? 20 : 0)
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private var header: some View {
    HStack {
      Text(Strings.snoringPatternsTitle)
        .font(theme.typography.font(size: 17, weight: .semibold))
        .foregroundStyle(theme.palette.textPrimary)
        .accessibilityAddTraits(.isHeader)
      Spacer()
      Button(action: onClose) {
        Label(Strings.actionClose, systemImage: "xmark.circle.fill")
          .labelStyle(.iconOnly)
          .font(.system(size: 22))
          .foregroundStyle(theme.palette.textTertiary)
      }
      .buttonStyle(.plain)
    }
  }
}

struct SnoringPatternsHeadline: View {
  let title: String
  var message: String?
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(title)
        .font(theme.typography.font(size: 28, weight: .bold))
        .foregroundStyle(theme.palette.textPrimary)
        .accessibilityAddTraits(.isHeader)
      if let message {
        Text(message)
          .font(theme.typography.font(size: 15))
          .foregroundStyle(theme.palette.textSecondary)
      }
    }
    .fixedSize(horizontal: false, vertical: true)
  }
}

/// What the report can't tell, and when to see a doctor. Never depends on
/// the results.
struct SnoringPatternsAbout: View {
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(Strings.snoringPatternsAboutTitle)
        .font(theme.typography.font(size: 15, weight: .semibold))
        .foregroundStyle(theme.palette.textPrimary)
        .accessibilityAddTraits(.isHeader)
      Text(Strings.snoringPatternsAboutMessage)
        .font(theme.typography.font(size: 13))
        .foregroundStyle(theme.palette.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }
  }
}

struct SnoringPatternsButton: View {
  let title: String
  let action: () -> Void
  @Environment(\.theme) private var theme

  var body: some View {
    Button(action: action) {
      Text(title)
        .font(theme.typography.font(size: 17, weight: .semibold))
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .frame(height: 52)
        .background(theme.palette.accent, in: .rect(cornerRadius: theme.radii.card))
    }
    .buttonStyle(ScaleButtonStyle())
  }
}
