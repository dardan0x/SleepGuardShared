import Foundation
import HealthKit
import SleepCore
import Testing
@testable import SleepHealthKit

/// How Apple's breathing data reaches the report (no store needed).
struct HealthKitBreathingTests {
  @Test func nightsKeepApplesClassification() throws {
    guard #available(iOS 18, macOS 15, watchOS 11, *) else { return }
    let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    func sample(_ classification: HKAppleSleepingBreathingDisturbancesClassification) -> HKQuantitySample {
      HKQuantitySample(
        type: HKQuantityType(.appleSleepingBreathingDisturbances), quantity: classification.minimum,
        start: start, end: start.addingTimeInterval(8 * 3600))
    }

    #expect(HealthKitBreathing.night(for: sample(.elevated)) == AppleBreathingNight(date: start, elevated: true))
    #expect(HealthKitBreathing.night(for: sample(.notElevated)) == AppleBreathingNight(date: start, elevated: false))
  }

  @Test func itOnlyReadsBreathingData() {
    guard #available(iOS 18, macOS 15, watchOS 11, *) else { return }
    #expect(HealthKitBreathing.readTypes == [
      HKQuantityType(.appleSleepingBreathingDisturbances), HKCategoryType(.sleepApneaEvent),
    ])
  }
}
