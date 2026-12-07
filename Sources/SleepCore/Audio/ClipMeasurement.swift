public import Foundation

/// One sound that rises and falls like a snore, found in a clip's loudness.
public struct SnoreSound: Codable, Equatable, Sendable {
  /// Seconds from the clip's start.
  public let start: TimeInterval
  public let duration: TimeInterval
  /// Loudest level over the clip's own noise floor, dB. Not comparable with
  /// another phone position, so never shown as a loudness.
  public let levelAboveFloor: Double

  public init(start: TimeInterval, duration: TimeInterval, levelAboveFloor: Double) {
    self.start = start
    self.duration = duration
    self.levelAboveFloor = levelAboveFloor
  }
}

/// What `SnoreSegmenter` found in one event's clip. Kept after the clip is
/// deleted.
public struct ClipMeasurement: Codable, Equatable, Sendable {
  /// Whether the clip can say something about rhythm.
  public enum Quality: String, Codable, Sendable {
    case good
    /// The sounds barely stand out from the room.
    case noisy
    case tooShort
    case unreadable
  }

  public let quality: Quality
  /// The part of the event the clip holds; its silent end isn't counted.
  public let measuredDuration: TimeInterval
  /// In time order; empty unless `quality` is `good`.
  public let snores: [SnoreSound]
  /// Start to start, between snores with nothing unclear in between. Never
  /// reaches outside the clip. Time between sounds, not a breathing pause.
  public let intervals: [TimeInterval]

  public init(quality: Quality, measuredDuration: TimeInterval, snores: [SnoreSound] = [], intervals: [TimeInterval] = []) {
    self.quality = quality
    self.measuredDuration = measuredDuration
    self.snores = snores
    self.intervals = intervals
  }

  public static let unreadable = ClipMeasurement(quality: .unreadable, measuredDuration: 0)
}
