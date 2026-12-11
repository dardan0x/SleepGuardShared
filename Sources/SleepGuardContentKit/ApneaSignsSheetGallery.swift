import SleepCore
import SwiftUI
import SleepGuardDesignKit

/// The Sleep Apnea Signs sheet with sample values, for previews and render
/// tests. Internal: sample data only, none of it a medical case.
struct ApneaSignsSheetGallery: View {
  enum Screen: String, CaseIterable {
    case intro
    case loading
    case collecting
    /// Last night too quiet: the tip to move the phone closer.
    case collectingQuiet
    case signsFound
    /// Signs found, with pause clips to listen to, one playing.
    case signsFoundWithClips
    /// Apple Watch only: its notification, no phone nights yet.
    case signsFromApple
    case noSigns
    case notHeardWell
    case failed
    case explainer
    case placementFar
    case snoring
    /// Snoring Patterns off in the app: Breathing only, no picker.
    case breathingOnly
    /// Became Pro, never turned on: the intro with the notice, no Turn On.
    case lockedIntro
    /// Became Pro while in use: the last report and clips, read-only.
    case lockedReport
  }

  let screen: Screen
  @State private var segment = ApneaSignsSegment.breathing
  @State private var usesAppleWatch = true
  @Environment(\.theme) private var theme

  static let now = Date(timeIntervalSinceReferenceDate: 815_000_000)

  static func nights(_ rates: [Double?]) -> [NightPauses] {
    rates.enumerated().map { index, rate in
      NightPauses(
        start: now.addingTimeInterval(Double(index - rates.count) * 24 * 3600), heardTime: rate == nil ? 1200 : 4 * 3600,
        pauses: Int((rate ?? 0) * 4), perHour: rate, elevated: (rate ?? 0) >= ApneaSigns.pausesPerHourElevated)
    }
  }

  static func report(
    _ outcome: ApneaSignsOutcome, _ rates: [Double?], signs: [ApneaSign] = [], apple: AppleBreathingCheck? = nil,
    limitations: [ApneaLimitation] = []) -> ApneaSignsReport
  {
    let nights = nights(rates)
    return ApneaSignsReport(
      outcome: outcome, signs: signs,
      coverage: BreathingCoverage(
        recorded: nights.count, heardWell: nights.filter { $0.perHour != nil }.count, required: ApneaSigns.requiredNights),
      nights: nights, apple: apple, snoringNights: max(0, nights.count - 2), limitations: limitations)
  }

  static let found = report(
    .signsFound, [14, 18, nil, 9, 22, 16, 12, 4, 19, 15],
    signs: [
      .breathingPauses(elevatedNights: 7, heardNights: 9, typicalPerHour: 15),
      .appleBreathingDisturbances(elevatedNights: 9, nights: 14),
    ],
    apple: AppleBreathingCheck(nights: 14, elevatedNights: 9, notified: nil),
    limitations: [.quietNights(1), .melodyPauses(nights: 2)])

  static let clips = [(2.0, 2.4, 24.0), (2.0, 4.1, 31.0), (5.0, 1.7, 19.0)].map { daysAgo, hour, seconds in
    ApneaPauseClip(
      id: "pause-\(daysAgo)-\(hour).m4a", start: now.addingTimeInterval(-daysAgo * 24 * 3600 + hour * 3600),
      duration: seconds)
  }

  var body: some View {
    Group {
      switch screen {
      case .intro: stack(.off)
      case .loading: stack(.loading)
      case .collecting: stack(.loaded(Self.report(.notEnoughData, [6, 3])))
      case .collectingQuiet: stack(.loaded(Self.report(.notEnoughData, [6, 3, nil])))
      case .signsFound: stack(.loaded(Self.found))
      case .signsFoundWithClips:
        ApneaSignsStack(
          segment: $segment, breathing: .loaded(Self.found), snoring: .off, usesAppleWatch: $usesAppleWatch,
          actions: .none, pauseClips: Self.clips, playingClip: Self.clips[1].id, open: { _ in })
      case .signsFromApple:
        stack(.loaded(Self.report(
          .signsFound, [], signs: [.appleNotification(Self.now.addingTimeInterval(-4 * 24 * 3600))],
          apple: AppleBreathingCheck(nights: 6, elevatedNights: 4, notified: Self.now.addingTimeInterval(-4 * 24 * 3600)))))
      case .noSigns: stack(.loaded(Self.report(.noSigns, [3, 5, 2, nil, 4, 6, 1])))
      case .notHeardWell: stack(.loaded(Self.report(.notHeardWell, [nil, 4, nil, nil, nil, 7], limitations: [.quietNights(4)])))
      case .failed: stack(.failed)
      case .explainer: ApneaSignsPageView(page: .explainer) {}
      case .placementFar:
        VStack(spacing: 16) {
          ApneaPlacementAnimation(time: 1.8)
          ApneaPlacementAnimation(time: 6.0)
        }
        .modifier(ApneaSignsCardBackground())
        .padding(20)
      case .snoring:
        ApneaSignsStack(
          segment: .constant(.snoring), breathing: .off,
          snoring: .loaded(.report(SnoringPatternsContentGallery.report)), usesAppleWatch: $usesAppleWatch,
          actions: .none, open: { _ in })
      case .breathingOnly:
        ApneaSignsStack(
          segment: .constant(.snoring), breathing: .off, snoring: nil, usesAppleWatch: $usesAppleWatch,
          actions: .none, open: { _ in })
      case .lockedIntro:
        ApneaSignsStack(
          segment: $segment, breathing: .off, snoring: .off, usesAppleWatch: $usesAppleWatch, actions: .none,
          lock: .updateRequired, open: { _ in })
      case .lockedReport:
        ApneaSignsStack(
          segment: $segment, breathing: .loaded(Self.found), snoring: .off, usesAppleWatch: $usesAppleWatch,
          actions: .none, pauseClips: Self.clips, lock: .updateRequired, open: { _ in })
      }
    }
    .background(theme.palette.bgPrimary)
  }

  private func stack(_ state: ApneaSignsState) -> some View {
    ApneaSignsStack(
      segment: $segment, breathing: state, snoring: .off, usesAppleWatch: $usesAppleWatch, actions: .none,
      open: { _ in })
  }
}

#Preview("Intro") {
  ScrollView { ApneaSignsSheetGallery(screen: .intro) }
}

#Preview("Signs found") {
  ScrollView { ApneaSignsSheetGallery(screen: .signsFound) }
}

#Preview("Signs found, pause clips") {
  ScrollView { ApneaSignsSheetGallery(screen: .signsFoundWithClips) }
}

#Preview("Locked report") {
  ScrollView { ApneaSignsSheetGallery(screen: .lockedReport) }
}

#Preview("No signs, alternate theme") {
  ScrollView { ApneaSignsSheetGallery(screen: .noSigns) }
    .environment(\.theme, .previewAlternate)
}

#Preview("Explainer") {
  ScrollView { ApneaSignsSheetGallery(screen: .explainer) }
}
