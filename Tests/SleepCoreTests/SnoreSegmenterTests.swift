import Foundation
import Testing
@testable import SleepCore

/// Made-up loudness with known snore times. It checks the arithmetic, not how
/// well real snoring is found.
struct SnoreSegmenterTests {
  /// Levels with a swell at each of `starts`, in a room at `floor`.
  private func levels(
    seconds: Double, starts: [Double], length: Double = 1.2, peak: Double = -35, floor: Double = -65) -> [Double]
  {
    (0..<Int((seconds / SnoreSegmenter.levelInterval).rounded())).map { index in
      let time = Double(index) * SnoreSegmenter.levelInterval
      let hum = floor + 0.8 * sin(Double(index) * 1.7)
      guard let start = starts.last(where: { $0 <= time }), time < start + length else { return hum }
      // Fast up, flat, fast down, with a flutter.
      let edge = min(time - start, start + length - time) / 0.15
      return max(hum, floor + (peak - floor) * min(1, edge) + 2 * sin(Double(index) * 2.1))
    }
  }

  private func expectStarts(_ measurement: ClipMeasurement, _ starts: [Double], sourceLocation: SourceLocation = #_sourceLocation) {
    #expect(measurement.snores.count == starts.count, sourceLocation: sourceLocation)
    for (snore, start) in zip(measurement.snores, starts) {
      #expect(abs(snore.start - start) <= 0.2, sourceLocation: sourceLocation)
    }
  }

  @Test func findsEachSnoreAndTheTimeBetweenStarts() {
    let starts = [1.0, 5, 9, 13, 17]
    let result = SnoreSegmenter.measure(levels: levels(seconds: 29, starts: starts), eventDuration: 19)

    #expect(result.quality == .good)
    #expect(abs(result.measuredDuration - 19) < 0.001)
    expectStarts(result, starts)
    #expect(result.intervals.count == 4)
    #expect(result.intervals.allSatisfy { abs($0 - 4) < 0.11 })
    #expect(result.snores.allSatisfy { abs($0.duration - 1.2) < 0.3 && abs($0.levelAboveFloor - 30) < 4 })
  }

  @Test(arguments: [-30.0, -45, -52])
  func loudnessDoesNotMoveTheSnores(_ peak: Double) {
    let starts = [1.0, 4, 8, 11]
    expectStarts(SnoreSegmenter.measure(levels: levels(seconds: 24, starts: starts, peak: peak), eventDuration: 14), starts)
  }

  /// 10 s closes an event; inside a clip it means nothing special.
  @Test(arguments: [9.0, 10, 11])
  func aPauseIsOnlyAnInterval(_ pause: Double) {
    let result = SnoreSegmenter.measure(
      levels: levels(seconds: 35, starts: [1, 4, 4 + pause, 7 + pause]), eventDuration: 9 + pause)

    #expect(result.quality == .good)
    #expect(result.intervals.count == 3)
    #expect(abs(result.intervals[1] - pause) < 0.11)
  }

  @Test func soundsAfterTheEventAreLeftOut() {
    let result = SnoreSegmenter.measure(levels: levels(seconds: 25, starts: [1, 5, 9, 18]), eventDuration: 12)
    expectStarts(result, [1, 5, 9])
  }

  @Test func aSnoreThatCrossesTheEventsEndKeepsItsLength() {
    let result = SnoreSegmenter.measure(levels: levels(seconds: 25, starts: [1, 5, 9]), eventDuration: 9.5)
    expectStarts(result, [1, 5, 9])
    #expect(abs((result.snores.last?.duration ?? 0) - 1.2) < 0.3)
  }

  /// When the sound is too long for one snore, the time across it is unknown.
  @Test func noIntervalCrossesALongSound() {
    var values = levels(seconds: 30, starts: [1, 4, 16, 19])
    for index in Int(7 / 0.05)..<Int(13 / 0.05) {
      values[index] = -35
    }
    let result = SnoreSegmenter.measure(levels: values, eventDuration: 21)
    expectStarts(result, [1, 4, 16, 19])
    #expect(result.intervals.count == 2)
    #expect(result.intervals.allSatisfy { abs($0 - 3) < 0.11 })
  }

  @Test func aSnoreAlreadyGoingAtTheStartIsLeftOut() {
    let result = SnoreSegmenter.measure(levels: levels(seconds: 22, starts: [-0.5, 4, 8]), eventDuration: 12)
    expectStarts(result, [4, 8])
    #expect(result.intervals.count == 1)
  }

  @Test func aClickIsNotASnore() {
    var values = levels(seconds: 22, starts: [1, 5, 9])
    values[Int(3 / 0.05)] = -38
    let result = SnoreSegmenter.measure(levels: values, eventDuration: 12)
    expectStarts(result, [1, 5, 9])
    #expect(result.intervals.count == 2)
  }

  @Test func aRoomWithoutContrastIsNoisy() {
    let result = SnoreSegmenter.measure(levels: levels(seconds: 25, starts: [1, 5, 9], peak: -47, floor: -50), eventDuration: 15)
    #expect(result.quality == .noisy)
    #expect(result.snores.isEmpty && result.intervals.isEmpty)
  }

  @Test func digitalSilenceIsNotAFloor() {
    var values = [Double](repeating: -160, count: 400)
    for index in 100..<120 {
      values[index] = -78
    }
    #expect(SnoreSegmenter.measure(levels: values, eventDuration: 10).quality == .noisy)
  }

  /// The clip can be shorter than its event: a melody closes it.
  @Test func aClipCutShortCountsOnlyWhatItHolds() {
    let short = SnoreSegmenter.measure(levels: levels(seconds: 2, starts: [0.5]), eventDuration: 300)
    #expect(short == ClipMeasurement(quality: .tooShort, measuredDuration: 2))

    let longer = SnoreSegmenter.measure(levels: levels(seconds: 12, starts: [1, 5, 9]), eventDuration: 300)
    #expect(abs(longer.measuredDuration - 12) < 0.001)
    expectStarts(longer, [1, 5, 9])
  }

  @Test func noLevelsIsUnreadable() {
    #expect(SnoreSegmenter.measure(levels: [], eventDuration: 20) == .unreadable)
  }

  /// Levels from a phone (imitated snoring, see the fixtures' README). Nobody
  /// labelled them, so this pins only what the segmenter is for: many short
  /// sounds where the classifier saw a few long bursts.
  @Test(arguments: ["sustained-snoring", "loud-onset"])
  func recordedLevelsSplitIntoSingleSounds(_ name: String) throws {
    let levels = try ReplayFixture.load(name).map { Double($0.input.db) }
    let result = SnoreSegmenter.measure(levels: levels, eventDuration: Double(levels.count) * SnoreSegmenter.levelInterval)

    #expect(result.quality == .good)
    #expect(result.snores.count > 60)
    let middle = try #require(result.intervals.sorted().dropFirst(result.intervals.count / 2).first)
    #expect((1.0...5).contains(middle))
  }

  @Test func storedFormRoundTrips() throws {
    let result = SnoreSegmenter.measure(levels: levels(seconds: 22, starts: [1, 5, 9]), eventDuration: 12)
    #expect(try JSONDecoder().decode(ClipMeasurement.self, from: JSONEncoder().encode(result)) == result)
  }
}
