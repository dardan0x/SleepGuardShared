#if canImport(UIKit)
import SleepCore
import SleepStrings
import SwiftUI
import Testing
@testable import SleepGuardContentKit
@testable import SleepGuardDesignKit

/// The Sleep Apnea Signs card renders in two themes and takes each theme's
/// highlight. Set `TEST_RUNNER_DESIGN_KIT_RENDER_DIR` to keep the PNGs.
@MainActor
struct ApneaSignsContentTests {
  @Test func cardRendersInBothThemes() throws {
    let sleepGuard = try render(ApneaSignsContentGallery().environment(\.theme, .sleepGuard))
    var otherHighlight = Theme.sleepGuard
    otherHighlight.palette.highlight = Theme.previewAlternate.palette.highlight
    #expect(sleepGuard.count > 1000)
    #expect(try sleepGuard != render(ApneaSignsContentGallery().environment(\.theme, otherHighlight)))
    if let directory = ProcessInfo.processInfo.environment["DESIGN_KIT_RENDER_DIR"] {
      try sleepGuard.write(to: URL(fileURLWithPath: directory).appendingPathComponent("apnea-card-sleepguard.png"))
    }
  }

  /// Every screen of the sheet draws, in both themes.
  @Test(arguments: ApneaSignsSheetGallery.Screen.allCases)
  func sheetRenders(_ screen: ApneaSignsSheetGallery.Screen) throws {
    let directory = ProcessInfo.processInfo.environment["DESIGN_KIT_RENDER_DIR"]
    for (name, theme) in [("sleepguard", Theme.sleepGuard), ("alternate", Theme.previewAlternate)] {
      let png = try render(ApneaSignsSheetGallery(screen: screen).environment(\.theme, theme))
      #expect(png.count > 1000)
      if let directory {
        try png.write(to: URL(fileURLWithPath: directory).appendingPathComponent("apnea-\(screen.rawValue)-\(name).png"))
      }
    }
  }

  /// Without Snoring Patterns the sheet is Breathing only, whatever part was
  /// last chosen: no picker, so it differs from the intro with one.
  @Test func withoutSnoringThereIsOnlyBreathing() throws {
    let only = try render(ApneaSignsSheetGallery(screen: .breathingOnly).environment(\.theme, .sleepGuard))
    let picker = try render(ApneaSignsSheetGallery(screen: .intro).environment(\.theme, .sleepGuard))
    let snoring = try render(ApneaSignsSheetGallery(screen: .snoring).environment(\.theme, .sleepGuard))
    #expect(only != picker)
    #expect(only != snoring)
  }

  /// Pause clips show under the report only when there are some.
  @Test func pauseClipsShowOnlyWhenThereAreSome() throws {
    let with = try render(ApneaSignsSheetGallery(screen: .signsFoundWithClips).environment(\.theme, .sleepGuard))
    let without = try render(ApneaSignsSheetGallery(screen: .signsFound).environment(\.theme, .sleepGuard))
    #expect(with != without)
    #expect(try #require(UIImage(data: with)).size.height > #require(UIImage(data: without)).size.height)
  }

  /// Locked (now a paid feature they don't have): the notice is added, and
  /// the switches and Turn On/Off are gone, so the layout differs.
  @Test(arguments: [
    (ApneaSignsSheetGallery.Screen.lockedIntro, ApneaSignsSheetGallery.Screen.intro),
    (.lockedReport, .signsFoundWithClips),
  ])
  func aLockedSheetDiffers(_ locked: ApneaSignsSheetGallery.Screen, _ open: ApneaSignsSheetGallery.Screen) throws {
    let lockedImage = try render(ApneaSignsSheetGallery(screen: locked).environment(\.theme, .sleepGuard))
    let openImage = try render(ApneaSignsSheetGallery(screen: open).environment(\.theme, .sleepGuard))
    #expect(lockedImage != openImage)
  }

  /// The doctor's PDF is one page for any report, and is written as a file.
  @Test(arguments: [ApneaSignsOutcome.signsFound, .notHeardWell])
  func theDoctorPDFIsOnePage(_ outcome: ApneaSignsOutcome) throws {
    let report = outcome == .signsFound
      ? ApneaSignsSheetGallery.found : ApneaSignsSheetGallery.report(.notHeardWell, [nil, 4, nil, nil, nil])
    let date = ApneaSignsSheetGallery.now
    let data = ApneaSignsPDF.render(report, appName: "SleepGuard", date: date)
    let document = try #require(CGPDFDocument(CGDataProvider(data: data as CFData)!))
    #expect(document.numberOfPages == 1)
    let notes = ApneaSignsText.pdfNotes(report)
    #expect(notes.contains(Strings.apneaSignsAppleNoneTitle) == (report.apple == nil))
    let url = try ApneaSignsPDF.write(report, appName: "SleepGuard", date: date, to: FileManager.default.temporaryDirectory)
    #expect(url.lastPathComponent.hasPrefix("SleepGuard-Sleep-Apnea-Signs-"))
    if let directory = ProcessInfo.processInfo.environment["DESIGN_KIT_RENDER_DIR"] {
      let renderer = ImageRenderer(content: ApneaSignsPDFPage(report: report, appName: "SleepGuard", date: date))
      renderer.scale = 2
      try #require(renderer.uiImage?.pngData()).write(
        to: URL(fileURLWithPath: directory).appendingPathComponent("apnea-pdf-\(report.outcome).png"))
    }
  }

  private func render(_ view: some View) throws -> Data {
    let renderer = ImageRenderer(content: view.frame(width: 390))
    renderer.scale = 2
    return try #require(renderer.uiImage?.pngData())
  }
}
#endif
