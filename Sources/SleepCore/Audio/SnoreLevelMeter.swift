import Foundation

/// Turns a clip's samples into the levels `SnoreSegmenter` reads: the energy
/// between 80 Hz and 1 kHz, where snoring is, one level per `levelInterval`.
/// Rumble from a fan or traffic and hiss stay out. Feed it buffers of any size.
public struct SnoreLevelMeter {
  public private(set) var levels: [Double] = []

  private let sampleRate: Double
  private var highPass: Biquad
  private var lowPass: Biquad
  private var energy = 0.0
  private var frames = 0
  private var levelStart = 0
  private var levelEnd: Int

  public init(sampleRate: Double) {
    self.sampleRate = sampleRate
    highPass = .highPass(80, sampleRate: sampleRate)
    lowPass = .lowPass(1000, sampleRate: sampleRate)
    levelEnd = Int(sampleRate * SnoreSegmenter.levelInterval)
  }

  /// An unfinished last level is left out.
  public mutating func add(_ samples: UnsafeBufferPointer<Float>) {
    for sample in samples {
      let filtered = lowPass.process(highPass.process(Double(sample)))
      energy += filtered * filtered
      frames += 1
      guard frames == levelEnd else { continue }
      levels.append(10 * log10(max(energy / Double(levelEnd - levelStart), 1e-16)))
      energy = 0
      levelStart = levelEnd
      // From the start, not by adding: 22.05 kHz has 1102.5 frames a level.
      levelEnd = Int(Double(levels.count + 1) * sampleRate * SnoreSegmenter.levelInterval)
    }
  }
}

/// A second-order Butterworth filter (the Audio EQ Cookbook's coefficients).
private struct Biquad {
  private let b0, b1, b2, a1, a2: Double
  private var z1 = 0.0
  private var z2 = 0.0

  static func lowPass(_ frequency: Double, sampleRate: Double) -> Biquad {
    let w = 2 * Double.pi * frequency / sampleRate
    let edge = (1 - cos(w)) / 2
    return Biquad(b0: edge, b1: 2 * edge, b2: edge, w: w)
  }

  static func highPass(_ frequency: Double, sampleRate: Double) -> Biquad {
    let w = 2 * Double.pi * frequency / sampleRate
    let edge = (1 + cos(w)) / 2
    return Biquad(b0: edge, b1: -2 * edge, b2: edge, w: w)
  }

  private init(b0: Double, b1: Double, b2: Double, w: Double) {
    let alpha = sin(w) / 2.0.squareRoot()
    let a0 = 1 + alpha
    self.b0 = b0 / a0
    self.b1 = b1 / a0
    self.b2 = b2 / a0
    a1 = -2 * cos(w) / a0
    a2 = (1 - alpha) / a0
  }

  mutating func process(_ x: Double) -> Double {
    let y = b0 * x + z1
    z1 = b1 * x - a1 * y + z2
    z2 = b2 * x - a2 * y
    return y
  }
}
