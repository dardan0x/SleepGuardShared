#if os(iOS)
import Foundation
import SleepAudioKit
import SleepCore
import Testing

/// How well `ClipSnores` finds the snores a person marked. The clips are
/// private, so they stay outside the repo: run
/// `sh scripts/check-snore-accuracy.sh <folder>`, which explains the layout.
struct SnoreAccuracyTests {
  private static let folder = ProcessInfo.processInfo.environment["SNORE_CLIPS"]
  /// A found start counts when a marked one is this close.
  private static let tolerance = 0.5
  private static let requiredF1 = 0.9

  @Test(.enabled(if: folder != nil))
  func theCheckClipsReachTheBar() async throws {
    let root = URL(fileURLWithPath: try #require(Self.folder))
    let tune = try await score(root.appendingPathComponent("tune"))
    let check = try await score(root.appendingPathComponent("check"))
    print("SNORE-ACCURACY tune  \(tune)")
    print("SNORE-ACCURACY check \(check)")
    #expect(check.marked > 0, "No marked snores in check/")
    #expect(check.f1 >= Self.requiredF1)
  }

  @Test func eachMarkedStartIsMatchedOnce() {
    let score = Score(found: [1, 1.2, 5, 9], marked: [1.1, 5.4, 12], tolerance: 0.5)
    #expect(score.matched == 2)
    #expect(score.found == 4)
    #expect(abs(score.f1 - 4.0 / 7) < 0.001)
  }

  private func score(_ folder: URL) async throws -> Score {
    let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
    var total = Score()
    for labels in files.filter({ $0.pathExtension == "txt" }).sorted(by: { $0.path < $1.path }) {
      let audio = try #require(
        files.first { $0 != labels && $0.deletingPathExtension() == labels.deletingPathExtension() },
        "No clip for \(labels.lastPathComponent)")
      // Audacity's label export: start, end, name.
      let rows = try String(contentsOf: labels, encoding: .utf8).split(whereSeparator: \.isNewline).map { $0.split(separator: "\t") }
      let marks = try rows.map { row in
        try (start: #require(Double(row[0])), end: #require(Double(row[1])), name: row.count > 2 ? String(row[2]) : "")
      }
      let event = try #require(marks.first { $0.name == "event" }, "No \"event\" label in \(labels.lastPathComponent)")
      let result = try #require(await ClipSnores().measure(audio, eventDuration: event.end))
      let one = Score(
        found: result.snores.map(\.start), marked: marks.filter { $0.name != "event" && $0.start < event.end }.map(\.start),
        tolerance: Self.tolerance)
      print("SNORE-ACCURACY \(folder.lastPathComponent)/\(audio.lastPathComponent) \(result.quality.rawValue) \(one)")
      total.add(one)
    }
    return total
  }
}

private struct Score: CustomStringConvertible {
  var found = 0
  var marked = 0
  var matched = 0

  init() {}

  init(found: [Double], marked: [Double], tolerance: Double) {
    self.found = found.count
    self.marked = marked.count
    var left = found.sorted()
    for mark in marked.sorted() {
      guard let index = left.firstIndex(where: { abs($0 - mark) <= tolerance }) else { continue }
      left.removeSubrange(...index)
      matched += 1
    }
  }

  mutating func add(_ other: Score) {
    found += other.found
    marked += other.marked
    matched += other.matched
  }

  var f1: Double { found + marked == 0 ? 0 : 2 * Double(matched) / Double(found + marked) }

  var description: String {
    "marked \(marked), found \(found), matched \(matched), F1 \((f1 * 1000).rounded() / 1000)"
  }
}
#endif
