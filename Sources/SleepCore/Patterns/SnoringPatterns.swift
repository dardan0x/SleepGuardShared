public import Foundation

/// Makes the Snoring Patterns report from several nights, with fixed rules.
///
/// Time the microphone was paused was not heard: it counts neither as snoring
/// nor as quiet, whatever `snoringResumed` says. That is stricter than
/// `Night.snoringDuration`, which the score uses, so the numbers can differ.
///
/// Every threshold is an engineering choice, not a clinical one.
public enum SnoringPatterns {
  /// Whether the report describes rhythm, the only finding that needs clips
  /// measured. Turn it on once `scripts/check-snore-accuracy.sh` passes on
  /// labelled recordings. While it is off, apps measure nothing.
  public static let includesRhythm = false

  /// The report looks back this far.
  public static let windowDays = 30
  public static let requiredNights = 5
  public static let minimumHeardTime: TimeInterval = 4 * 3600

  static let nightsForFair = 8
  static let nightsForGood = 14
  /// More unheard time than this lowers the data quality a step.
  static let unheardShareLimit = 0.1
  static let comparedDays = 14
  static let nightsPerComparedSpan = 4
  static let nightsForRhythm = 3
  static let intervalsForRhythm = 10
  static let steadySpread = 0.35

  public static func windowStart(now: Date) -> Date {
    now.addingTimeInterval(-Double(windowDays) * 24 * 3600)
  }

  /// `nights` in any order; those outside the window are ignored.
  public static func make(from nights: [MeasuredNight], now: Date) -> SnoringPatternResult {
    make(from: nights, now: now, includesRhythm: includesRhythm)
  }

  static func make(from nights: [MeasuredNight], now: Date, includesRhythm: Bool) -> SnoringPatternResult {
    let recorded = nights.filter { $0.night.start >= windowStart(now: now) && $0.night.start <= now }.map(Heard.init)
    let usable = recorded.filter { $0.time >= minimumHeardTime }
    let coverage = NightCoverage(recorded: recorded.count, usable: usable.count, required: requiredNights)
    guard usable.count >= requiredNights else { return .notEnoughData(coverage) }

    let snoring = usable.filter(\.hasSnoring)
    var findings: [PatternFinding] = [.frequency(nights: snoring.count, usable: usable.count)]
    if let typical = median(snoring.map(\.share)), let lowest = snoring.map(\.share).min(), let highest = snoring.map(\.share).max() {
      findings.append(.share(typical: typical, lowest: lowest, highest: highest))
      findings.append(.consistency(similar: isSimilar(usable.map(\.share))))
    }
    if !snoring.isEmpty, let change = change(in: usable, now: now) {
      findings.append(.change(change))
    }
    let rhythm = includesRhythm ? rhythm(of: usable) : nil
    if let rhythm { findings.append(rhythm) }

    var limitations: [PatternLimitation] = []
    if recorded.count > usable.count { limitations.append(.shortNights(recorded.count - usable.count)) }
    let melody = usable.filter { $0.night.melodyGapsDuration > 0 }.count
    if melody > 0 { limitations.append(.melodyPauses(nights: melody)) }
    let interrupted = usable.filter { $0.night.interruptionDuration > 0 }.count
    if interrupted > 0 { limitations.append(.interruptions(nights: interrupted)) }
    if includesRhythm, rhythm == nil, !snoring.isEmpty { limitations.append(.rhythmUnknown) }
    limitations.append(.anyoneInTheRoom)

    return .report(SnoringPatternReport(
      coverage: coverage,
      nights: usable.map { NightSnoring(start: $0.night.start, share: $0.share) }.sorted { $0.start < $1.start },
      dataQuality: dataQuality(of: usable), findings: findings, limitations: limitations))
  }

  // MARK: - Rules

