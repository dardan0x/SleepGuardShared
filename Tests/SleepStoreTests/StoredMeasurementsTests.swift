import Foundation
import SleepCore
import SwiftData
import Testing
@testable import SleepStore

@MainActor
struct StoredMeasurementsTests {
  private let start = Date(timeIntervalSince1970: 1_700_000_000)
  private let measurement = ClipMeasurement(
    quality: .good, measuredDuration: 20, snores: [SnoreSound(start: 1, duration: 1, levelAboveFloor: 20)], intervals: [4, 4.2])

  private func event(_ minutes: Double, _ category: SoundCategory = .snoring, clip: String? = "clip.m4a") -> NightEvent {
    NightEvent(start: start.addingTimeInterval(minutes * 60), duration: 30, category: category, intensity: .light, clipFileName: clip)
  }

  private func context(_ events: [NightEvent]) throws -> (ModelContext, NightRecord) {
    let context = ModelContext(try SleepStoreSchema.container(at: nil))
    let record = NightRecord.make(from: Night(start: start, end: start.addingTimeInterval(8 * 3600), events: events))
    context.insert(record)
    try context.save()
    return (context, record)
  }

  /// `before-measurements.store` was written by 0.37.0, before the event
  /// record had measurements.
  @Test func aStoreFromBeforeMeasurementsOpensWithItsNights() throws {
    let source = try #require(Bundle.module.url(forResource: "before-measurements", withExtension: "store", subdirectory: "Fixtures"))
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let url = folder.appendingPathComponent("Nights.store")
    try FileManager.default.copyItem(at: source, to: url)

    let opening = SleepStore.open(at: url, appVersion: "2.0")
    #expect(opening.failure == nil)
    let context = ModelContext(opening.container)
    let night = try #require(try context.fetch(FetchDescriptor<NightRecord>()).first)
    #expect(night.eventCount == 2 && night.night.events.count == 2 && night.recordingGaps.count == 1)
    #expect(night.night.events.first?.bursts.count == 1)

    let clips = try SleepStore.clipsToMeasure(since: .distantPast, in: context)
    #expect(clips.map(\.fileName) == ["clip1.m4a", "clip0.m4a"])
    try SleepStore.store([clips[0].eventID: measurement], in: context)
    try context.save()
    #expect(try SleepStore.clipsToMeasure(since: .distantPast, in: context).map(\.fileName) == ["clip0.m4a"])
  }

  @Test func onlyRecentSnoringWithAClipIsMeasuredNewestFirst() throws {
    let events = [event(0), event(60), event(120), event(130, .sleepTalking), event(140, clip: nil)]
    let (context, _) = try context(events)
    let clips = try SleepStore.clipsToMeasure(since: start.addingTimeInterval(1800), in: context)
    #expect(clips.map(\.eventID) == [events[2].id, events[1].id])
    #expect(clips.first?.eventDuration == 30)
  }

  @Test func aMeasurementOutlivesItsClip() throws {
    let snore = event(10)
    let (context, record) = try context([snore])
    try SleepStore.store([snore.id: measurement, UUID(): measurement], in: context)
    record.events.first?.clipFileName = nil
    try context.save()
    let nights = try SleepStore.measuredNights(since: start, in: context)
    #expect(nights.map(\.measurements) == [[snore.id: measurement]])
    #expect(try SleepStore.measuredNights(since: start.addingTimeInterval(1), in: context).isEmpty)
  }

  @Test func anUnreadableClipIsTriedAgain() throws {
    let snore = event(10)
    let (context, _) = try context([snore])
    try SleepStore.store([snore.id: .unreadable], in: context)
    #expect(try SleepStore.clipsToMeasure(since: start, in: context).count == 1)
  }

  @Test func anotherVersionsMeasurementIsIgnoredAndRedone() throws {
    let snore = event(10)
    let (context, record) = try context([snore])
    try SleepStore.store([snore.id: measurement], in: context)
    record.events.first?.clipMeasurementVersion = "0"
    #expect(try SleepStore.measuredNights(since: start, in: context).first?.measurements.isEmpty == true)
    #expect(try SleepStore.clipsToMeasure(since: start, in: context).count == 1)
  }

  /// SleepGuardUIKitWay saves a whole night by replacing its events.
  @Test func replacingEventsKeepsTheMeasurementsOfThoseThatStay() throws {
    let stays = event(10), goes = event(20)
    let (context, record) = try context([stays, goes])
    try SleepStore.store([stays.id: measurement, goes.id: measurement], in: context)
    try context.save()
    record.replaceEvents(with: [stays, event(30)], in: context)
    try context.save()
    #expect(try SleepStore.measuredNights(since: start, in: context).first?.measurements == [stays.id: measurement])
  }

  @Test func turningOffForgetsEveryMeasurement() throws {
    let snore = event(10)
    let (context, record) = try context([snore])
    try SleepStore.store([snore.id: measurement], in: context)
    try SleepStore.removeMeasurements(in: context)
    try context.save()
    #expect(record.events.first?.clipMeasurementData == nil)
    #expect(try SleepStore.clipsToMeasure(since: start, in: context).count == 1)
  }
}
