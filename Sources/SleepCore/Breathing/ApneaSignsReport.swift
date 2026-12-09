public import Foundation

/// What several nights and Apple's data show about possible sleep apnea
/// signs. It lists signs; it holds no score, risk, probability or AHI, on
/// purpose (SleepGuard's ADR 0013). Only a sleep test can diagnose.
public struct ApneaSignsReport: Equatable, Sendable {
  public let outcome: ApneaSignsOutcome
  /// Every sign found, phone first; empty unless `outcome` is `.signsFound`.
  public let signs: [ApneaSign]
  public let coverage: BreathingCoverage
  /// Nights recorded with the check on, oldest first.
  public let nights: [NightPauses]
  /// `nil`: no Apple Watch data found. Health doesn't say whether reading
  /// was refused, so this never means "not allowed" or "normal".
  public let apple: AppleBreathingCheck?
  /// Context, never a sign: phone nights with snoring.
  public let snoringNights: Int
  public let limitations: [ApneaLimitation]

  public init(
    outcome: ApneaSignsOutcome, signs: [ApneaSign], coverage: BreathingCoverage, nights: [NightPauses],
    apple: AppleBreathingCheck?, snoringNights: Int, limitations: [ApneaLimitation])
  {
    self.outcome = outcome
    self.signs = signs
    self.coverage = coverage
    self.nights = nights
    self.apple = apple
    self.snoringNights = snoringNights
    self.limitations = limitations
  }
}

/// The one-sentence result at the top of the report.
public enum ApneaSignsOutcome: Equatable, Sendable {
  /// Worth discussing with a doctor.
  case signsFound
  /// None in these nights. This can't rule out sleep apnea.
  case noSigns
  /// Too few nights recorded with the check on, and no Apple result to use.
  case notEnoughData
  /// Enough nights, but breathing was heard too little to tell.
  case notHeardWell
}

public enum ApneaSign: Equatable, Sendable {
  /// Pauses in breathing sound on `elevatedNights` of `heardNights` nights
  /// heard well; `typicalPerHour` is the median over those nights.
  case breathingPauses(elevatedNights: Int, heardNights: Int, typicalPerHour: Double)
  /// Apple Watch Breathing Disturbances elevated on `elevatedNights` of `nights`.
  case appleBreathingDisturbances(elevatedNights: Int, nights: Int)
  /// Apple's own sleep apnea notification, the latest in the window.
  case appleNotification(Date)
}

public struct BreathingCoverage: Equatable, Sendable {
  /// Nights recorded with the check on, in the window.
  public let recorded: Int
  /// Those where breathing was heard long enough while asleep.
  public let heardWell: Int
  /// How many recorded nights a phone result needs.
  public let required: Int

  public init(recorded: Int, heardWell: Int, required: Int) {
    self.recorded = recorded
    self.heardWell = heardWell
    self.required = required
  }
}

/// One phone night for the bar chart.
public struct NightPauses: Equatable, Sendable {
  public let start: Date
  /// Breathing heard while asleep (time awake left out).
  public let heardTime: TimeInterval
  public let pauses: Int
  /// Pauses per hour heard; `nil` when the night wasn't heard well enough.
  public let perHour: Double?
  public let elevated: Bool

  public init(start: Date, heardTime: TimeInterval, pauses: Int, perHour: Double?, elevated: Bool) {
    self.start = start
    self.heardTime = heardTime
    self.pauses = pauses
    self.perHour = perHour
    self.elevated = elevated
  }
}

/// Apple Watch data in the window, labelled as Apple's in the report.
public struct AppleBreathingCheck: Equatable, Sendable {
  public let nights: Int
  public let elevatedNights: Int
  /// The latest Apple sleep apnea notification in the window.
  public let notified: Date?

  public init(nights: Int, elevatedNights: Int, notified: Date?) {
    self.nights = nights
    self.elevatedNights = elevatedNights
    self.notified = notified
  }
}

public enum ApneaLimitation: Equatable, Sendable {
  /// Nights where breathing was heard too little to count.
  case quietNights(Int)
  /// The microphone was paused for the Snore Interrupter on this many nights.
  case melodyPauses(nights: Int)
  /// Something else (a call) stopped the recording on this many nights.
  case interruptions(nights: Int)
}

/// What Apple Health holds, read when the report opens; never stored.
public struct AppleBreathingData: Equatable, Sendable {
  public let nights: [AppleBreathingNight]
  /// Apple's sleep apnea notifications.
  public let notifications: [Date]

  public static let none = AppleBreathingData(nights: [], notifications: [])

  public init(nights: [AppleBreathingNight], notifications: [Date]) {
    self.nights = nights
    self.notifications = notifications
  }
}

/// One night of Apple Watch Breathing Disturbances, as Apple classified it.
public struct AppleBreathingNight: Equatable, Sendable {
  public let date: Date
  public let elevated: Bool

  public init(date: Date, elevated: Bool) {
    self.date = date
    self.elevated = elevated
  }
}