  private static func dataQuality(of nights: [Heard]) -> DataQuality {
    let total = nights.reduce(0) { $0 + $1.night.duration }
    let heard = nights.reduce(0) { $0 + $1.time }
    let hasLongGaps = total > 0 && 1 - heard / total > unheardShareLimit
    if nights.count >= nightsForGood { return hasLongGaps ? .fair : .good }
    if nights.count >= nightsForFair { return hasLongGaps ? .limited : .fair }
    return .limited
  }

  /// The middle half of the nights lies close together.
  private static func isSimilar(_ shares: [Double]) -> Bool {
    guard let typical = median(shares), let spread = middleSpread(shares) else { return true }
    return spread <= max(0.05, typical * 0.5)
  }

  /// `nil` unless both spans have enough nights.
  private static func change(in nights: [Heard], now: Date) -> PatternFinding.Change? {
    let split = now.addingTimeInterval(-Double(comparedDays) * 24 * 3600)
    let oldest = now.addingTimeInterval(-Double(2 * comparedDays) * 24 * 3600)
    let recent = nights.filter { $0.night.start >= split }.map(\.share)
    let before = nights.filter { $0.night.start >= oldest && $0.night.start < split }.map(\.share)
    guard recent.count >= nightsPerComparedSpan, before.count >= nightsPerComparedSpan,
          let now = median(recent), let then = median(before) else { return nil }
    guard abs(now - then) >= max(0.03, then * 0.3) else { return .similar }
    return now > then ? .more : .less
  }

  /// Each night weighs the same, however many clips it has.
  private static func rhythm(of nights: [Heard]) -> PatternFinding? {
    let perNight = nights.compactMap { night -> (interval: Double, spread: Double)? in
      guard night.intervals.count >= intervalsForRhythm, let typical = median(night.intervals), typical > 0,
            let spread = middleSpread(night.intervals) else { return nil }
      return (typical, spread / typical)
    }
    guard perNight.count >= nightsForRhythm, let interval = median(perNight.map(\.interval)),
          let spread = median(perNight.map(\.spread)) else { return nil }
    return .rhythm(interval: interval, steady: spread <= steadySpread)
  }

  // MARK: - Numbers

  private static func median(_ values: [Double]) -> Double? {
    quantile(0.5, of: values)
  }

  /// The distance between the first and third quartile.
  private static func middleSpread(_ values: [Double]) -> Double? {
    guard let low = quantile(0.25, of: values), let high = quantile(0.75, of: values) else { return nil }
    return high - low
  }

  private static func quantile(_ share: Double, of values: [Double]) -> Double? {
    guard !values.isEmpty else { return nil }
    let sorted = values.sorted()
    let position = Double(sorted.count - 1) * share
    let lower = Int(position)
    let upper = min(lower + 1, sorted.count - 1)
    return sorted[lower] + (sorted[upper] - sorted[lower]) * (position - Double(lower))
  }
}

/// A night reduced to what the microphone heard.
private struct Heard {
  let night: Night
  /// Time the microphone was on.
  let time: TimeInterval
  /// Snoring's part of it, 0...1; 0 on a night without snoring worth showing.
  let share: Double
  let hasSnoring: Bool
  /// Snore to snore, from the night's clear clips. Each stays inside its clip.
  let intervals: [TimeInterval]

  init(_ measured: MeasuredNight) {
    let night = measured.night
    self.night = night
    time = max(0, night.duration - night.gapsDuration)
    hasSnoring = !night.displayableEpisodes.isEmpty
    let gaps = night.recordingGaps.map { $0.startOffset...($0.startOffset + max(0, $0.duration)) }
    let snoring = night.events.filter { $0.category == .snoring }.reduce(0.0) { total, event in
      let start = max(0, event.start.timeIntervalSince(night.start))
      let end = min(night.duration, event.end.timeIntervalSince(night.start))
      let paused = gaps.reduce(0.0) { $0 + max(0, min(end, $1.upperBound) - max(start, $1.lowerBound)) }
      return total + max(0, end - start - paused)
    }
    share = hasSnoring && time > 0 ? min(1, snoring / time) : 0
    intervals = measured.measurements.values.filter { $0.quality == .good }.flatMap(\.intervals)
  }
}
