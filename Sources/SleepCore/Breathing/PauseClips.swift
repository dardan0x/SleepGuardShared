public import Foundation

/// Which recordings of breathing pauses are kept (ADR 0013, F30).
///
/// During a night the clip of each pause is written to a pending folder, at
/// most `pendingPerNight`. When the night stops they are kept only if the
/// night reached the sign level, and then only the `keptPerNight` longest.
/// Kept clips go when the report says there are no signs and when their night
/// leaves the window. Nothing here touches snoring clips.
public enum PauseClips {
  public static let pendingPerNight = 10
  public static let keptPerNight = 5
  /// Breathing recorded before a pause and after it, so the quiet is heard
  /// between breaths.
  public static let before: TimeInterval = 8
  public static let after: TimeInterval = 5

  /// Pause clips are named `pause-<id>.<extension>` in the clips folder, so
  /// they are told apart from snoring clips.
  public static let filePrefix = "pause-"

  public static func fileName(id: UUID, extension ext: String = "m4a") -> String {
    "\(filePrefix)\(id.uuidString).\(ext)"
  }

  /// Pause clips in the folder that no night (nor the night in progress)
  /// refers to: left by a night that ended badly.
  public static func unreferenced(in fileNames: [String], nights: [Night]) -> [String] {
    let referenced = Set(nights.flatMap { $0.breathing?.clips ?? [] }.map(\.fileName))
    return fileNames.filter { $0.hasPrefix(filePrefix) && !referenced.contains($0) }
  }

  /// The stretch of the night a pause's clip covers.
  public static func span(of pause: NightBreathing.Span) -> NightBreathing.Span {
    NightBreathing.Span(start: max(0, pause.start - before), end: pause.end + after)
  }

  /// Adds `clip` to a night's pending clips. Once there are `limit`, it
  /// replaces the shortest pause if it is longer, and the clip left out is
  /// returned so its file can be deleted.
  public static func adding(
    _ clip: PauseClip, to pending: [PauseClip], limit: Int = pendingPerNight) -> (pending: [PauseClip], dropped: PauseClip?)
  {
    guard pending.count >= limit else { return (pending + [clip], nil) }
    guard let shortest = pending.indices.min(by: { pending[$0].pause.duration < pending[$1].pause.duration }),
          pending[shortest].pause.duration < clip.pause.duration
    else { return (pending, clip) }
    var kept = pending
    let dropped = kept.remove(at: shortest)
    kept.append(clip)
    return (kept, dropped)
  }

  /// The clips a night keeps when it stops: none unless it reached the sign
  /// level, else the `limit` longest pauses, in night order.
  public static func kept(_ pending: [PauseClip], of night: Night, limit: Int = keptPerNight) -> [PauseClip] {
    guard NightPauses(night).elevated else { return [] }
    return Array(pending.sorted { $0.pause.duration > $1.pause.duration }.prefix(limit))
      .sorted { $0.pause.start < $1.pause.start }
  }

  /// The kept clips to delete: all of them when the report found no signs,
  /// otherwise those of nights that left the window.
  public static func expired(in nights: [Night], outcome: ApneaSignsOutcome?, now: Date) -> [String] {
    let windowStart = ApneaSigns.windowStart(now: now)
    return nights
      .filter { outcome == .noSigns || $0.start < windowStart }
      .flatMap { $0.breathing?.clips ?? [] }
      .map(\.fileName)
  }
}
