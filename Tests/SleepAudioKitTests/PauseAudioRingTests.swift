import Foundation
import Testing
@testable import SleepAudioKit

struct PauseAudioRingTests {
  private let start = Date(timeIntervalSinceReferenceDate: 1000)

  /// Appends `seconds` of audio at `inputRate` in 0.1 s buffers, each filled
  /// with the second it falls in (0, 1, 2, …), ending at `start + seconds`.
  private func ring(inputRate: Double = 48000, seconds: Int, capacity: TimeInterval = 90) -> PauseAudioRing {
    var ring = PauseAudioRing(inputRate: inputRate, seconds: capacity)
    let frames = Int(inputRate / 10)
    for tenth in 0..<(seconds * 10) {
      let value = Float(tenth / 10)
      let buffer = [Float](repeating: value, count: frames)
      buffer.withUnsafeBufferPointer {
        ring.append($0, endingAt: start.addingTimeInterval(Double(tenth + 1) / 10))
      }
    }
    return ring
  }

  @Test(arguments: [(48000.0, 16000.0), (44100.0, 22050.0), (16000.0, 16000.0)])
  func audioIsKeptAtAbout16kHz(input: Double, stored: Double) {
    #expect(PauseAudioRing(inputRate: input).sampleRate == stored)
  }

  @Test func aSliceHoldsTheAudioOfThoseSeconds() throws {
    let ring = ring(seconds: 10)
    let audio = try #require(ring.audio(from: start.addingTimeInterval(3), to: start.addingTimeInterval(5)))
    #expect(audio.count == 32000)
    #expect(audio.first == 3)
    #expect(audio.last == 4)
  }

  @Test func audioNotYetRecordedIsRefused() {
    let ring = ring(seconds: 10)
    #expect(ring.audio(from: start.addingTimeInterval(8), to: start.addingTimeInterval(11)) == nil)
  }

  @Test func audioOlderThanTheRingIsRefused() {
    let ring = ring(seconds: 20, capacity: 10)
    #expect(ring.audio(from: start.addingTimeInterval(5), to: start.addingTimeInterval(15)) == nil)
    #expect(ring.audio(from: start.addingTimeInterval(11), to: start.addingTimeInterval(15))?.first == 11)
  }

  @Test func anEmptyRingHoldsNothing() {
    let ring = PauseAudioRing(inputRate: 48000)
    #expect(ring.audio(from: start, to: start.addingTimeInterval(1)) == nil)
  }
}
