import Foundation
import Testing
@testable import SleepStrings

/// Every key in `Localizable.xcstrings` has an English value, and that value is
/// what the compiled bundle returns at runtime. (`Strings.swift` staying in sync
/// with the catalog is checked by CI's `strings-sync` job.)
struct LocalizableCatalogTests {
  static func catalogEntries() throws -> [String: String?] {
    let url = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
      .appendingPathComponent("Sources/SleepStrings/Resources/Localizable.xcstrings")
    let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
    let strings = try #require(json?["strings"] as? [String: [String: Any]])
    return strings.mapValues { entry in
      let en = (entry["localizations"] as? [String: Any])?["en"] as? [String: Any]
      return (en?["stringUnit"] as? [String: Any])?["value"] as? String
    }
  }

  @Test func everyKeyHasAnEnglishValue() throws {
    let missing = try Self.catalogEntries()
      .filter { ($0.value ?? "").isEmpty }
      .map(\.key)
    #expect(missing.isEmpty, "Keys without an English value: \(missing.sorted())")
  }

  @Test func runtimeValuesMatchTheCatalog() throws {
    let entries = try Self.catalogEntries()
    #expect(entries.count > 400)
    var mismatched: [String] = []
    for (key, value) in entries {
      let runtime = String(localized: String.LocalizationValue(key), bundle: .module)
      if runtime != value {
        mismatched.append(key)
      }
    }
    #expect(mismatched.isEmpty, "Keys resolving to something else at runtime: \(mismatched.sorted())")
  }

  /// Snoring Patterns describes sounds. It never names a disease, a risk or a
  /// likelihood (SleepGuard's ADR 0012).
  @Test func snoringPatternsMakesNoMedicalClaim() throws {
    let texts = try Self.catalogEntries().filter { $0.key.lowercased().contains("snoringpatterns") }
    #expect(texts.count > 40)
    let banned = ["apnea", "apnoea", "risk", "probab", "likel", "chance", "diagnos", "normal", "healthy", "severe", "score", " ai "]
    for (key, value) in texts {
      let text = " \((value ?? "").lowercased()) "
      #expect(!banned.contains { text.contains($0) }, "\(key): \(text)")
    }
  }

  /// Sleep Apnea Signs lists signs: no score, percentage, risk, likelihood,
  /// AHI or "normal", and "no signs" can't rule it out (SleepGuard's ADR 0013).
  @Test func apneaSignsListsSignsAndNeverScores() throws {
    let entries = try Self.catalogEntries()
    let texts = entries.filter { $0.key.lowercased().contains("apneasigns") }
    #expect(texts.count > 100)
    let banned = ["ahi", "risk", "probab", "likel", "chance", "percent", "normal", "healthy", "score", " ai "]
    for (key, value) in texts {
      let text = " \((value ?? "").lowercased()) "
      #expect(!banned.contains { text.contains($0) }, "\(key): \(text)")
      #expect(!text.replacingOccurrences(of: "%@", with: "").contains("%"), "\(key): \(text)")
    }
    #expect(entries["apneaSigns.result.none.detail"]??.contains("can't rule out") == true)
  }
}
