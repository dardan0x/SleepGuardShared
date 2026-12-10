import Foundation
import Testing
@testable import SleepCore

/// Nights made up from numbers. None stands for a medical case.
struct ApneaSignsTests {
  private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)

  /// A night `daysAgo` with breathing heard for `heardHours` and `pauses`
  /// 20-second pauses spread over that time.
  private func night(
    _ daysAgo: Double, heardHours: Double = 4, pauses: Int = 0, version: String = BreathingPauseFinder.version,
    awake: [SleepStageSegment] = [], snoring: Bool = false, gaps: [RecordingGap] = []) -> Night
  {
    let start = now.addingTimeInterval(-daysAgo * 24 * 3600)
    let heard = heardHours * 3600
    let step = pauses > 0 ? heard / Double(pauses) : 0
    let breathing = NightBreathing(
      version: version, heard: [.init(start: 0, end: heard)],
      pauses: (0..<pauses).map { .init(start: Double($0) * step + 1, end: Double($0) * step + 21) })
    let events = snoring ? [NightEvent(start: start.addingTimeInterval(600), duration: 1800, intensity: .light)] : []
    return Night(
      start: start, end: start.addingTimeInterval(8 * 3600), events: events, recordingGaps: gaps,
      sleepStages: awake, breathing: breathing)
  }

  private func nights(_ count: Int, pauses: Int = 0, heardHours: Double = 4) -> [Night] {
    (1...count).map { night(Double($0), heardHours: heardHours, pauses: pauses) }
  }

  private func apple(_ count: Int, elevated: Int, notified: [Date] = []) -> AppleBreathingData {
    AppleBreathingData(
      nights: (0..<count).map { AppleBreathingNight(date: now.addingTimeInterval(-Double($0 + 1) * 24 * 3600), elevated: $0 < elevated) },
      notifications: notified)
  }

  private func make(_ nights: [Night], apple: AppleBreathingData = .none) -> ApneaSignsReport {
    ApneaSigns.make(from: nights, apple: apple, now: now)
  }

  // MARK: - What the apps read

  /// Sleep stages are asked only for nights that count and have none; Apple's
  /// data once, for the window.
  @Test func withAppleWatchOnlyMissingStagesAreRead() async {
    let awake = [SleepStageSegment(stage: .awake, startOffset: 0, duration: 600)]
    let nights = [night(1), night(2, awake: awake), night(40), night(3, version: "old")]
    var asked: [Date] = []
    var appleFrom: Date?

    let report = await ApneaSigns.report(
      on: nights, usesAppleWatch: true, now: now,
      stages: { night in asked.append(night.start); return awake },
      apple: { from, _ in appleFrom = from; return apple(10, elevated: 6) })

    #expect(asked == [nights[0].start])
    #expect(appleFrom == ApneaSigns.windowStart(now: now))
    var expected = nights
    expected[0].sleepStages = awake
    #expect(report == make(expected, apple: apple(10, elevated: 6)))
  }

  @Test func withoutAppleWatchNothingIsRead() async {
    var read = false
    let report = await ApneaSigns.report(
      on: nights(5), usesAppleWatch: false, now: now,
      stages: { _ in read = true; return [] },
      apple: { _, _ in read = true; return .none })

    #expect(!read)
    #expect(report == make(nights(5)))
  }

  // MARK: - Missing data is never "no signs"

  @Test func nothingRecordedIsNotEnoughData() {
    let report = make([])
    #expect(report.outcome == .notEnoughData)
    #expect(report.signs.isEmpty && report.apple == nil)
  }

  @Test func tooFewNightsIsNotEnoughDataEvenWithManyPauses() {
    let report = make(nights(4, pauses: 80))
    #expect(report.outcome == .notEnoughData)
    #expect(report.coverage == BreathingCoverage(recorded: 4, heardWell: 4, required: 5))
  }

  @Test func nightsOutsideTheWindowOffOrFromAnotherFinderDontCount() {
    var off = night(1)
    off.breathing = nil
    let all = nights(4) + [night(31), night(-1), night(2, version: "0"), off]
    #expect(make(all).coverage.recorded == 4)
  }

  @Test func enoughNightsHeardTooLittleIsNotHeardWell() {
    let quiet = make((1...5).map { night(Double($0), heardHours: $0 <= 2 ? 4 : 0.5) })
    #expect(quiet.outcome == .notHeardWell)
    #expect(quiet.limitations.contains(.quietNights(3)))
  }

  // MARK: - The pause sign

  @Test func pausesOnHalfTheNightsAreASign() {
    let busy = (1...3).map { night(Double($0), pauses: 60) }
    let calm = (4...6).map { night(Double($0), pauses: 4) }
    let report = make(busy + calm)
    #expect(report.outcome == .signsFound)
    #expect(report.signs == [.breathingPauses(elevatedNights: 3, heardNights: 6, typicalPerHour: 8)])
  }

  @Test func pausesOnFewerThanHalfAreNoSign() {
    let report = make((1...2).map { night(Double($0), pauses: 60) } + (3...6).map { night(Double($0), pauses: 4) })
    #expect(report.outcome == .noSigns)
    #expect(report.signs.isEmpty)
  }

  @Test func oneNightIsNeverASign() {
    #expect(make(nights(1, pauses: 200)).signs.isEmpty)
  }

  @Test func timeAwakeIsLeftOut() {
    let awake = [SleepStageSegment(stage: .awake, startOffset: 0, duration: 2 * 3600)]
    let pauses = NightPauses(night(1, heardHours: 4, pauses: 40, awake: awake))
    #expect(pauses.heardTime == 2 * 3600)
    #expect(pauses.pauses == 20)
    #expect(pauses.perHour == 10 && pauses.elevated)
  }

  @Test func snoringAloneIsNeverASign() {
    let report = make((1...6).map { night(Double($0), snoring: true) })
    #expect(report.outcome == .noSigns)
    #expect(report.snoringNights == 6)
  }

  // MARK: - Apple's data

  @Test func appleElevatedOnHalfOfTenNightsIsASignWithoutPhoneNights() {
    let report = make([], apple: apple(10, elevated: 5))
    #expect(report.outcome == .signsFound)
    #expect(report.signs == [.appleBreathingDisturbances(elevatedNights: 5, nights: 10)])
  }

  @Test func fewerThanTenAppleNightsDecideNothing() {
    let report = make([], apple: apple(9, elevated: 9))
    #expect(report.outcome == .notEnoughData)
    #expect(report.apple == AppleBreathingCheck(nights: 9, elevatedNights: 9, notified: nil))
  }

  @Test func tenCalmAppleNightsAreNoSigns() {
    #expect(make([], apple: apple(12, elevated: 2)).outcome == .noSigns)
  }

  @Test func appleNotificationIsASignStraightAway() {
    let date = now.addingTimeInterval(-3 * 24 * 3600)
    let report = make([], apple: apple(0, elevated: 0, notified: [date, now.addingTimeInterval(-40 * 24 * 3600)]))
    #expect(report.signs == [.appleNotification(date)])
    #expect(report.outcome == .signsFound)
  }

  @Test func phoneSignComesFirst() {
    let report = make(nights(5, pauses: 60), apple: apple(10, elevated: 10))
    #expect(report.signs.count == 2)
    guard case .breathingPauses = report.signs.first else { Issue.record("phone sign not first"); return }
  }

  // MARK: - Limitations

  @Test func melodyPausesAndInterruptionsAreListed() {
    let melody = night(1, gaps: [RecordingGap(startOffset: 3600, duration: 60, kind: .melody)])
    let call = night(2, gaps: [RecordingGap(startOffset: 3600, duration: 60, kind: .interruption)])
    let report = make([melody, call] + (3...5).map { night(Double($0)) })
    #expect(report.limitations == [.melodyPauses(nights: 1), .interruptions(nights: 1)])
  }
}
