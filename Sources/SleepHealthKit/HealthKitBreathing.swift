public import Foundation
public import HealthKit
public import SleepCore

/// Apple Watch's breathing data for the Sleep Apnea Signs report, the same in
/// every app: Breathing Disturbances as Apple classified each night, and
/// Apple's own sleep apnea notifications. Read when the report opens; never
/// copied into the apps' databases, so a late Watch sync still shows.
///
/// It asks only to read, and separately from `HealthKitSleep`, so people who
/// already allowed sleep aren't asked again until they turn this on.
public struct HealthKitBreathing: Sendable {
  private let store: HKHealthStore

  public init(store: HKHealthStore = HKHealthStore()) {
    self.store = store
  }

  /// False before iOS 18 and on a device without Health.
  public static var isAvailable: Bool {
    guard #available(iOS 18, macOS 15, watchOS 11, *) else { return false }
    return HKHealthStore.isHealthDataAvailable()
  }

  /// Asks to read. HealthKit never says whether reading was allowed
  /// (privacy), so no data later means "none found", never "refused".
  public func requestAuthorization() async throws {
    guard Self.isAvailable, #available(iOS 18, macOS 15, watchOS 11, *) else { return }
    try await store.requestAuthorization(toShare: [], read: Self.readTypes)
  }

  /// What Health holds between `start` and `end`; `.none` before iOS 18.
  public func data(from start: Date, to end: Date) async throws -> AppleBreathingData {
    guard Self.isAvailable, #available(iOS 18, macOS 15, watchOS 11, *) else { return .none }
    let range = HKQuery.predicateForSamples(withStart: start, end: end)
    let disturbances = try await HKSampleQueryDescriptor(
      predicates: [.quantitySample(type: HKQuantityType(.appleSleepingBreathingDisturbances), predicate: range)],
      sortDescriptors: [SortDescriptor(\.startDate)]).result(for: store)
    let notifications = try await HKSampleQueryDescriptor(
      predicates: [.categorySample(type: HKCategoryType(.sleepApneaEvent), predicate: range)],
      sortDescriptors: [SortDescriptor(\.startDate)]).result(for: store)
    return AppleBreathingData(nights: disturbances.compactMap(Self.night(for:)), notifications: notifications.map(\.startDate))
  }

  // MARK: - The mapping (tested)

  @available(iOS 18, macOS 15, watchOS 11, *)
  static var readTypes: Set<HKObjectType> {
    [HKQuantityType(.appleSleepingBreathingDisturbances), HKCategoryType(.sleepApneaEvent)]
  }

  /// A night as Apple classified it; `nil` when Apple's classification
  /// doesn't recognise the value.
  @available(iOS 18, macOS 15, watchOS 11, *)
  public static func night(for sample: HKQuantitySample) -> AppleBreathingNight? {
    HKAppleSleepingBreathingDisturbancesClassification(classifying: sample.quantity).map {
      AppleBreathingNight(date: sample.startDate, elevated: $0 == .elevated)
    }
  }
}
