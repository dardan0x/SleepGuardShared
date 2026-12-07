public import Foundation

/// Finds single snores in a clip's loudness.
///
/// The stored `SnoreBurst`s can't: the classifier answers every 1.5 s about a
/// 3 s window, so a burst holds many snores. Loudness moves with each one.
///
/// The thresholds are engineering choices tried on recorded levels, not
/// clinical ones.
public enum SnoreSegmenter {
  /// Stored with each measurement. Raise it when the same clip would measure
  /// differently.
  public static let version = "1"

  /// Seconds between levels.
  public static let levelInterval: TimeInterval = 0.05

  /// Frames averaged around each level (0.25 s), so a snore's flutter doesn't
  /// split it.
  static let smoothingRadius = 2
  /// Digital silence would put the floor at -160 and make any hiss a snore.
  static let lowestFloor = -80.0
  /// A snore starts this far over the floor, or at half the clip's contrast
  /// if that is more (a breath between loud snores stays below it), and ends
  /// lower, so a dip doesn't split it.
  static let minimumRise = 6.0
  static let startShare = 0.5
  static let minimumFall = 3.0
  static let endShare = 0.35
  static let snoreDuration: ClosedRange<TimeInterval> = 0.3...4
  static let minimumMeasuredDuration: TimeInterval = 5

  /// - Parameters:
  ///   - levels: the whole clip's RMS levels in dBFS, one per `levelInterval`.
  ///   - eventDuration: the event's length. The clip runs about 10 s longer;
  ///     that end only helps to find the noise floor.
  public static func measure(levels: [Double], eventDuration: TimeInterval) -> ClipMeasurement {
    guard !levels.isEmpty else { return .unreadable }
    let eventCount = min(levels.count, max(0, Int((eventDuration / levelInterval).rounded())))
    let measured = Double(eventCount) * levelInterval
    guard measured >= minimumMeasuredDuration else { return ClipMeasurement(quality: .tooShort, measuredDuration: measured) }

    let smooth = smoothed(levels)
    let floor = max(lowestFloor, percentile(0.1, of: smooth))
    let contrast = percentile(0.95, of: Array(smooth[..<eventCount])) - floor
    guard contrast >= minimumRise else { return ClipMeasurement(quality: .noisy, measuredDuration: measured) }

    let sounds = sounds(
      in: smooth, startingBefore: eventCount,
      rise: floor + max(minimumRise, contrast * startShare), fall: floor + max(minimumFall, contrast * endShare))
    var snores: [SnoreSound] = []
    var intervals: [TimeInterval] = []
    var previousStart: TimeInterval?
    for sound in sounds {
      let start = Double(sound.lowerBound) * levelInterval
      let duration = Double(sound.count) * levelInterval
      // A blip is ignored.
      if duration < snoreDuration.lowerBound { continue }
      // Already going when the clip starts, or too long for one snore: when a
      // snore began is unknown, so no interval crosses it.
      guard sound.lowerBound > 0, duration <= snoreDuration.upperBound else {
        previousStart = nil
        continue
      }
      let loudest = smooth[sound].max() ?? floor
      snores.append(SnoreSound(start: start, duration: duration, levelAboveFloor: loudest - floor))
      if let previousStart { intervals.append(start - previousStart) }
      previousStart = start
    }
    return ClipMeasurement(quality: .good, measuredDuration: measured, snores: snores, intervals: intervals)
  }

  /// Stretches that reach `rise` and last until the level is under `fall`.
  /// One that starts before `limit` is followed to its end.
  private static func sounds(in levels: [Double], startingBefore limit: Int, rise: Double, fall: Double) -> [Range<Int>] {
    var sounds: [Range<Int>] = []
    var start: Int?
    for (index, level) in levels.enumerated() {
      if let open = start {
        if level < fall {
          sounds.append(open..<index)
          start = nil
        }
      } else if index >= limit {
        break
      } else if level >= rise {
        start = index
      }
    }
    if let start { sounds.append(start..<levels.count) }
    return sounds
  }

  /// The average energy around each level, in dB.
  private static func smoothed(_ levels: [Double]) -> [Double] {
    let energies = levels.map { pow(10, $0 / 10) }
    return energies.indices.map { index in
      let window = energies[max(0, index - smoothingRadius)...min(energies.count - 1, index + smoothingRadius)]
      return 10 * log10(max(window.reduce(0, +) / Double(window.count), 1e-16))
    }
  }

  private static func percentile(_ share: Double, of values: [Double]) -> Double {
    values.sorted()[Int(Double(values.count - 1) * share)]
  }
}
