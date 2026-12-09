import CoreGraphics
import Foundation
import SleepCore
import SwiftUI
import SleepStrings

/// The Sleep Apnea Signs report as a one-page PDF for a doctor: the result,
/// each sign with its numbers and source, a bar per night, what couldn't be
/// heard and when to see a doctor. US Letter, printed colours. Both apps
/// share it; each shares the file its own way.
@MainActor
public enum ApneaSignsPDF {
  /// `appName` goes in the title and the footer; `date` is when it was made.
  public static func render(_ report: ApneaSignsReport, appName: String, date: Date) -> Data {
    let data = NSMutableData()
    var box = CGRect(origin: .zero, size: NightReportPage.size)
    guard let consumer = CGDataConsumer(data: data),
          let context = CGContext(consumer: consumer, mediaBox: &box, nil) else { return Data() }
    let renderer = ImageRenderer(content: ApneaSignsPDFPage(report: report, appName: appName, date: date))
    renderer.proposedSize = ProposedViewSize(NightReportPage.size)
    renderer.render { _, draw in
      context.beginPDFPage(nil)
      draw(context)
      context.endPDFPage()
    }
    context.closePDF()
    return data as Data
  }

  /// Writes it to `directory` as "<appName>-Sleep-Apnea-Signs-<date>.pdf" and returns its URL.
  public static func write(_ report: ApneaSignsReport, appName: String, date: Date, to directory: URL) throws -> URL {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd"
    let url = directory.appendingPathComponent("\(appName)-Sleep-Apnea-Signs-\(formatter.string(from: date)).pdf")
    try render(report, appName: appName, date: date).write(to: url, options: .atomic)
    return url
  }
}

/// The page. Same printed look as the night report.
struct ApneaSignsPDFPage: View {
  let report: ApneaSignsReport
  let appName: String
  let date: Date

  private var signs: [ApneaSignsText.Row] {
    [ApneaSignsText.pauses(report), report.apple.flatMap(ApneaSignsText.apple)].compactMap(\.self)
  }

  var body: some View {
    let result = ApneaSignsText.result(report.outcome)
    VStack(alignment: .leading, spacing: 0) {
      ReportHeader(title: BriefingText.fill(Strings.apneaSignsPdfTitle, appName), date: date)
      VStack(alignment: .leading, spacing: 16) {
        Text(ApneaSignsText.window(report)).font(.system(size: 10, weight: .semibold)).foregroundStyle(ReportPalette.textSecondary)
        VStack(alignment: .leading, spacing: 4) {
          Text(result.title).font(.system(size: 18, weight: .bold)).foregroundStyle(ReportPalette.textPrimary)
          Text(result.detail).font(.system(size: 11)).foregroundStyle(ReportPalette.textSecondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ReportPalette.card, in: .rect(cornerRadius: 12))
        ForEach(signs, id: \.title) { row in
          VStack(alignment: .leading, spacing: 2) {
            Text(row.source).font(.system(size: 8, weight: .semibold)).foregroundStyle(ReportPalette.textSecondary)
            Text(row.title).font(.system(size: 12, weight: .semibold)).foregroundStyle(ReportPalette.textPrimary)
            Text(row.detail).font(.system(size: 10)).foregroundStyle(ReportPalette.textSecondary)
          }
        }
        ApneaSignsPDFList(items: ApneaSignsText.pdfNotes(report))
        if !report.nights.isEmpty { ApneaSignsPDFChart(nights: report.nights) }
        VStack(alignment: .leading, spacing: 4) {
          Text(Strings.apneaSignsPdfNotes).font(.system(size: 11, weight: .semibold)).foregroundStyle(ReportPalette.textPrimary)
          ApneaSignsPDFList(items: report.limitations.map(ApneaSignsText.limitation) + [Strings.apneaSignsLimitMisses])
        }
        VStack(alignment: .leading, spacing: 4) {
          Text(Strings.apneaSignsDoctorTitle).font(.system(size: 11, weight: .semibold)).foregroundStyle(ReportPalette.textPrimary)
          Text(Strings.apneaSignsDoctorFooter).font(.system(size: 10)).foregroundStyle(ReportPalette.textSecondary)
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      .padding(.horizontal, NightReportPage.margin)
      .padding(.top, 20)
      Spacer(minLength: 0)
      Text(BriefingText.fill(Strings.apneaSignsPdfFooter, appName))
        .font(.system(size: 9, weight: .medium))
        .foregroundStyle(ReportPalette.textSecondary)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, NightReportPage.margin)
        .padding(.bottom, NightReportPage.margin - 10)
    }
    .frame(width: NightReportPage.size.width, height: NightReportPage.size.height, alignment: .top)
    .background(Color.white)
    .environment(\.colorScheme, .light)
  }
}

private struct ApneaSignsPDFList: View {
  let items: [String]

  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      ForEach(items, id: \.self) { item in
        HStack(alignment: .firstTextBaseline, spacing: 6) {
          Text(verbatim: "•")
          Text(item)
        }
      }
    }
    .font(.system(size: 10))
    .foregroundStyle(ReportPalette.textSecondary)
  }
}

/// A bar per night in printed colours; too quiet is a thin grey line.
private struct ApneaSignsPDFChart: View {
  let nights: [NightPauses]

  var body: some View {
    let scale = max(ApneaSigns.pausesPerHourElevated * 2, nights.compactMap(\.perHour).max() ?? 0)
    VStack(alignment: .leading, spacing: 4) {
      Text(Strings.apneaSignsPdfNights).font(.system(size: 11, weight: .semibold)).foregroundStyle(ReportPalette.textPrimary)
      HStack(alignment: .bottom, spacing: 3) {
        ForEach(Array(nights.enumerated()), id: \.offset) { _, night in
          VStack(spacing: 2) {
            Text(night.perHour.map(ApneaSignsText.number) ?? "–")
              .font(.system(size: 7)).foregroundStyle(ReportPalette.textSecondary)
            RoundedRectangle(cornerRadius: 2)
              .fill(night.perHour == nil ? ReportPalette.divider : ReportPalette.gradient[1])
              .frame(height: night.perHour.map { max(3, 50 * $0 / scale) } ?? 2)
          }
          .frame(maxWidth: .infinity)
        }
      }
      .frame(height: 62, alignment: .bottom)
      HStack {
        if let first = nights.first, let last = nights.last {
          Text(first.start, format: .dateTime.month(.abbreviated).day())
          Spacer()
          Text(last.start, format: .dateTime.month(.abbreviated).day())
        }
      }
      .font(.system(size: 8))
      Text(Strings.apneaSignsChartCaption).font(.system(size: 8))
    }
    .foregroundStyle(ReportPalette.textSecondary)
  }
}
