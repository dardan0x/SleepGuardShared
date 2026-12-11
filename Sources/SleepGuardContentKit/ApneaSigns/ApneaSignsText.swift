import Foundation
import SleepCore
import SleepStrings

/// The Sleep Apnea Signs report's values as text. No percentage, risk or AHI
/// (SleepGuard's ADR 0013).
enum ApneaSignsText {
  struct Row: Equatable {
    let source: String
    let title: String
    let detail: String
  }

  static var introNights: String {
    BriefingText.fill(Strings.apneaSignsIntroNightsDetail, "\(ApneaSigns.requiredNights)")
  }

  static func waitingHeadline(_ coverage: BreathingCoverage) -> String {
    BriefingText.fill(Strings.apneaSignsWaitingHeadline, "\(min(coverage.recorded, coverage.required))", "\(coverage.required)")
  }

  static func waitingMessage(_ coverage: BreathingCoverage) -> String {
    let missing = max(1, coverage.required - coverage.recorded)
    return missing == 1 ? Strings.apneaSignsWaitingMessageOne : BriefingText.fill(Strings.apneaSignsWaitingMessageMany, "\(missing)")
  }

  /// No night count when every sign came from Apple Watch.
  static func window(_ report: ApneaSignsReport) -> String {
    report.coverage.recorded == 0
      ? BriefingText.fill(Strings.apneaSignsReportWindowDays, "\(ApneaSigns.windowDays)")
      : BriefingText.fill(Strings.apneaSignsReportWindow, "\(ApneaSigns.windowDays)", "\(report.coverage.recorded)")
  }

  static var keepMessage: String {
    BriefingText.fill(Strings.apneaSignsKeepMessage, "\(ApneaSigns.windowDays)")
  }

  static func result(_ outcome: ApneaSignsOutcome) -> (title: String, detail: String) {
    switch outcome {
    case .signsFound: (Strings.apneaSignsResultSignsTitle, Strings.apneaSignsResultSignsDetail)
    case .noSigns: (Strings.apneaSignsResultNoneTitle, Strings.apneaSignsResultNoneDetail)
    case .notHeardWell: (Strings.apneaSignsResultQuietTitle, Strings.apneaSignsResultQuietDetail)
    case .notEnoughData: (Strings.apneaSignsResultNotEnoughTitle, Strings.apneaSignsResultNotEnoughDetail)
    }
  }

  /// The phone's row: the sign, or the typical rate when it isn't one.
  /// `nil` while too few nights were heard well to say.
  static func pauses(_ report: ApneaSignsReport) -> Row? {
    let limit = number(ApneaSigns.pausesPerHourElevated)
    for sign in report.signs {
      if case let .breathingPauses(elevated, heard, typical) = sign {
        return Row(
          source: Strings.apneaSignsSignPausesSource,
          title: BriefingText.fill(Strings.apneaSignsSignPausesTitle, number(typical)),
          detail: BriefingText.fill(Strings.apneaSignsSignPausesDetail, "\(elevated)", "\(heard)", limit))
      }
    }
    let rates = report.nights.compactMap(\.perHour).sorted()
    guard report.coverage.heardWell >= ApneaSigns.heardNightsNeeded, !rates.isEmpty else { return nil }
    return Row(
      source: Strings.apneaSignsSignPausesSource,
      title: BriefingText.fill(Strings.apneaSignsSignPausesTitle, number(rates[rates.count / 2])),
      detail: BriefingText.fill(Strings.apneaSignsSignPausesNone, limit))
  }

  /// Apple Watch's row; `nil` without Apple data (the view says so).
  static func apple(_ check: AppleBreathingCheck) -> Row? {
    let source = Strings.apneaSignsAppleSource
    let needed = "\(ApneaSigns.appleNightsNeeded)"
    guard check.nights > 0 else { return nil }
    if check.nights < ApneaSigns.appleNightsNeeded {
      return Row(
        source: source, title: BriefingText.fill(Strings.apneaSignsAppleFewTitle, "\(check.nights)"),
        detail: BriefingText.fill(Strings.apneaSignsAppleFewDetail, needed))
    }
    let elevated = "\(check.elevatedNights)", nights = "\(check.nights)"
    return Double(check.elevatedNights) >= Double(check.nights) * ApneaSigns.elevatedShare
      ? Row(
        source: source, title: Strings.apneaSignsAppleElevatedTitle,
        detail: BriefingText.fill(Strings.apneaSignsAppleElevatedDetail, elevated, nights, needed))
      : Row(
        source: source, title: Strings.apneaSignsAppleCalmTitle,
        detail: BriefingText.fill(Strings.apneaSignsAppleCalmDetail, elevated, nights))
  }

  static func notified(_ date: Date) -> String {
    BriefingText.fill(Strings.apneaSignsAppleNotified, date.formatted(.dateTime.month(.wide).day()))
  }

  /// When one source found a sign and the other couldn't confirm it.
  static func disagreement(_ report: ApneaSignsReport) -> String? {
    let phone = report.signs.contains { if case .breathingPauses = $0 { true } else { false } }
    let apple = report.signs.contains { if case .breathingPauses = $0 { false } else { true } }
    if phone, !apple, let check = report.apple, check.nights >= ApneaSigns.appleNightsNeeded {
      return Strings.apneaSignsDisagreePhoneOnly
    }
    if apple, !phone, report.coverage.recorded >= report.coverage.required,
       report.coverage.heardWell < ApneaSigns.heardNightsNeeded
    {
      return Strings.apneaSignsDisagreeWatchOnly
    }
    return nil
  }

  static func snoring(_ report: ApneaSignsReport) -> String? {
    guard report.coverage.recorded > 0 else { return nil }
    return BriefingText.fill(Strings.apneaSignsSnoringContext, "\(report.snoringNights)", "\(report.coverage.recorded)")
  }

  /// The PDF's notes under the signs: Apple's notification and credit, or
  /// that no Watch data was found; then any disagreement and snoring.
  static func pdfNotes(_ report: ApneaSignsReport) -> [String] {
    var notes: [String] = if let apple = report.apple {
      (apple.notified.map { [notified($0)] } ?? []) + [Strings.apneaSignsAppleCredit]
    } else {
      [Strings.apneaSignsAppleNoneTitle]
    }
    notes += [disagreement(report), snoring(report)].compactMap(\.self)
    return notes
  }

  static func limitation(_ limitation: ApneaLimitation) -> String {
    switch limitation {
    case let .quietNights(count):
      counted(count, one: Strings.apneaSignsLimitQuietOne, many: Strings.apneaSignsLimitQuietMany)
    case let .melodyPauses(nights):
      counted(nights, one: Strings.apneaSignsLimitMelodyOne, many: Strings.apneaSignsLimitMelodyMany)
    case let .interruptions(nights):
      counted(nights, one: Strings.apneaSignsLimitInterruptedOne, many: Strings.apneaSignsLimitInterruptedMany)
    }
  }

  static func chartValue(_ nights: [NightPauses]) -> String {
    BriefingText.fill(
      Strings.a11yApneaSignsChartValueFormat, "\(nights.count)", "\(nights.filter { $0.perHour != nil }.count)",
      "\(nights.filter(\.elevated).count)")
  }

  /// Whole numbers: "about 14 times an hour".
  static func number(_ value: Double) -> String {
    value.formatted(.number.precision(.fractionLength(0)))
  }

  private static func counted(_ count: Int, one: String, many: String) -> String {
    count == 1 ? one : BriefingText.fill(many, "\(count)")
  }
}
