public import Foundation

/// Finds pauses in the sound of breathing, one level at a time, while a night
/// records.
///
/// A pause is breathing heard in a rhythm, then quiet, then a clear sound
/// again. Quiet alone is never one: it may only mean that nothing was heard.
/// A break in the levels (a melody, a call) starts over, so no pause spans it.
///
/// Every threshold is an engineering choice, not a clinical one. They were
/// tuned on 16 patients of the PSG-Audio sleep-lab recordings. Pauses end at
/// 60 s: scored apneas that long are rare (under 2% in three datasets), and
/// longer quiet was mostly not one (F29, 2026-12-10).
public struct BreathingPauseFinder: Sendable {
  /// Raise it when the same night would give another result.
  public static let version = "2"

  struct Settings: Sendable {
    /// The room's level is a low percentile of this much recent sound.
    var floorWindow: TimeInterval = 300
    var floorShare = 0.1
    /// A breath starts this far over the room, in dB, and ends lower.
    var rise = 7.0
    var fall = 4.2
    var breath: ClosedRange<TimeInterval> = 0.5...5
    /// Breaths in a rhythm are at most this far apart, start to start.
    var longestInterval: TimeInterval = 8
    var breathsBefore = 3
    var pause: ClosedRange<TimeInterval> = 10...60
    /// The sound that ends a pause is at least this far over the room.
    var returnRise = 15.0
  }

  /// Levels are averaged over this long.
  static let step: TimeInterval = 0.25
  /// Levels further apart than this are a break.
  static let longestGap: TimeInterval = 1

  private struct Sound {
    let start: TimeInterval
    var end: TimeInterval
    var rise: Double
  }

  private let settings: Settings
  private var energy = 0.0
  private var count = 0
  private var stepStart: TimeInterval?
  private var lastTime: TimeInterval?
  private var recent: [Double] = []
  private var floor: Double?
  private var stepsSinceFloor = 0

  private var open: Sound?
  /// The current run of breaths.
  private var run: [Sound] = []
  private var heard: [NightBreathing.Span] = []
  private var pauses: [NightBreathing.Span] = []

  public init() {
    self.init(settings: Settings())
  }

  init(settings: Settings) {
    self.settings = settings
  }

  public var result: NightBreathing {
    NightBreathing(version: Self.version, heard: heard, pauses: pauses)
  }

  /// `level`: `BreathingLevelMeter`'s, in dB. `time`: seconds from the
  /// night's start, never going back.
  public mutating func add(level: Double, at time: TimeInterval) {
    if let lastTime, time - lastTime > Self.longestGap { startOver() }
    lastTime = time
    let start = stepStart ?? time
    if time - start >= Self.step, count > 0 {
      finishStep(10 * log10(max(energy / Double(count), 1e-16)), at: start)
      energy = 0
      count = 0
      stepStart = time
    } else {
      stepStart = start
    }
    energy += pow(10, level / 10)
    count += 1
  }

  private mutating func startOver() {
    energy = 0
    count = 0
    stepStart = nil
    recent = []
    floor = nil
    stepsSinceFloor = 0
    open = nil
    run = []
  }

  private mutating func finishStep(_ level: Double, at time: TimeInterval) {
    let window = Int(settings.floorWindow / Self.step)
    recent.append(level)
    if recent.count > window { recent.removeFirst(recent.count - window) }
    stepsSinceFloor += 1
    // The room changes slowly: once every 5 s is enough.
    if stepsSinceFloor >= 20 {
      stepsSinceFloor = 0
      floor = recent.sorted()[Int(Double(recent.count - 1) * settings.floorShare)]
    }
    guard let floor else { return }
    let rise = level - floor
    if var sound = open {
      sound.end = time
      sound.rise = max(sound.rise, rise)
      open = sound
      if rise < settings.fall {
        open = nil
        finish(sound)
      }
    } else if rise >= settings.rise {
      open = Sound(start: time, end: time, rise: rise)
    }
  }

  private mutating func finish(_ sound: Sound) {
    let duration = sound.end - sound.start
    // A click is ignored.
    if duration < settings.breath.lowerBound { return }
    defer { run = duration <= settings.breath.upperBound ? run + [sound] : [] }
    guard let last = run.last else { return }
    if sound.start - last.start <= settings.longestInterval {
      if run.count >= settings.breathsBefore { hear(from: last.start, to: sound.start) }
      return
    }
    let quiet = sound.start - last.end
    if run.count >= settings.breathsBefore, settings.pause.contains(quiet), sound.rise >= settings.returnRise {
      pauses.append(NightBreathing.Span(start: last.end, end: sound.start))
      hear(from: last.start, to: sound.start)
    }
    run = []
  }

  private mutating func hear(from start: TimeInterval, to end: TimeInterval) {
    if let last = heard.last, start <= last.end {
      heard[heard.count - 1] = NightBreathing.Span(start: last.start, end: end)
    } else {
      heard.append(NightBreathing.Span(start: start, end: end))
    }
  }
}
