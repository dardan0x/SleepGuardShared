import SwiftUI
import SleepGuardDesignKit
import SleepStrings

/// A page inside the sheet: "What is sleep apnea?" or where to put the phone.
struct ApneaSignsPageView: View {
  let page: ApneaSignsPage
  let onDone: () -> Void
  @Environment(\.theme) private var theme

  var body: some View {
    VStack(alignment: .leading, spacing: 20) {
      // The page carries its own big title, so the bar only goes back.
      SheetNavHeader(title: "", onBack: onDone)
        .padding(.horizontal, -20)
      switch page {
      case .explainer: ApneaExplainer()
      case .placement: ApneaSignsPlacement()
      }
      SnoringPatternsButton(title: Strings.apneaSignsExplainerDone, action: onDone)
    }
    .padding(20)
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

/// What sleep apnea is, in about a minute, whatever the result.
struct ApneaExplainer: View {
  private var sections: [(icon: String, title: String, detail: String)] {
    [
      ("lungs", Strings.apneaSignsExplainerWhatTitle, Strings.apneaSignsExplainerWhatDetail),
      ("bed.double", Strings.apneaSignsExplainerHappensTitle, Strings.apneaSignsExplainerHappensDetail),
      ("person.3", Strings.apneaSignsExplainerCommonTitle, Strings.apneaSignsExplainerCommonDetail),
      ("eye", Strings.apneaSignsExplainerSignsTitle, Strings.apneaSignsExplainerSignsDetail),
      ("heart", Strings.apneaSignsExplainerMattersTitle, Strings.apneaSignsExplainerMattersDetail),
      ("stethoscope", Strings.apneaSignsExplainerDiagnosedTitle, Strings.apneaSignsExplainerDiagnosedDetail),
      ("cross.case", Strings.apneaSignsExplainerTreatableTitle, Strings.apneaSignsExplainerTreatableDetail),
      ("iphone", Strings.apneaSignsExplainerAppTitle, Strings.apneaSignsExplainerAppDetail),
    ]
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 20) {
      SnoringPatternsHeadline(title: Strings.apneaSignsExplainerTitle)
      ForEach(sections, id: \.title) { section in
        ApneaSignsPoint(icon: section.icon, title: section.title, detail: section.detail)
      }
    }
  }
}
