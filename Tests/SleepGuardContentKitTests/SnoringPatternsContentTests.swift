#if canImport(UIKit)
import SleepCore
import SwiftUI
import Testing
@testable import SleepGuardContentKit
@testable import SleepGuardDesignKit
import SleepStrings

/// The Snoring Patterns card and sheet render in two themes and the theme
/// reaches them; the report's texts. Set `TEST_RUNNER_DESIGN_KIT_RENDER_DIR`
/// to keep the PNGs.
@MainActor
struct SnoringPatternsContentTests {
  @Test(arguments: SnoringPatternsContentGallery.Screen.allCases)
  func rendersInBothThemes(screen: SnoringPatternsContentGallery.Screen) throws {
    let sleepGuard = try render(SnoringPatternsContentGallery(screen: screen).environment(\.theme, .sleepGuard))
    let alternate = try render(SnoringPatternsContentGallery(screen: screen).environment(\.theme, .previewAlternate))
    #expect(sleepGuard.count > 1000)
    #expect(sleepGuard != alternate)
    if let directory = ProcessInfo.processInfo.environment["DESIGN_KIT_RENDER_DIR"] {
      try sleepGuard.write(to: URL(fileURLWithPath: directory).appendingPathComponent("patterns-\(screen)-sleepguard.png"))
    }
  }

  @Test func everyPlaceholderIsFilled() {
    let reports = [SnoringPatternsContentGallery.report, SnoringPatternsContentGallery.everything]
    let coverages = [3, 4].map { NightCoverage(recorded: 4, usable: $0, required: 5) }
    var texts = [SnoringPatternsText.window, SnoringPatternsText.introWindow, SnoringPatternsText.introNeeds]
    texts += coverages.flatMap { [SnoringPatternsText.waitingHeadline($0), SnoringPatternsText.waitingMessage($0)] }
    for report in reports {
      texts += report.findings.compactMap { SnoringPatternsText.headline($0)?.title }
      texts += report.findings.compactMap(SnoringPatternsText.row).flatMap { [$0.title, $0.detail] }
      texts += report.limitations.map(SnoringPatternsText.limitation)
      texts.append(SnoringPatternsText.chartValue(report.nights))
    }
    #expect(texts.filter { $0.contains("%@") || $0.isEmpty }.isEmpty)
  }

  @Test func oneNightReadsAsOne() {
    #expect(SnoringPatternsText.limitation(.shortNights(1)) == Strings.snoringPatternsLimitShortOne)
    #expect(SnoringPatternsText.limitation(.melodyPauses(nights: 3)).contains("3"))
    #expect(SnoringPatternsText.waitingMessage(NightCoverage(recorded: 4, usable: 4, required: 5))
      == BriefingText.fill(Strings.snoringPatternsWaitingMessageOne, "4", "30"))
  }

  /// No snoring is never good news: it says only that none was picked up.
  @Test func noSnoringComesWithItsLimit() throws {
    let headline = try #require(SnoringPatternsText.headline(.frequency(nights: 0, usable: 8)))
    #expect(headline.message == Strings.snoringPatternsReportNoneMessage)
    #expect(SnoringPatternsText.headline(.frequency(nights: 1, usable: 8))?.message == nil)
  }

  @Test func aLittleSnoringIsNotZero() {
    #expect(SnoringPatternsText.percent(0.004) == "<" + SnoringPatternsText.percent(0.01))
    #expect(SnoringPatternsText.percent(0) != SnoringPatternsText.percent(0.004))
    #expect(SnoringPatternsChart.barHeight(0.001, highest: 0.5) > SnoringPatternsChart.barHeight(0, highest: 0.5))
  }

  /// Nights of 1% and 4% count as similar, so their bars mustn't look worlds apart.
  @Test func aLittleSnoringDrawsShortBars() {
    #expect(SnoringPatternsChart.barHeight(0.04, highest: 0.04) < 20)
    #expect(SnoringPatternsChart.barHeight(0.4, highest: 0.4) == 88)
  }

  private func render(_ view: some View) throws -> Data {
    let renderer = ImageRenderer(content: view.frame(width: 390))
    renderer.scale = 2
    let image = try #require(renderer.uiImage)
    return try #require(image.pngData())
  }
}
#endif
