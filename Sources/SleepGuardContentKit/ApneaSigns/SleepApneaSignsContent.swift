import SleepCore
import SwiftUI
import SleepGuardDesignKit
import SleepStrings

/// The sheet's two parts. The app remembers the last one chosen.
public enum ApneaSignsSegment: String, CaseIterable, Sendable {
  case breathing
  case snoring
}

/// What the Breathing part shows. "Collecting" is a loaded report whose
/// outcome is `.notEnoughData`.
public enum ApneaSignsState: Equatable, Sendable {
  /// Not turned on yet: the intro and Turn On.
  case off
  case loading
  case loaded(ApneaSignsReport)
  case failed
}

/// Why the person can't use Breathing now, though it is offered: it became a
/// paid feature they don't have. They keep reading their last report and
/// its clips; nothing new is recorded.
public enum ApneaSignsLock: Equatable, Sendable {
  /// This version can't sell it: update the app to subscribe.
  case updateRequired
}

/// What the sheet's buttons do. The app owns every effect.
public struct ApneaSignsActions {
  let turnOn: () -> Void
  let turnOff: () -> Void
  let retry: () -> Void
  let share: () -> Void
  let close: () -> Void
  let snoringTurnOn: () -> Void
  let snoringTurnOff: () -> Void
  let snoringRetry: () -> Void
  /// Plays a pause clip, or stops it when it is playing.
  let playClip: (String) -> Void

  public init(
    turnOn: @escaping () -> Void, turnOff: @escaping () -> Void, retry: @escaping () -> Void,
    share: @escaping () -> Void, close: @escaping () -> Void, snoringTurnOn: @escaping () -> Void,
    snoringTurnOff: @escaping () -> Void, snoringRetry: @escaping () -> Void,
    playClip: @escaping (String) -> Void = { _ in })
  {
    self.turnOn = turnOn
    self.turnOff = turnOff
    self.retry = retry
    self.share = share
    self.close = close
    self.snoringTurnOn = snoringTurnOn
    self.snoringTurnOff = snoringTurnOff
    self.snoringRetry = snoringRetry
    self.playClip = playClip
  }

  static var none: ApneaSignsActions { ApneaSignsActions(
    turnOn: {}, turnOff: {}, retry: {}, share: {}, close: {}, snoringTurnOn: {}, snoringTurnOff: {}, snoringRetry: {}) }
}

/// A page inside the sheet, over the report.
enum ApneaSignsPage: Equatable {
  case explainer
  case placement
}

/// The Sleep Apnea Signs sheet: Breathing (signs, never a score; ADR 0013)
/// and Snoring (Snoring Patterns, unchanged; ADR 0012). "What is sleep
/// apnea?" is one tap away on every screen. `snoring` is `nil` when the app
/// has Snoring Patterns off: then there is only Breathing, without a picker.
/// `pauseClips` (with `playingClip`, the one playing) show under a report.
/// `lock`: read-only, with a notice (`ApneaSignsLock`).
public struct SleepApneaSignsContent: View {
  @Binding var segment: ApneaSignsSegment
  let breathing: ApneaSignsState
  let snoring: SnoringPatternsState?
  @Binding var usesAppleWatch: Bool
  let actions: ApneaSignsActions
  let pauseClips: [ApneaPauseClip]
  let playingClip: String?
  let lock: ApneaSignsLock?
  @State private var page: ApneaSignsPage?
  @Environment(\.theme) private var theme

  public init(
    segment: Binding<ApneaSignsSegment>, breathing: ApneaSignsState, snoring: SnoringPatternsState?,
    usesAppleWatch: Binding<Bool>, actions: ApneaSignsActions, pauseClips: [ApneaPauseClip] = [],
    playingClip: String? = nil, lock: ApneaSignsLock? = nil)
  {
    _segment = segment
    self.breathing = breathing
    self.snoring = snoring
    _usesAppleWatch = usesAppleWatch
    self.actions = actions
    self.pauseClips = pauseClips
    self.playingClip = playingClip
    self.lock = lock
  }

  public var body: some View {
    ScrollView {
      if let page {
        ApneaSignsPageView(page: page) { withAnimation { self.page = nil } }
      } else {
        ApneaSignsStack(
          segment: $segment, breathing: breathing, snoring: snoring, usesAppleWatch: $usesAppleWatch,
          actions: actions, pauseClips: pauseClips, playingClip: playingClip, lock: lock,
          open: { page in withAnimation { self.page = page } })
      }
    }
    .background(theme.palette.bgPrimary.ignoresSafeArea())
  }
}

/// The sheet without its scroll view (render tests can't draw a ScrollView).
struct ApneaSignsStack: View {
  @Binding var segment: ApneaSignsSegment
  let breathing: ApneaSignsState
  let snoring: SnoringPatternsState?
  @Binding var usesAppleWatch: Bool
  let actions: ApneaSignsActions
  var pauseClips: [ApneaPauseClip] = []
  var playingClip: String?
  var lock: ApneaSignsLock?
  let open: (ApneaSignsPage) -> Void
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 20) {
      HStack(spacing: 16) {
        Text(Strings.apneaSignsTitle)
          .font(theme.typography.font(size: 17, weight: .semibold))
          .foregroundStyle(theme.palette.textPrimary)
          .accessibilityAddTraits(.isHeader)
        Spacer()
        ApneaSignsIconButton(title: Strings.apneaSignsExplainerTitle, icon: "info.circle") { open(.explainer) }
        ApneaSignsIconButton(title: Strings.actionClose, icon: "xmark.circle.fill", action: actions.close)
      }
      if let snoring {
        PillPicker(options: ApneaSignsSegment.allCases, selection: $segment) {
          $0 == .breathing ? Strings.apneaSignsSegmentBreathing : Strings.apneaSignsSegmentSnoring
        }
      }
      if let snoring, segment == .snoring {
        SnoringPatternsStack(
          state: snoring, onTurnOn: actions.snoringTurnOn, onTurnOff: actions.snoringTurnOff,
          onRetry: actions.snoringRetry, onClose: actions.close, showsHeader: false)
      } else {
        ApneaSignsBreathing(
          state: breathing, usesAppleWatch: $usesAppleWatch, actions: actions, pauseClips: pauseClips,
          playingClip: playingClip, lock: lock, open: open)
      }
    }
    .padding(20)
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

struct ApneaSignsIconButton: View {
  let title: String
  let icon: String
  let action: () -> Void
  @Environment(\.theme) private var theme

  var body: some View {
    Button(action: action) {
      Label(title, systemImage: icon)
        .labelStyle(.iconOnly)
        .font(.system(size: 22))
        .foregroundStyle(theme.palette.textTertiary)
    }
    .buttonStyle(.plain)
  }
}
