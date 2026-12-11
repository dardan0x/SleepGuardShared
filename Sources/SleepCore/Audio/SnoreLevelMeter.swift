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
