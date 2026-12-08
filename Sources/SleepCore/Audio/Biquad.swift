import Foundation

/// A second-order Butterworth filter (the Audio EQ Cookbook's coefficients).
struct Biquad: Sendable {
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
