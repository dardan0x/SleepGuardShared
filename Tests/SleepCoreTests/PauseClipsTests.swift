import Foundation
import Testing
@testable import SleepCore

struct PauseClipsTests {
  private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)

  private func clip(_ start: TimeInterval, lasting duration: TimeInterval) -> PauseClip {
    PauseClip(pause: .init(start: start, end: start + duration), fileName: "pause-\(Int(start)).m4a")
  }

  /// A night heard for `heardHours` with `pauses` 20-second pauses, and `clips`.
  private func night(daysAgo: Double = 1, heardHours: Double = 4, pauses: Int, clips: [PauseClip]? = nil) -> Night {
    let start = now.addingTimeInterval(-daysAgo * 24 * 3600)
    let step = heardHours * 3600 / Double(max(pauses, 1))
    let breathing = NightBreathing(
      version: BreathingPauseFinder.version, heard: [.init(start: 0, end: heardHours * 3600)],
      pauses: (0..<pauses).map { .init(start: Double($0) * step + 1, end: Double($0) * step + 21) }, clips: clips)
    return Night(start: start, end: start.addingTimeInterval(8 * 3600), events: [], breathing: breathing)
  }

  @Test func aClipCoversBreathingBeforeAndAfterThePause() {
    let span = PauseClips.span(of: .init(start: 100, end: 130))
    #expect(span == .init(start: 92, end: 135))
    #expect(PauseClips.span(of: .init(start: 3, end: 20)).start == 0)
  }

  @Test func pendingClipsGrowUpToTheLimit() {
    let (pending, dropped) = PauseClips.adding(clip(10, lasting: 20), to: [clip(0, lasting: 15)], limit: 2)
    #expect(pending.count == 2)
    #expect(dropped == nil)
  }

  @Test func atTheLimitALongerPauseReplacesTheShortest() {
    let full = [clip(0, lasting: 30), clip(100, lasting: 12), clip(200, lasting: 25)]
    let (pending, dropped) = PauseClips.adding(clip(300, lasting: 40), to: full, limit: 3)
    #expect(dropped == clip(100, lasting: 12))
    #expect(pending.map(\.pause.start) == [0, 200, 300])
  }

  @Test func atTheLimitAShorterPauseIsDropped() {
    let full = [clip(0, lasting: 30), clip(100, lasting: 12)]
    let new = clip(300, lasting: 11)
    let (pending, dropped) = PauseClips.adding(new, to: full, limit: 2)
    #expect(dropped == new)
    #expect(pending == full)
  }

  @Test func aNightAtTheSignLevelKeepsItsLongestPausesInOrder() {
    let pending = [clip(0, lasting: 15), clip(100, lasting: 40), clip(200, lasting: 20), clip(300, lasting: 35)]
    let kept = PauseClips.kept(pending, of: night(pauses: 40), limit: 2)
    #expect(kept.map(\.pause.start) == [100, 300])
  }

  @Test(arguments: [
    (pauses: 39, heardHours: 4.0), // 9.75 an hour
    (pauses: 30, heardHours: 0.9), // not heard for an hour
  ])
  func aNightBelowTheSignLevelKeepsNone(pauses: Int, heardHours: Double) {
    let kept = PauseClips.kept([clip(0, lasting: 30)], of: night(heardHours: heardHours, pauses: pauses))
    #expect(kept.isEmpty)
  }

  @Test func noSignsExpiresEveryKeptClip() {
    let nights = [night(pauses: 40, clips: [clip(0, lasting: 20)]), night(daysAgo: 2, pauses: 40, clips: [clip(5, lasting: 20)])]
    #expect(PauseClips.expired(in: nights, outcome: .noSigns, now: now) == ["pause-0.m4a", "pause-5.m4a"])
  }

  @Test func otherwiseOnlyNightsOutsideTheWindowExpire() {
    let nights = [night(pauses: 40, clips: [clip(0, lasting: 20)]), night(daysAgo: 31, pauses: 40, clips: [clip(5, lasting: 20)])]
    #expect(PauseClips.expired(in: nights, outcome: .signsFound, now: now) == ["pause-5.m4a"])
    #expect(PauseClips.expired(in: nights, outcome: nil, now: now) == ["pause-5.m4a"])
  }

  @Test func pauseClipsLeftByNoNightAreFound() {
    let night = night(pauses: 40, clips: [clip(0, lasting: 20)])
    let files = ["pause-0.m4a", "pause-9.m4a", "snore.m4a", "night.caf"]
    #expect(PauseClips.unreferenced(in: files, nights: [night]) == ["pause-9.m4a"])
    #expect(PauseClips.fileName(id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!)
      == "pause-00000000-0000-0000-0000-000000000001.m4a")
  }

  @Test func breathingStoredBeforeClipsStillDecodes() throws {
    let old = #"{"version":"2","heard":[{"start":0,"end":10}],"pauses":[]}"#
    let breathing = try JSONDecoder().decode(NightBreathing.self, from: Data(old.utf8))
    #expect(breathing.clips == nil)
    let withClips = NightBreathing(version: "2", heard: [], pauses: [], clips: [clip(1, lasting: 20)])
    #expect(try JSONDecoder().decode(NightBreathing.self, from: JSONEncoder().encode(withClips)) == withClips)
  }
}
