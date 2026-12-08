public import Foundation

/// What the microphone could tell about a night's breathing: when breathing
/// was heard, and when its sound paused. Times are seconds from the night's
/// start. Sound only: airflow and oxygen aren't measured.
public struct NightBreathing: Codable, Sendable, Equatable {
  public struct Span: Codable, Sendable, Equatable {
    public let start: TimeInterval
    public let end: TimeInterval

    public init(start: TimeInterval, end: TimeInterval) {
      self.start = start
      self.end = end
    }

    public var duration: TimeInterval { end - start }
  }

  /// `BreathingPauseFinder.version` that made it.
  public let version: String
  /// When a breathing rhythm stood out from the room, pauses included. Time
  /// outside says nothing about breathing.
  public let heard: [Span]
  /// Quiet between two stretches of heard breathing.
  public let pauses: [Span]

  public init(version: String, heard: [Span], pauses: [Span]) {
    self.version = version
    self.heard = heard
    self.pauses = pauses
  }
}
