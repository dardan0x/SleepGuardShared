import SwiftUI
import SleepGuardDesignKit

/// The Sleep Apnea Signs card between ordinary cards, as on Statistics, for
/// previews and render tests.
struct ApneaSignsContentGallery: View {
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(spacing: 16) {
      SleepApneaSignsCard {}
      SnoringPatternsCard {}
    }
    .padding(20)
    .background(theme.palette.bgPrimary)
  }
}

#Preview("Card") {
  ApneaSignsContentGallery()
}

#Preview("Card, alternate theme") {
  ApneaSignsContentGallery()
    .environment(\.theme, .previewAlternate)
}
