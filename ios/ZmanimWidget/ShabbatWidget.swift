import SwiftUI
import WidgetKit

// The coming Shabbat or Yom Tov: candle lighting and the end.

struct ShabbatEntry: TimelineEntry {
  let date: Date
  let place: String
  let holyDay: HolyDay?
}

struct ShabbatProvider: TimelineProvider {
  private func entries(from now: Date) -> [ShabbatEntry] {
    let all: [HolyDay] = SharedContent.list("holyDays")
    let coming = all.filter { $0.endDate > now }
    let place = SharedContent.place
    // Each one is shown from the end of the one before it.
    var result: [ShabbatEntry] = []
    var start = now
    for holyDay in coming {
      result.append(ShabbatEntry(date: start, place: place, holyDay: holyDay))
      start = holyDay.endDate
    }
    result.append(ShabbatEntry(date: start, place: place, holyDay: nil))
    return result
  }

  func placeholder(in context: Context) -> ShabbatEntry {
    let now = Date().timeIntervalSince1970 * 1000
    let candles = Zman(label: "הדלקת נרות", time: now)
    let end = Zman(label: "צאת השבת", time: now + 90_000_000)
    return ShabbatEntry(
      date: Date(),
      place: "ירושלים",
      holyDay: HolyDay(
        title: "שבת", date: "", main: [candles, end], times: [candles, end], end: end.time))
  }

  func getSnapshot(in context: Context, completion: @escaping (ShabbatEntry) -> Void) {
    let entry = entries(from: Date())[0]
    completion(entry.holyDay == nil && context.isPreview ? placeholder(in: context) : entry)
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<ShabbatEntry>) -> Void) {
    completion(Timeline(entries: entries(from: Date()), policy: .atEnd))
  }
}

struct ShabbatWidgetView: View {
  let entry: ShabbatEntry
  @Environment(\.widgetFamily) private var family

  var body: some View {
    Board { palette in
      if let holyDay = entry.holyDay {
        if family == .systemMedium {
          WideBoard(palette: palette) {
            title(holyDay)
            caption(holyDay.date, palette)
            caption(entry.place, palette)
          } details: {
            ForEach(holyDay.times, id: \.self) { ZmanRow(zman: $0) }
          }
        } else {
          VStack(spacing: 6) {
            title(holyDay)
            VStack(spacing: 4) {
              ForEach(holyDay.main, id: \.self) { ZmanRow(zman: $0) }
            }
            caption(entry.place, palette)
          }
        }
      } else {
        OpenTheApp()
      }
    }
  }

  private func title(_ holyDay: HolyDay) -> some View {
    Text(holyDay.title)
      .font(.system(size: 19, weight: .heavy))
      .multilineTextAlignment(.center)
      .lineLimit(2)
      .minimumScaleFactor(0.7)
  }

  private func caption(_ text: String, _ palette: Palette) -> some View {
    Text(text).font(.system(size: 12)).foregroundColor(palette.secondary).lineLimit(1)
  }
}

struct ShabbatWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "ShabbatWidget", provider: ShabbatProvider()) { entry in
      ShabbatWidgetView(entry: entry).widgetURL(AppLink.calendar)
    }
    .configurationDisplayName("שבת וחג")
    .description("הדלקת נרות וצאת השבת או החג, לפי העיר והמנהג שבחרתם")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}
