import Foundation

/// The level of a buffer between 1 and 4 kHz, where breathing stood out best
/// from the room in sleep-lab recordings. Feed it every buffer in order.
public struct BreathingLevelMeter: Sendable {
  private var highPass: Biquad
  private var lowPass: Biquad

  public init(sampleRate: Double) {
    highPass = .highPass(1000, sampleRate: sampleRate)
    lowPass = .lowPass(4000, sampleRate: sampleRate)
  }

  /// RMS in dBFS; -160 for silence or an empty buffer.
  public mutating func level(of samples: UnsafeBufferPointer<Float>) -> Double {
    var energy = 0.0
    for sample in samples {
      let filtered = lowPass.process(highPass.process(Double(sample)))
      energy += filtered * filtered
    }
    return 10 * log10(max(energy / Double(max(1, samples.count)), 1e-16))
  }
}
