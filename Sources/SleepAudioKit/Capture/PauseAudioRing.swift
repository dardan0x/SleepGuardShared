import Foundation

/// The last minute and a half of the microphone, mono, at about 16 kHz, so a
/// breathing pause can be saved once it is confirmed (it is only known at its
/// end). Kept only while breathing is measured; a new one at every engine
/// start, so a clip never spans a melody, a call or a route change.
struct PauseAudioRing: Sendable {
  static let seconds: TimeInterval = 90

  /// Samples per second stored.
  let sampleRate: Double
  /// Input samples averaged into one stored sample.
  private let factor: Int
  private var samples: [Float]
  /// Stored samples ever written; the next goes at `written % samples.count`.
  private var written = 0
  private var sum: Float = 0
  private var summed = 0
  /// When the last buffer ended.
  private var lastTime: Date?

  init(inputRate: Double, seconds: TimeInterval = Self.seconds) {
    factor = max(1, Int(inputRate / 16000))
    sampleRate = inputRate / Double(factor)
    samples = [Float](repeating: 0, count: max(1, Int(sampleRate * seconds)))
  }

  /// Adds a buffer that ended at `time`.
  mutating func append(_ channel: UnsafeBufferPointer<Float>, endingAt time: Date) {
    for sample in channel {
      sum += sample
      summed += 1
      guard summed == factor else { continue }
      samples[written % samples.count] = sum / Float(factor)
      written += 1
      sum = 0
      summed = 0
    }
    lastTime = time
  }

  /// The audio from `start` to `end`, or `nil` when the ring doesn't hold all
  /// of it (too old, from before this engine start, or not recorded yet).
  func audio(from start: Date, to end: Date) -> [Float]? {
    guard let lastTime, start < end, end <= lastTime else { return nil }
    let held = min(written, samples.count)
    let first = written - Int((lastTime.timeIntervalSince(start) * sampleRate).rounded())
    let last = written - Int((lastTime.timeIntervalSince(end) * sampleRate).rounded())
    guard first >= written - held, first < last else { return nil }
    return (first..<last).map { samples[$0 % samples.count] }
  }
}
