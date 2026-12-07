import SleepCore
import SwiftUI
import SleepGuardDesignKit

/// The Snoring Patterns card and sheet with sample values, for previews and
/// render tests. Internal: sample data only.
struct SnoringPatternsContentGallery: View {
  enum Screen: CaseIterable {
    case card
    case intro
    case loading
    case waiting
    case report
    /// No snoring detected: a count, and no verdict.
    case reportWithoutSnoring
    /// Thirty nights and every finding and limitation.
    case reportEverything
    case failed
  }

  let screen: Screen

  static let now = Date(timeIntervalSinceReferenceDate: 815_000_000)

  static func nights(_ shares: [Double]) -> [NightSnoring] {
    shares.enumerated().map { index, share in
      NightSnoring(start: now.addingTimeInterval(Double(index - shares.count) * 24 * 3600), share: share)
    }
  }

  static let report = SnoringPatternReport(
    coverage: NightCoverage(recorded: 14, usable: 12, required: 5),
    nights: nights([0.18, 0.22, 0, 0.12, 0.25, 0, 0.04, 0.31, 0.16, 0, 0.18, 0.28]),
    dataQuality: .fair,
    findings: [
      .frequency(nights: 9, usable: 12), .share(typical: 0.18, lowest: 0.04, highest: 0.31),
      .consistency(similar: false), .change(.more),
    ],
    limitations: [.shortNights(2), .melodyPauses(nights: 3), .anyoneInTheRoom])

  static let withoutSnoring = SnoringPatternReport(
    coverage: NightCoverage(recorded: 8, usable: 8, required: 5), nights: nights(Array(repeating: 0, count: 8)),
    dataQuality: .fair, findings: [.frequency(nights: 0, usable: 8)], limitations: [.anyoneInTheRoom])

  static let everything = SnoringPatternReport(
    coverage: NightCoverage(recorded: 31, usable: 30, required: 5),
    nights: nights((0..<30).map { 0.005 + Double($0 % 7) * 0.03 }),
    dataQuality: .good,
    findings: [
      .frequency(nights: 30, usable: 30), .share(typical: 0.09, lowest: 0.005, highest: 0.185),
      .consistency(similar: true), .change(.similar), .rhythm(interval: 4.1, steady: true),
    ],
    limitations: [.shortNights(1), .melodyPauses(nights: 1), .interruptions(nights: 2), .rhythmUnknown, .anyoneInTheRoom])

  var body: some View {
    Group {
      switch screen {
      case .card: SnoringPatternsCard {}.padding(20)
      case .intro: stack(.off)
      case .loading: stack(.loading)
      case .waiting: stack(.loaded(.notEnoughData(NightCoverage(recorded: 4, usable: 3, required: 5))))
      case .report: stack(.loaded(.report(Self.report)))
      case .reportWithoutSnoring: stack(.loaded(.report(Self.withoutSnoring)))
      case .reportEverything: stack(.loaded(.report(Self.everything)))
      case .failed: stack(.failed)
      }
    }
    .background(SnoringPatternsBackground())
  }

  private func stack(_ state: SnoringPatternsState) -> some View {
    SnoringPatternsStack(state: state, onTurnOn: {}, onTurnOff: {}, onRetry: {}, onClose: {})
  }
}

private struct SnoringPatternsBackground: View {
  @Environment(\.theme) private var theme

  var body: some View {
    theme.palette.bgPrimary
  }
}

#Preview("Intro") {
  ScrollView { SnoringPatternsContentGallery(screen: .intro) }
}

#Preview("Report") {
  ScrollView { SnoringPatternsContentGallery(screen: .report) }
}

#Preview("Too few nights") {
  ScrollView { SnoringPatternsContentGallery(screen: .waiting) }
    .environment(\.theme, .previewAlternate)
}
