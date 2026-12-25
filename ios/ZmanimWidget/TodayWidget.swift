import SwiftUI
import WidgetKit

// The Hebrew date, the parsha, and what is special in today's prayers.

struct TodayEntry: TimelineEntry {
  let date: Date
  let day: HebrewDay?
}

struct TodayProvider: TimelineProvider {
  private func entries(from now: Date) -> [TodayEntry] {
    let all: [HebrewDay] = SharedContent.list("days")
    // The last one that has begun is today.
    guard let today = all.lastIndex(where: { $0.startDate <= now }) else {
      return [TodayEntry(date: now, day: nil)]
    }
    var result = all[today...].map { TodayEntry(date: max($0.startDate, now), day: $0) }
    // Nothing is known after the last day.
    if let last = result.last {
      result.append(TodayEntry(date: last.date.addingTimeInterval(86_400), day: nil))
    }
    return result
  }

  func placeholder(in context: Context) -> TodayEntry {
    TodayEntry(
      date: Date(),
      day: HebrewDay(
        start: 0, weekday: "יום שני", date: "א׳ באדר", year: "תשפ״ז", parsha: "פרשת תרומה",
        special: "ראש חודש", changes: ["אין תחנון", "יעלה ויבוא", "חצי הלל", "מוסף"]))
  }

  func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
    let entry = entries(from: Date())[0]
    completion(entry.day == nil && context.isPreview ? placeholder(in: context) : entry)
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
    completion(Timeline(entries: entries(from: Date()), policy: .atEnd))
  }
}

struct TodayWidgetView: View {
  let entry: TodayEntry
  @Environment(\.widgetFamily) private var family

  var body: some View {
    Board { palette in
      if let day = entry.day {
        if family == .systemMedium && !(day.special == nil && day.changes.isEmpty) {
          WideBoard(palette: palette) {
            summary(day, palette, withYear: true)
          } details: {
            if let special = day.special {
              Text(special).font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            changes(day.changes, palette)
          }
        } else {
          VStack(spacing: 3) {
            summary(day, palette, withYear: family == .systemMedium)
            if let note = day.special ?? day.changes.first {
              tag(note, palette).padding(.top, 5)
            }
          }
        }
      } else {
        OpenTheApp()
      }
    }
  }

  @ViewBuilder
  private func summary(_ day: HebrewDay, _ palette: Palette, withYear: Bool) -> some View {
    caption(day.weekday, palette)
    Text(day.date).font(.system(size: 20, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.7)
    if withYear { caption(day.year, palette) }
    if let parsha = day.parsha { caption(parsha, palette) }
  }

  /// Two in a row, at most six.
  private func changes(_ all: [String], _ palette: Palette) -> some View {
    let shown = Array(all.prefix(6))
    return VStack(alignment: .leading, spacing: 5) {
      ForEach(Array(stride(from: 0, to: shown.count, by: 2)), id: \.self) { i in
        HStack(spacing: 5) {
          tag(shown[i], palette)
          if i + 1 < shown.count { tag(shown[i + 1], palette) }
        }
      }
    }
  }

  private func tag(_ text: String, _ palette: Palette) -> some View {
    Text(text)
      .font(.system(size: 12, weight: .semibold))
      .foregroundColor(palette.special)
      .lineLimit(1)
      .minimumScaleFactor(0.7)
      .padding(.horizontal, 8)
      .padding(.vertical, 3)
      .background(RoundedRectangle(cornerRadius: 8).fill(palette.specialSurface))
  }

  private func caption(_ text: String, _ palette: Palette) -> some View {
    Text(text)
      .font(.system(size: 12))
      .foregroundColor(palette.secondary)
      .lineLimit(1)
      .minimumScaleFactor(0.7)
  }
}

struct TodayWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "TodayWidget", provider: TodayProvider()) { entry in
      TodayWidgetView(entry: entry).widgetURL(AppLink.calendar)
    }
    .configurationDisplayName("היום בלוח")
    .description("התאריך העברי, הפרשה ומה מיוחד היום בתפילה")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}
