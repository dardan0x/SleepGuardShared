import Foundation
import Testing
@testable import SleepCore

struct SnoreLevelMeterTests {
  private func levels(hz: Double, rate: Double = 22050, seconds: Double = 2, buffer: Int = 4096) -> [Double] {
    let samples = (0..<Int(rate * seconds)).map { Float(0.5 * sin(2 * .pi * hz * Double($0) / rate)) }
    var meter = SnoreLevelMeter(sampleRate: rate)
    samples.withUnsafeBufferPointer { all in
      for start in stride(from: 0, to: all.count, by: buffer) {
        meter.add(UnsafeBufferPointer(rebasing: all[start..<min(start + buffer, all.count)]))
      }
    }
    return meter.levels
  }

  @Test func snoringFrequenciesPassAndOthersDrop() throws {
    let snore = try #require(levels(hz: 250).last)
    #expect(abs(snore - -9.03) < 0.5) // a 0.5 sine's RMS
    #expect(try #require(levels(hz: 25).last) < snore - 18)
    #expect(try #require(levels(hz: 5000).last) < snore - 25)
  }

  /// A level is 1102.5 frames here; over ten minutes it mustn't drift.
  @Test func levelsKeepTimeAtAnyRate() {
    #expect(levels(hz: 200, rate: 22050, seconds: 600).count == 12000)
    #expect(levels(hz: 200, rate: 48000, seconds: 2).count == 40)
  }

  @Test func bufferSizeDoesNotMatter() {
    #expect(levels(hz: 200, buffer: 1000) == levels(hz: 200, buffer: 8192))
  }
}
