public import Foundation
public import SleepCore
public import SwiftData

/// Clip measurements in the store (Snoring Patterns). They stay on the event
/// when its clip is deleted, and go with the night.
public extension SleepStore {
  /// Snoring clips from `since` on without a measurement by this
  /// `SnoreSegmenter.version`, newest first.
  static func clipsToMeasure(since: Date, in context: ModelContext) throws -> [ClipToMeasure] {
    let version = SnoreSegmenter.version
    let snoring = SoundCategory.snoring.rawValue
    let events = try context.fetch(FetchDescriptor<NightEventRecord>(
      predicate: #Predicate {
        $0.start >= since && $0.clipFileName != nil && $0.clipMeasurementVersion != version && $0.categoryRawValue == snoring
      },
      sortBy: [SortDescriptor(\.start, order: .reverse)]))
    return events.compactMap { event in
      event.clipFileName.map { ClipToMeasure(eventID: event.id, fileName: $0, eventDuration: event.duration) }
    }
  }

  /// Stores measurements by event id. An unreadable clip isn't stored, so the
  /// next run tries it again; an event that is gone is skipped. The caller saves.
  static func store(_ measurements: [UUID: ClipMeasurement], in context: ModelContext) throws {
    let ids = Array(measurements.keys)
    for event in try context.fetch(FetchDescriptor<NightEventRecord>(predicate: #Predicate { ids.contains($0.id) })) {
      guard let measurement = measurements[event.id], measurement.quality != .unreadable else { continue }
      event.clipMeasurementData = try JSONEncoder().encode(measurement)
      event.clipMeasurementVersion = SnoreSegmenter.version
    }
  }

  /// Nights that started from `since` on, oldest first. Reads their events.
  static func measuredNights(since: Date, in context: ModelContext) throws -> [MeasuredNight] {
    try context.fetch(FetchDescriptor<NightRecord>(predicate: #Predicate { $0.start >= since }, sortBy: [SortDescriptor(\.start)]))
      .map { record in
        MeasuredNight(
          night: record.night,
          measurements: Dictionary(
            record.events.compactMap { event in event.clipMeasurement.map { (event.id, $0) } },
            uniquingKeysWith: { first, _ in first }))
      }
  }

  /// Forgets every measurement (the person turned the report off). The
  /// caller saves.
  static func removeMeasurements(in context: ModelContext) throws {
    for event in try context.fetch(FetchDescriptor<NightEventRecord>(predicate: #Predicate { $0.clipMeasurementVersion != "" })) {
      event.clipMeasurementData = nil
      event.clipMeasurementVersion = ""
    }
  }
}

extension NightEventRecord {
  /// `nil` when there is none, or another version made it.
  var clipMeasurement: ClipMeasurement? {
    guard clipMeasurementVersion == SnoreSegmenter.version else { return nil }
    return clipMeasurementData.flatMap { try? JSONDecoder().decode(ClipMeasurement.self, from: $0) }
  }
}
