import SwiftUI
import WidgetKit

// The next halachic time and those after it, on the home and lock screens.

struct ZmanimEntry: TimelineEntry {
  let date: Date
  let place: String
  /// The next time first; empty when nothing is left.
  let coming: [Zman]
}

struct ZmanimProvider: TimelineProvider {
  /// The next one and the five after it, which fill the wide widget.
  private static let shown = 6

  private func entries(from now: Date) -> [ZmanimEntry] {
    let all: [Zman] = SharedContent.list("zmanim")
    let coming = all.filter { $0.date > now }
    let place = SharedContent.place
    guard !coming.isEmpty else {
      return [ZmanimEntry(date: now, place: place, coming: [])]
    }
    // Each entry starts when the time before it has passed.
    var result = coming.indices.prefix(60).map { i in
      ZmanimEntry(
        date: i == 0 ? now : coming[i - 1].date,
        place: place,
        coming: Array(coming[i...].prefix(Self.shown)))
    }
    if coming.count <= 60, let last = coming.last {
      result.append(ZmanimEntry(date: last.date, place: place, coming: []))
    }
    return result
  }

  func placeholder(in context: Context) -> ZmanimEntry {
    let now = Date().timeIntervalSince1970 * 1000
    let names = ["סוף זמן ק״ש", "סוף זמן תפילה", "חצות היום", "מנחה גדולה", "שקיעת החמה", "צאת הכוכבים"]
    return ZmanimEntry(
      date: Date(),
      place: "ירושלים",
      coming: names.enumerated().map { i, name in
        Zman(label: name, time: now + Double(i + 1) * 3_600_000)
      })
  }

  func getSnapshot(in context: Context, completion: @escaping (ZmanimEntry) -> Void) {
    let entry = entries(from: Date())[0]
    completion(entry.coming.isEmpty && context.isPreview ? placeholder(in: context) : entry)
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<ZmanimEntry>) -> Void) {
    completion(Timeline(entries: entries(from: Date()), policy: .atEnd))
  }
}

struct ZmanimWidgetView: View {
  let entry: ZmanimEntry
  @Environment(\.widgetFamily) private var family

  var body: some View {
    if #available(iOS 16.0, *), let lockScreen = LockScreenZman(family: family, coming: entry.coming) {
      lockScreen
    } else {
      Board { palette in
        if let next = entry.coming.first {
          if family == .systemMedium {
            WideBoard(palette: palette) {
              headline(next, palette)
              caption(entry.place, palette)
            } details: {
              ForEach(entry.coming.dropFirst(), id: \.self) { ZmanRow(zman: $0) }
            }
          } else {
            VStack(spacing: 2) {
              headline(next, palette)
              if entry.coming.count > 1 {
                caption("\(entry.coming[1].label) \(entry.coming[1].clock)", palette)
              }
              caption(entry.place, palette).padding(.top, 5)
            }
          }
        } else {
          OpenTheApp()
        }
      }
    }
  }

  @ViewBuilder
  private func headline(_ next: Zman, _ palette: Palette) -> some View {
    Text(next.label)
      .font(.system(size: 16, weight: .bold))
      .multilineTextAlignment(.center)
      .lineLimit(2)
      .minimumScaleFactor(0.8)
    Text(next.clock)
      .font(.system(size: 34, weight: .heavy))
      .monospacedDigit()
  }

  private func caption(_ text: String, _ palette: Palette) -> some View {
    Text(text)
      .font(.system(size: 12))
      .foregroundColor(palette.secondary)
      .lineLimit(1)
      .minimumScaleFactor(0.7)
  }
}

/// The next time on the lock screen. Nil for the home-screen sizes.
@available(iOS 16.0, *)
struct LockScreenZman: View {
  let family: WidgetFamily
  let coming: [Zman]

  init?(family: WidgetFamily, coming: [Zman]) {
    guard [.accessoryInline, .accessoryCircular, .accessoryRectangular].contains(family) else {
      return nil
    }
    self.family = family
    self.coming = coming
  }

  var body: some View {
    if #available(iOS 17.0, *) {
      content.containerBackground(.clear, for: .widget)
    } else {
      content
    }
  }

  @ViewBuilder
  private var content: some View {
    if let next = coming.first {
      switch family {
      case .accessoryInline:
        Text("\(next.label) \(next.clock)")
      case .accessoryCircular:
        ZStack {
          AccessoryWidgetBackground()
          VStack(spacing: 0) {
            Text(next.label)
              .font(.system(size: 10, weight: .semibold))
              .multilineTextAlignment(.center)
              .lineLimit(2)
              .minimumScaleFactor(0.6)
            Text(next.clock)
              .font(.system(size: 17, weight: .bold))
              .monospacedDigit()
              .minimumScaleFactor(0.8)
          }
          .padding(5)
        }
      default:
        VStack(alignment: .leading, spacing: 0) {
          Text(next.label).font(.system(size: 14, weight: .semibold)).lineLimit(1)
          Text(next.clock).font(.system(size: 22, weight: .heavy)).monospacedDigit()
          if coming.count > 1 {
            Text("\(coming[1].label) \(coming[1].clock)")
              .font(.system(size: 12))
              .lineLimit(1)
              .minimumScaleFactor(0.8)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.layoutDirection, .rightToLeft)
      }
    } else {
      Text("פתחו את הסידור")
    }
  }
}

struct ZmanimWidget: Widget {
  private var families: [WidgetFamily] {
    if #available(iOS 16.0, *) {
      return [.systemSmall, .systemMedium, .accessoryInline, .accessoryCircular, .accessoryRectangular]
    }
    return [.systemSmall, .systemMedium]
  }

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "ZmanimWidget", provider: ZmanimProvider()) { entry in
      ZmanimWidgetView(entry: entry).widgetURL(AppLink.zmanim)
    }
    .configurationDisplayName("הזמן הבא")
    .description("הזמן ההלכתי הבא לפי המיקום שבחרתם")
    .supportedFamilies(families)
  }
}
