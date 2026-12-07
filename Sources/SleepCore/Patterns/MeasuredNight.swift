public import Foundation

/// A night with what was measured in its clips, by event: what the Snoring
/// Patterns report reads. Measurements from another `SnoreSegmenter.version`
/// are left out, so two versions never mix.
public struct MeasuredNight: Equatable, Sendable {
  public let night: Night
  public let measurements: [UUID: ClipMeasurement]

  public init(night: Night, measurements: [UUID: ClipMeasurement] = [:]) {
    self.night = night
    self.measurements = measurements
  }
}

/// A stored clip that has no current measurement.
public struct ClipToMeasure: Equatable, Sendable {
  public let eventID: UUID
  public let fileName: String
  public let eventDuration: TimeInterval

  public init(eventID: UUID, fileName: String, eventDuration: TimeInterval) {
    self.eventID = eventID
    self.fileName = fileName
    self.eventDuration = eventDuration
  }
}
