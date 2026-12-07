import Foundation
import SleepCore
import SleepStrings

/// The report's values as text.
enum SnoringPatternsText {
  struct Row: Equatable {
    let title: String
    let detail: String
  }

  private static let days = "\(SnoringPatterns.windowDays)"
  private static let hours = "\(Int(SnoringPatterns.minimumHeardTime / 3600))"

  static var window: String {
    BriefingText.fill(Strings.snoringPatternsReportWindow, days)
  }

  static var introWindow: String {
    BriefingText.fill(Strings.snoringPatternsIntroWindowTitle, days)
  }

  static var introNeeds: String {
    BriefingText.fill(Strings.snoringPatternsIntroWindowDetail, "\(SnoringPatterns.requiredNights)", hours)
  }

  static func waitingHeadline(_ coverage: NightCoverage) -> String {
    BriefingText.fill(Strings.snoringPatternsWaitingHeadline, "\(coverage.usable)", "\(coverage.required)")
  }

  static func waitingMessage(_ coverage: NightCoverage) -> String {
    let missing = coverage.required - coverage.usable
    return missing == 1
      ? BriefingText.fill(Strings.snoringPatternsWaitingMessageOne, hours, days)
      : BriefingText.fill(Strings.snoringPatternsWaitingMessageMany, "\(missing)", hours, days)
  }

  /// How often is the headline; every other finding is a `row`.
  static func headline(_ finding: PatternFinding) -> (title: String, message: String?)? {
    guard case let .frequency(nights, usable) = finding else { return nil }
    return nights == 0
      ? (BriefingText.fill(Strings.snoringPatternsReportHeadlineNone, "\(usable)"), Strings.snoringPatternsReportNoneMessage)
      : (BriefingText.fill(Strings.snoringPatternsReportHeadline, "\(nights)", "\(usable)"), nil)
  }

  static func row(_ finding: PatternFinding) -> Row? {
    switch finding {
    case .frequency:
      nil
    case let .share(typical, lowest, highest):
      Row(
        title: BriefingText.fill(Strings.snoringPatternsShareTitle, percent(typical)),
        detail: BriefingText.fill(Strings.snoringPatternsShareDetail, percent(lowest), percent(highest)))
    case .consistency(similar: true):
      Row(title: Strings.snoringPatternsConsistencySimilarTitle, detail: Strings.snoringPatternsConsistencySimilarDetail)
    case .consistency(similar: false):
      Row(title: Strings.snoringPatternsConsistencyDifferentTitle, detail: Strings.snoringPatternsConsistencyDifferentDetail)
    case .change(.more):
      Row(title: Strings.snoringPatternsChangeMore, detail: Strings.snoringPatternsChangeDetail)
    case .change(.less):
      Row(title: Strings.snoringPatternsChangeLess, detail: Strings.snoringPatternsChangeDetail)
    case .change(.similar):
      Row(title: Strings.snoringPatternsChangeSimilar, detail: Strings.snoringPatternsChangeDetail)
    case let .rhythm(interval, steady):
      Row(
        title: BriefingText.fill(
          Strings.snoringPatternsRhythmTitle, interval.formatted(.number.precision(.fractionLength(1)))),
        detail: steady ? Strings.snoringPatternsRhythmSteady : Strings.snoringPatternsRhythmVaried)
    }
  }

  static func quality(_ quality: DataQuality) -> String {
    switch quality {
    case .limited: Strings.snoringPatternsQualityLimited
    case .fair: Strings.snoringPatternsQualityFair
    case .good: Strings.snoringPatternsQualityGood
    }
  }

  static func limitation(_ limitation: PatternLimitation) -> String {
    switch limitation {
    case let .shortNights(count):
      counted(count, one: Strings.snoringPatternsLimitShortOne, many: Strings.snoringPatternsLimitShortMany)
    case let .melodyPauses(nights):
      counted(nights, one: Strings.snoringPatternsLimitMelodyOne, many: Strings.snoringPatternsLimitMelodyMany)
    case let .interruptions(nights):
      counted(nights, one: Strings.snoringPatternsLimitInterruptedOne, many: Strings.snoringPatternsLimitInterruptedMany)
    case .rhythmUnknown:
      Strings.snoringPatternsLimitRhythm
    case .anyoneInTheRoom:
      Strings.snoringPatternsLimitRoom
    }
  }

  static func chartValue(_ nights: [NightSnoring]) -> String {
    let shares = nights.map(\.share)
    return BriefingText.fill(
      Strings.a11ySnoringPatternsChartValueFormat, "\(nights.count)", percent(shares.min() ?? 0), percent(shares.max() ?? 0))
  }

  /// "18%"; a little snoring is "<1%", never "0%".
  static func percent(_ share: Double) -> String {
    let style = FloatingPointFormatStyle<Double>.Percent().precision(.fractionLength(0))
    return share > 0 && share < 0.01 ? "<" + 0.01.formatted(style) : share.formatted(style)
  }

  private static func counted(_ count: Int, one: String, many: String) -> String {
    count == 1 ? one : BriefingText.fill(many, "\(count)")
  }
}
