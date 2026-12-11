import Foundation
import Testing
@testable import SleepCore

/// Made-up levels with known breaths. They check the rules, not how well real
/// breathing is heard.
struct BreathingPauseFinderTests {
  private static let interval = 0.05

  /// A breath (1.5 s) at each of `breaths`, in a room at -75 dB, `seconds`
  /// long. Nothing is added during `missing`.
  private func result(
    seconds: Double = 400, breaths: [Double], rise: Double = 20, loud: [Double: Double] = [:],
    missing: Range<Double>? = nil) -> NightBreathing
  {
    var finder = BreathingPauseFinder()
    for index in 0..<Int(seconds / Self.interval) {
      let time = Double(index) * Self.interval
      if let missing, missing.contains(time) { continue }
      let hum = -75 + 0.8 * sin(Double(index) * 1.7)
      let breath = breaths.last { $0 <= time }.flatMap { time < $0 + 1.5 ? $0 : nil }
      finder.add(level: breath.map { hum + (loud[$0] ?? rise) } ?? hum, at: time)
    }
    return finder.result
  }

  /// Every 4 s in `range`.
  private func rhythm(_ range: Range<Double>) -> [Double] {
    Array(stride(from: range.lowerBound, to: range.upperBound, by: 4))
  }

  @Test func quietBetweenBreathsIsAPause() throws {
    let result = result(breaths: rhythm(20..<200) + rhythm(225..<380))
    let pause = try #require(result.pauses.first)
    #expect(result.pauses.count == 1)
    #expect(abs(pause.start - 197.5) < 0.6)
    #expect(abs(pause.end - 225) < 0.6)
    #expect(result.heard.contains { $0.start <= pause.start && $0.end >= pause.end })
    #expect(result.version == BreathingPauseFinder.version)
  }

  @Test func steadyBreathingHasNoPause() {
    let result = result(breaths: rhythm(20..<380))
    #expect(result.pauses.isEmpty)
    #expect(result.heard.map(\.duration).reduce(0, +) > 300)
  }

  @Test func silenceIsNeitherHeardNorAPause() {
    let result = result(breaths: [])
    #expect(result.heard.isEmpty)
    #expect(result.pauses.isEmpty)
  }

  /// Breathing that fades away may go on unheard.
  @Test func quietThatNothingEndsIsNotAPause() {
    let result = result(breaths: rhythm(20..<200))
    #expect(result.pauses.isEmpty)
    #expect(result.heard.allSatisfy { $0.end < 200 })
  }

  @Test func oneSoundAfterSilenceIsNotAPause() {
    #expect(result(breaths: [100, 130, 160, 190]).pauses.isEmpty)
  }

  @Test func aFaintReturnIsNotAPause() {
    #expect(result(breaths: rhythm(20..<200) + rhythm(225..<380), rise: 20, loud: [225: 10]).pauses.isEmpty)
  }

  @Test(arguments: [(6.0, 0), (30, 1), (55, 1), (75, 0), (140, 0)])
  func aPauseLastsTenSecondsToAMinute(_ quiet: Double, _ expected: Int) {
    let breaths = rhythm(20..<200)
    let end = (breaths.last ?? 0) + 1.5 + quiet
    #expect(result(seconds: 500, breaths: breaths + rhythm(end..<480)).pauses.count == expected)
  }

  /// A melody or a call: what happened meanwhile is unknown.
  @Test func aBreakInTheLevelsIsNeverAPause() {
    let result = result(breaths: rhythm(20..<200) + rhythm(225..<380), missing: 205..<215)
    #expect(result.pauses.isEmpty)
    #expect(result.heard.allSatisfy { $0.end <= 205 || $0.start >= 215 })
  }

  /// Tap buffers come at about 47 a second on one phone, 10 on another.
  @Test func anotherLevelRateFindsTheSamePause() {
    var finder = BreathingPauseFinder()
    let breaths = rhythm(20..<200) + rhythm(225..<380)
    for time in stride(from: 0.0, to: 400, by: 0.1) {
      let isBreath = breaths.contains { $0 <= time && time < $0 + 1.5 }
      finder.add(level: isBreath ? -55 : -75, at: time)
    }
    #expect(finder.result.pauses.count == 1)
  }

  @Test func theMeterPassesBreathingAndDropsRumbleAndHiss() {
    func level(_ hz: Double) -> Double {
      var meter = BreathingLevelMeter(sampleRate: 48000)
      let samples = (0..<48000).map { Float(0.5 * sin(2 * .pi * hz * Double($0) / 48000)) }
      return samples.withUnsafeBufferPointer { meter.level(of: $0) }
    }
    #expect(abs(level(2000) - -9.03) < 1)
    #expect(level(100) < -40)
    #expect(level(16000) < level(2000) - 20)
  }
}
