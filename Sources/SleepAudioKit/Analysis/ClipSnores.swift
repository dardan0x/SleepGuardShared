#if os(iOS)
import AVFoundation
public import Foundation
public import SleepCore

/// The snores in an event's clip: reads the file and lets SleepCore's
/// `SnoreSegmenter` find them. Reads off the caller's actor.
public struct ClipSnores: Sendable {
  public init() {}

  /// The file at `url`, of an event `eventDuration` long. `nil` when the task
  /// was cancelled: half a clip must not be stored as its measurement.
  @concurrent
  public func measure(_ url: URL, eventDuration: TimeInterval) async -> ClipMeasurement? {
    guard let file = try? AVAudioFile(forReading: url),
          let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 8192)
    else { return .unreadable }
    var meter = SnoreLevelMeter(sampleRate: file.processingFormat.sampleRate)
    while file.framePosition < file.length {
      guard !Task.isCancelled else { return nil }
      guard (try? file.read(into: buffer)) != nil, let channel = buffer.floatChannelData?[0] else { return .unreadable }
      if buffer.frameLength == 0 { break }
      meter.add(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
    }
    return SnoreSegmenter.measure(levels: meter.levels, eventDuration: eventDuration)
  }
}
#endif
