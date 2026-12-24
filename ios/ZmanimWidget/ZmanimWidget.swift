import SwiftUI
import WidgetKit

// The next halachic time, and the one after it. The app writes the times of
// the coming two weeks into the shared storage (see zmanim_widget.dart).

private let appGroup = "group.com.sidduramisrael.app"

struct Zman: Decodable {
  let label: String
  /// Milliseconds since 1970.
  let time: Double

  var date: Date { Date(timeIntervalSince1970: time / 1000) }
}

struct ZmanimEntry: TimelineEntry {
  let date: Date
  let next: Zman?
  let after: Zman?
}

struct ZmanimProvider: TimelineProvider {
  private func entries(from now: Date) -> [ZmanimEntry] {
    let stored = UserDefaults(suiteName: appGroup)?.string(forKey: "zmanim") ?? "[]"
    let all = (try? JSONDecoder().decode([Zman].self, from: Data(stored.utf8))) ?? []
    let coming = all.filter { $0.date > now }
    guard !coming.isEmpty else {
      return [ZmanimEntry(date: now, next: nil, after: nil)]
    }
    // Each entry starts when the time before it has passed.
    var result = coming.indices.prefix(60).map { i in
      ZmanimEntry(
        date: i == 0 ? now : coming[i - 1].date,
        next: coming[i],
        after: i + 1 < coming.count ? coming[i + 1] : nil)
    }
    if coming.count <= 60, let last = coming.last {
      result.append(ZmanimEntry(date: last.date, next: nil, after: nil))
    }
    return result
  }

  func placeholder(in context: Context) -> ZmanimEntry {
    let now = Date().timeIntervalSince1970 * 1000
    return ZmanimEntry(
      date: Date(),
      next: Zman(label: "שקיעת החמה", time: now + 3_600_000),
      after: Zman(label: "צאת הכוכבים", time: now + 4_680_000))
  }

  func getSnapshot(in context: Context, completion: @escaping (ZmanimEntry) -> Void) {
    let entry = entries(from: Date())[0]
    completion(entry.next == nil && context.isPreview ? placeholder(in: context) : entry)
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<ZmanimEntry>) -> Void) {
    completion(Timeline(entries: entries(from: Date()), policy: .atEnd))
  }
}

struct ZmanimWidgetView: View {
  let entry: ZmanimEntry
  @Environment(\.colorScheme) private var colorScheme

  private var isDark: Bool { colorScheme == .dark }
  private var background: Color {
    isDark ? Color(red: 11 / 255, green: 17 / 255, blue: 32 / 255) : .white
  }
  private var primary: Color {
    isDark
      ? Color(red: 169 / 255, green: 193 / 255, blue: 247 / 255)
      : Color(red: 16 / 255, green: 42 / 255, blue: 99 / 255)
  }
  private var secondary: Color {
    isDark
      ? Color(red: 163 / 255, green: 177 / 255, blue: 207 / 255)
      : Color(red: 79 / 255, green: 97 / 255, blue: 140 / 255)
  }

  private func clock(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_GB")
    formatter.dateFormat = "HH:mm"
    return formatter.string(from: date)
  }

  private var content: some View {
    VStack(spacing: 2) {
      if let next = entry.next {
        Text(next.label)
          .font(.system(size: 16, weight: .bold))
          .multilineTextAlignment(.center)
          .lineLimit(2)
          .minimumScaleFactor(0.8)
        Text(clock(next.date))
          .font(.system(size: 34, weight: .heavy))
        if let after = entry.after {
          Text("\(after.label) \(clock(after.date))")
            .font(.system(size: 13))
            .foregroundColor(secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
      } else {
        Text("פתחו את הסידור לעדכון הזמנים")
          .font(.system(size: 15, weight: .semibold))
          .multilineTextAlignment(.center)
      }
    }
    .foregroundColor(primary)
    .environment(\.layoutDirection, .rightToLeft)
  }

  var body: some View {
    if #available(iOS 17.0, *) {
      content.containerBackground(background, for: .widget)
    } else {
      content
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(background)
    }
  }
}

@main
struct ZmanimWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "ZmanimWidget", provider: ZmanimProvider()) { entry in
      ZmanimWidgetView(entry: entry)
    }
    .configurationDisplayName("הזמן הבא")
    .description("הזמן ההלכתי הבא לפי המיקום שבחרתם")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}
