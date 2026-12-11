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
  /// Recordings of a few pauses, kept only for a night at the sign level
  /// (`PauseClips`). `nil` for nights without them and nights stored before.
  public var clips: [PauseClip]?

  public init(version: String, heard: [Span], pauses: [Span], clips: [PauseClip]? = nil) {
    self.version = version
    self.heard = heard
    self.pauses = pauses
    self.clips = clips
  }
}

/// A recording of one breathing pause: a little breathing before it, the
/// quiet, and the breathing that came back. In the clips folder.
public struct PauseClip: Codable, Sendable, Equatable {
  /// The pause, in seconds from the night's start.
  public let pause: NightBreathing.Span
  public let fileName: String

  public init(pause: NightBreathing.Span, fileName: String) {
    self.pause = pause
    self.fileName = fileName
  }
}
