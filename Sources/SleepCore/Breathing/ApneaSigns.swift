public import Foundation

/// Makes the Sleep Apnea Signs report from phone nights and Apple's data,
/// with fixed rules and no weights (SleepGuard's ADR 0013).
///
/// - A phone night counts when breathing was heard for an hour while asleep
///   (Watch time awake is left out). Its pauses are per hour heard, never AHI.
/// - Pauses are a sign when half or more of the nights heard well reach
///   `pausesPerHourElevated`. One night is never a sign.
/// - Apple's data is a sign when half or more of at least `appleNightsNeeded`
///   nights were elevated, or when Apple sent its own notification.
/// - Snoring is context only. Missing data is never "no signs".
///
/// Every threshold is an engineering choice, not a clinical one. The pause
/// limit comes from the sleep-lab check in F29-T3 and still needs other data.
public enum ApneaSigns {
  /// The report looks back this far.
  public static let windowDays = 30
  public static let requiredNights = 5
  public static let minimumHeardTime: TimeInterval = 3600
  public static let heardNightsNeeded = 3
  public static let pausesPerHourElevated = 10.0
  public static let appleNightsNeeded = 10
  /// Half or more of the nights, for both sources.
  public static let elevatedShare = 0.5

  public static func windowStart(now: Date) -> Date {
    now.addingTimeInterval(-Double(windowDays) * 24 * 3600)
  }

  /// The report as each app shows it. With Apple Watch data on, the nights
  /// that count and have no sleep stages get them from `stages` (to leave
  /// time awake out), and Apple's own breathing data comes from `apple`. Off,
  /// neither is asked. Nothing read is stored: the apps pass Health reads.
  public static func report(
    on nights: [Night], usesAppleWatch: Bool, now: Date,
    stages: (Night) async -> [SleepStageSegment],
    apple: (_ from: Date, _ to: Date) async -> AppleBreathingData,
    isolation: isolated (any Actor)? = #isolation) async -> ApneaSignsReport
  {
    guard usesAppleWatch else { return make(from: nights, apple: .none, now: now) }
    let since = windowStart(now: now)
    var nights = nights
    for index in nights.indices where counts(nights[index], since: since, now: now) && nights[index].sleepStages.isEmpty {
      nights[index].sleepStages = await stages(nights[index])
    }
    return await make(from: nights, apple: apple(since, now), now: now)
  }

  private static func counts(_ night: Night, since: Date, now: Date) -> Bool {
    (since...now).contains(night.start) && night.breathing?.version == BreathingPauseFinder.version
  }

  /// `nights` in any order: those outside the window, recorded with the check
  /// off or by another `BreathingPauseFinder.version` are left out.
  public static func make(from nights: [Night], apple: AppleBreathingData, now: Date) -> ApneaSignsReport {
    let window = windowStart(now: now)...now
    let measured = nights.filter { counts($0, since: window.lowerBound, now: now) }
      .sorted { $0.start < $1.start }
    let phone = measured.map(NightPauses.init)
    let heard = phone.filter { $0.perHour != nil }
    let coverage = BreathingCoverage(recorded: phone.count, heardWell: heard.count, required: requiredNights)
    let appleCheck = check(apple, in: window)

    var signs: [ApneaSign] = []
    let phoneDecides = phone.count >= requiredNights && heard.count >= heardNightsNeeded
    if phoneDecides, let sign = pauseSign(heard) { signs.append(sign) }
    if let appleCheck {
      if appleCheck.nights >= appleNightsNeeded, isElevated(appleCheck.elevatedNights, of: appleCheck.nights) {
        signs.append(.appleBreathingDisturbances(elevatedNights: appleCheck.elevatedNights, nights: appleCheck.nights))
      }
      if let notified = appleCheck.notified { signs.append(.appleNotification(notified)) }
    }

    let appleDecides = (appleCheck?.nights ?? 0) >= appleNightsNeeded
    let outcome: ApneaSignsOutcome = if !signs.isEmpty {
      .signsFound
    } else if phoneDecides || appleDecides {
      .noSigns
    } else if phone.count < requiredNights {
      .notEnoughData
    } else {
      .notHeardWell
    }

    var limitations: [ApneaLimitation] = []
    if phone.count > heard.count { limitations.append(.quietNights(phone.count - heard.count)) }
    let melody = measured.filter { $0.melodyGapsDuration > 0 }.count
    if melody > 0 { limitations.append(.melodyPauses(nights: melody)) }
    let interrupted = measured.filter { $0.interruptionDuration > 0 }.count
    if interrupted > 0 { limitations.append(.interruptions(nights: interrupted)) }

    return ApneaSignsReport(
      outcome: outcome, signs: signs, coverage: coverage, nights: phone, apple: appleCheck,
      snoringNights: measured.filter { !$0.displayableEpisodes.isEmpty }.count, limitations: limitations)
  }

  // MARK: - Rules

  private static func pauseSign(_ heard: [NightPauses]) -> ApneaSign? {
    let elevated = heard.filter(\.elevated).count
    guard isElevated(elevated, of: heard.count), let typical = median(heard.compactMap(\.perHour)) else { return nil }
    return .breathingPauses(elevatedNights: elevated, heardNights: heard.count, typicalPerHour: typical)
  }

  /// `nil` when Health holds nothing in the window.
  private static func check(_ apple: AppleBreathingData, in window: ClosedRange<Date>) -> AppleBreathingCheck? {
    let nights = apple.nights.filter { window.contains($0.date) }
    let notified = apple.notifications.filter { window.contains($0) }.max()
    guard !nights.isEmpty || notified != nil else { return nil }
    return AppleBreathingCheck(nights: nights.count, elevatedNights: nights.filter(\.elevated).count, notified: notified)
  }

  private static func isElevated(_ count: Int, of total: Int) -> Bool {
    total > 0 && Double(count) >= Double(total) * elevatedShare
  }

  private static func median(_ values: [Double]) -> Double? {
    guard !values.isEmpty else { return nil }
    let sorted = values.sorted()
    let middle = sorted.count / 2
    return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
  }
}

extension NightPauses {
  /// A night's breathing with Watch time awake left out: heard time that
  /// overlaps it, and pauses whose middle falls in it.
  init(_ night: Night) {
    let awake = night.sleepStages.filter { $0.stage == .awake }
      .map { $0.startOffset...($0.startOffset + max(0, $0.duration)) }
    let breathing = night.breathing ?? NightBreathing(version: "", heard: [], pauses: [])
    let heardTime = breathing.heard.reduce(0.0) { total, span in
      let overlap = awake.reduce(0.0) { $0 + max(0, min(span.end, $1.upperBound) - max(span.start, $1.lowerBound)) }
      return total + max(0, span.duration - overlap)
    }
    let pauses = breathing.pauses.filter { pause in !awake.contains { $0.contains((pause.start + pause.end) / 2) } }.count
    let perHour = heardTime >= ApneaSigns.minimumHeardTime ? Double(pauses) / (heardTime / 3600) : nil
    self.init(
      start: night.start, heardTime: heardTime, pauses: pauses, perHour: perHour,
      elevated: (perHour ?? 0) >= ApneaSigns.pausesPerHourElevated)
  }
}
