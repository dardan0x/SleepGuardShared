public import Foundation

/// What several nights have in common, or why it's too early to say.
public enum SnoringPatternResult: Equatable, Sendable {
  case notEnoughData(NightCoverage)
  case report(SnoringPatternReport)
}

/// A description of recorded sounds. It holds no score, risk or probability,
/// on purpose: nothing here says how someone breathes (SleepGuard's ADR 0012).
public struct SnoringPatternReport: Equatable, Sendable {
  public let coverage: NightCoverage
  /// The usable nights, oldest first.
  public let nights: [NightSnoring]
  public let dataQuality: DataQuality
  /// Only findings with numbers behind them, in reading order.
  public let findings: [PatternFinding]
  public let limitations: [PatternLimitation]

  public init(
    coverage: NightCoverage, nights: [NightSnoring], dataQuality: DataQuality, findings: [PatternFinding],
    limitations: [PatternLimitation])
  {
    self.coverage = coverage
    self.nights = nights
    self.dataQuality = dataQuality
    self.findings = findings
    self.limitations = limitations
  }
}

/// One night's snoring as a share of the time heard, 0...1.
public struct NightSnoring: Equatable, Sendable {
  public let start: Date
  public let share: Double

  public init(start: Date, share: Double) {
    self.start = start
    self.share = share
  }
}

public struct NightCoverage: Equatable, Sendable {
  /// Nights recorded in the window.
  public let recorded: Int
  /// Those long enough to count.
  public let usable: Int
  /// How many usable nights a report needs.
  public let required: Int

  public init(recorded: Int, usable: Int, required: Int) {
    self.recorded = recorded
    self.usable = usable
    self.required = required
  }
}

/// How much was heard. Says nothing about the snoring, or about how sure a
/// finding is.
public enum DataQuality: Int, Comparable, Sendable {
  case limited, fair, good

  public static func < (lhs: DataQuality, rhs: DataQuality) -> Bool {
    lhs.rawValue < rhs.rawValue
  }
}

public enum PatternFinding: Equatable, Sendable {
  public enum Change: Equatable, Sendable {
    case more, less, similar
  }

  /// Snoring was detected on `nights` of `usable` nights; 0 is possible and
  /// means only that none was detected.
  case frequency(nights: Int, usable: Int)
  /// On nights with snoring: its share of the time heard, 0...1.
  case share(typical: Double, lowest: Double, highest: Double)
  case consistency(similar: Bool)
  /// The last two weeks against the two before.
  case change(Change)
  /// The usual time from one snore to the next, inside clips.
  case rhythm(interval: TimeInterval, steady: Bool)
}

public enum PatternLimitation: Equatable, Sendable {
  /// Nights too short to count.
  case shortNights(Int)
  /// The microphone was paused for the Snore Interrupter on this many nights.
  case melodyPauses(nights: Int)
  /// Something else (a call) stopped the recording on this many nights.
  case interruptions(nights: Int)
  /// Too few nights have clips clear enough to describe the rhythm.
  case rhythmUnknown
  /// The phone hears the room, not a person. Always there.
  case anyoneInTheRoom
}
