#if os(iOS)
import AVFoundation
import Foundation
import SleepCore
import Testing
@testable import SleepAudioKit

/// Made-up sounds with known times, through the real file formats. They check
/// the reading, not how well real snoring is found (`SnoreAccuracyTests`).
struct ClipSnoresTests {
  private func temporary(_ type: String) -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).\(type)")
  }

  /// A 48 kHz clip as the microphone writes it: a fluttering rumble at each of
  /// `starts`, over noise and a 40 Hz hum.
  private func clip(seconds: Double, starts: [Double], length: Double = 1.2, pitch: Double = 90, noise: Double = 0.002) throws -> URL {
    let rate = 48000.0
    let format = try #require(AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1))
    let frames = AVAudioFrameCount(seconds * rate)
    let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
    buffer.frameLength = frames
    let samples = try #require(buffer.floatChannelData?[0])
    var random: UInt32 = 0x5EED
    for index in 0..<Int(frames) {
      let time = Double(index) / rate
      random = random &* 1_664_525 &+ 1_013_904_223
      var value = noise * (Double(random >> 8) / Double(1 << 24) * 2 - 1) + 0.01 * sin(2 * .pi * 40 * time)
      if let start = starts.last(where: { $0 <= time }), time < start + length {
        let shape = sin(.pi * (time - start) / length).squareRoot()
        let flutter = 0.75 + 0.25 * sin(2 * .pi * 25 * time)
        let rumble = (1...6).reduce(0.0) { $0 + sin(2 * .pi * pitch * Double($1) * time) / Double($1) }
        value += 0.08 * shape * flutter * rumble
      }
      samples[index] = Float(value)
    }
    let url = temporary("caf")
    try AVAudioFile(forWriting: url, settings: format.settings).write(from: buffer)
    return url
  }

  private func expect(_ measurement: ClipMeasurement?, startsAt starts: [Double], sourceLocation: SourceLocation = #_sourceLocation) {
    #expect(measurement?.quality == .good, sourceLocation: sourceLocation)
    let found = measurement?.snores.map(\.start) ?? []
    #expect(found.count == starts.count, "\(found)", sourceLocation: sourceLocation)
    #expect(zip(found, starts).allSatisfy { abs($0 - $1) < 0.3 }, "\(found)", sourceLocation: sourceLocation)
  }

  /// The stored clip is 12 kbps HE-AAC; it has to say the same as the original.
  @Test(arguments: [70.0, 110, 160])
  func compressionKeepsTheSnoresInPlace(_ pitch: Double) async throws {
    let starts = [1.0, 4.5, 8.2, 12, 15.4]
    let raw = try clip(seconds: 28, starts: starts, pitch: pitch)
    let compressed = temporary("m4a")
    defer { [raw, compressed].forEach { try? FileManager.default.removeItem(at: $0) } }
    #expect(await ClipCompressor.compress(from: raw, to: compressed))

    await expect(ClipSnores().measure(raw, eventDuration: 18), startsAt: starts)
    await expect(ClipSnores().measure(compressed, eventDuration: 18), startsAt: starts)
  }

  @Test func snoresUnderTheNoiseAreNotGuessed() async throws {
    let url = try clip(seconds: 28, starts: [1, 5, 9, 13], noise: 0.9)
    defer { try? FileManager.default.removeItem(at: url) }
    #expect(await ClipSnores().measure(url, eventDuration: 18)?.quality == .noisy)
  }

  @Test func aMissingOrBrokenFileIsUnreadable() async throws {
    #expect(await ClipSnores().measure(URL(fileURLWithPath: "/nope.m4a"), eventDuration: 20) == .unreadable)
    let broken = temporary("m4a")
    defer { try? FileManager.default.removeItem(at: broken) }
    try Data("not audio".utf8).write(to: broken)
    #expect(await ClipSnores().measure(broken, eventDuration: 20) == .unreadable)
  }

  @Test func aCancelledReadGivesNothing() async throws {
    let url = try clip(seconds: 12, starts: [1, 5])
    defer { try? FileManager.default.removeItem(at: url) }
    let task = Task {
      withUnsafeCurrentTask { $0?.cancel() }
      return await ClipSnores().measure(url, eventDuration: 10)
    }
    #expect(await task.value == nil)
  }
}
#endif
