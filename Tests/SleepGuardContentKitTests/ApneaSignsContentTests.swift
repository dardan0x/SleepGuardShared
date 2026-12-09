#if canImport(UIKit)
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

  private func render(_ view: some View) throws -> Data {
    let renderer = ImageRenderer(content: view.frame(width: 390))
    renderer.scale = 2
    return try #require(renderer.uiImage?.pngData())
  }
}
#endif
