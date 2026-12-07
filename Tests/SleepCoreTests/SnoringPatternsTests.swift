import Foundation
import Testing
@testable import SleepCore

/// Nights made up from numbers. None stands for a medical case.
struct SnoringPatternsTests {
  private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)

  /// A night `daysAgo`, with one snoring event covering `share` of it.
  private func night(
    _ daysAgo: Double, hours: Double = 8, share: Double = 0.1, gaps: [RecordingGap] = [],
    clip: ClipMeasurement? = nil) -> MeasuredNight
  {
    let start = now.addingTimeInterval(-daysAgo * 24 * 3600)
    let events = share > 0
      ? [NightEvent(start: start.addingTimeInterval(3600), duration: share * hours * 3600, intensity: .light)] : []
    let night = Night(start: start, end: start.addingTimeInterval(hours * 3600), events: events, recordingGaps: gaps)
    return MeasuredNight(night: night, measurements: clip.flatMap { clip in events.first.map { [$0.id: clip] } } ?? [:])
  }

  private func clip(every interval: Double, jitter: Double = 0.1, count: Int = 20, quality: ClipMeasurement.Quality = .good) -> ClipMeasurement {
    ClipMeasurement(
      quality: quality, measuredDuration: 120,
      intervals: (0..<count).map { interval + ($0.isMultiple(of: 2) ? jitter : -jitter) })
  }

  private func report(_ nights: [MeasuredNight], rhythm: Bool = false) throws -> SnoringPatternReport {
    guard case let .report(report) = SnoringPatterns.make(from: nights, now: now, includesRhythm: rhythm) else {
      throw Missing()
    }
    return report
  }

  private struct Missing: Error {}

  private func share(_ report: SnoringPatternReport) -> Double? {
    report.findings.compactMap { if case let .share(typical, _, _) = $0 { typical } else { nil } }.first
  }

  // MARK: - Enough data

  @Test func tooFewNightsGiveNoReport() {
    #expect(SnoringPatterns.make(from: [], now: now) == .notEnoughData(NightCoverage(recorded: 0, usable: 0, required: 5)))
    let nights = (1...4).map { night(Double($0)) } + [night(5, hours: 3), night(31), night(-1)]
    #expect(SnoringPatterns.make(from: nights, now: now) == .notEnoughData(NightCoverage(recorded: 5, usable: 4, required: 5)))
  }

  @Test func aNightMostlyPausedIsNotUsable() {
    let paused = night(5, gaps: [RecordingGap(startOffset: 0, duration: 5 * 3600, kind: .interruption)])
    #expect(SnoringPatterns.make(from: (1...4).map { night(Double($0)) } + [paused], now: now)
      == .notEnoughData(NightCoverage(recorded: 5, usable: 4, required: 5)))
  }

  @Test(arguments: [(5, DataQuality.limited), (8, .fair), (14, .good)])
  func moreNightsRaiseTheDataQuality(_ count: Int, _ quality: DataQuality) throws {
    #expect(try report((1...count).map { night(Double($0)) }).dataQuality == quality)
  }

  @Test func longPausesLowerTheDataQualityAndNotTheFindings() throws {
    let gap = RecordingGap(startOffset: 6 * 3600, duration: 3600, kind: .interruption)
    let result = try report((1...14).map { night(Double($0), gaps: [gap]) })
    #expect(result.dataQuality == .fair)
    #expect(result.findings.first == .frequency(nights: 14, usable: 14))
    #expect(result.limitations == [.interruptions(nights: 14), .anyoneInTheRoom])
  }

  // MARK: - Findings

  @Test func similarNights() throws {
    let result = try report((1...10).map { night(Double($0), share: 0.2 + Double($0 % 3) * 0.01) })
    #expect(result.findings.contains(.frequency(nights: 10, usable: 10)))
    #expect(abs(try #require(share(result)) - 0.21) < 0.011)
    #expect(result.findings.contains(.consistency(similar: true)))
  }

  @Test func nightsThatDiffer() throws {
    let result = try report((1...10).map { night(Double($0), share: $0.isMultiple(of: 2) ? 0.4 : 0) })
    #expect(result.findings.contains(.frequency(nights: 5, usable: 10)))
    #expect(result.findings.contains(.consistency(similar: false)))
    #expect(abs(try #require(share(result)) - 0.4) < 0.001) // nights with snoring only
  }

  /// No snoring is a count of 0 and nothing else: no verdict.
  @Test func noDetectedSnoring() throws {
    let result = try report((1...20).map { night(Double($0), share: 0) })
    #expect(result.findings == [.frequency(nights: 0, usable: 20)])
    #expect(result.limitations == [.anyoneInTheRoom])
  }

  @Test(arguments: [(0.3, 0.1, PatternFinding.Change.more), (0.1, 0.3, .less), (0.2, 0.21, .similar)])
  func twoWeeksAgainstTheTwoBefore(_ recent: Double, _ before: Double, _ change: PatternFinding.Change) throws {
    let nights = (1...5).map { night(Double($0), share: recent) } + (15...20).map { night(Double($0), share: before) }
    #expect(try report(nights).findings.contains(.change(change)))
  }

  @Test func noComparisonWithoutEnoughNightsOnBothSides() throws {
    let nights = (1...6).map { night(Double($0)) } + (15...17).map { night(Double($0)) }
    #expect(try !report(nights).findings.contains { if case .change = $0 { true } else { false } })
  }

  // MARK: - Pauses aren't snoring, or breathing

  @Test(arguments: [true, false])
  func aMelodyPauseInsideSnoringNeverAddsSnoring(_ resumed: Bool) throws {
    let gap = RecordingGap(startOffset: 3700, duration: 300, snoringResumed: resumed)
    let without = try report((1...6).map { night(Double($0)) })
    let with = try report((1...6).map { night(Double($0), gaps: [gap]) })
    let expected = 2580.0 / 28500 // 2880 s of snoring in 28800 s, both less the 300 s pause
    #expect(abs(try #require(share(with)) - expected) < 0.0001)
    #expect(try #require(share(with)) < #require(share(without)))
    #expect(with.limitations == [.melodyPauses(nights: 6), .anyoneInTheRoom])
  }

  @Test func aPauseAfterSnoringIsNotCountedAsSnoring() throws {
    let gap = RecordingGap(startOffset: 6 * 3600, duration: 600, snoringResumed: true)
    let result = try report((1...6).map { night(Double($0), gaps: [gap]) })
    let expected = 2880.0 / 28200
    #expect(abs(try #require(share(result)) - expected) < 0.0001)
  }

  // MARK: - Rhythm

  @Test func rhythmStaysOutUntilItsAccuracyIsChecked() throws {
    let nights = (1...6).map { night(Double($0), clip: clip(every: 4)) }
    #expect(SnoringPatterns.make(from: nights, now: now) == .report(try report(nights, rhythm: SnoringPatterns.includesRhythm)))
    #expect(try !report(nights).findings.contains { if case .rhythm = $0 { true } else { false } })
    #expect(try !report(nights).limitations.contains(.rhythmUnknown))
  }

  @Test(arguments: [(0.1, true), (1.8, false)])
  func rhythmIsTheUsualTimeBetweenSnores(_ jitter: Double, _ steady: Bool) throws {
    let nights = (1...6).map { night(Double($0), clip: clip(every: 4, jitter: jitter)) }
    let finding = try #require(try report(nights, rhythm: true).findings.last)
    guard case let .rhythm(interval, isSteady) = finding else { throw Missing() }
    #expect(abs(interval - 4) < 0.01)
    #expect(isSteady == steady)
  }

  @Test func unclearOrShortClipsSayNothingAboutRhythm() throws {
    let nights = [night(1, clip: clip(every: 4)), night(2, clip: clip(every: 4)), night(3, clip: clip(every: 9, quality: .noisy)),
                  night(4, clip: clip(every: 9, count: 5)), night(5)]
    let result = try report(nights, rhythm: true)
    #expect(!result.findings.contains { if case .rhythm = $0 { true } else { false } })
    #expect(result.limitations == [.rhythmUnknown, .anyoneInTheRoom])
  }

  // MARK: - The nights

  @Test func usableNightsComeOldestFirst() throws {
    let result = try report((1...6).map { night(Double($0), share: $0 == 2 ? 0 : 0.1) } + [night(7, hours: 2)])
    #expect(result.nights.map(\.start) == (1...6).reversed().map { now.addingTimeInterval(-Double($0) * 24 * 3600) })
    #expect(result.nights.map { $0.share > 0 } == [true, true, true, true, false, true])
  }

  // MARK: - The same everywhere

  @Test func orderDoesNotMatter() {
    let nights = SampleNights.make(count: 20, before: now).map { MeasuredNight(night: $0) }
    #expect(SnoringPatterns.make(from: nights, now: now) == SnoringPatterns.make(from: nights.reversed(), now: now))
  }
}
