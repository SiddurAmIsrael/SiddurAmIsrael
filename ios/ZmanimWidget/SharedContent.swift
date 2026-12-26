import SwiftUI
import WidgetKit

// What the app writes into the shared storage (see zmanim_widget.dart), and the
// look that all the widgets have in common.

private let appGroup = "group.com.sidduramisrael.app"

struct Zman: Decodable, Hashable {
  let label: String
  /// Milliseconds since 1970.
  let time: Double

  var date: Date { Date(timeIntervalSince1970: time / 1000) }

  var clock: String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_GB")
    formatter.dateFormat = "H:mm"
    formatter.timeZone = SharedContent.timeZone
    return formatter.string(from: date)
  }
}

struct HolyDay: Decodable {
  let title: String
  let date: String
  let main: [Zman]
  let times: [Zman]
  let end: Double

  var endDate: Date { Date(timeIntervalSince1970: end / 1000) }
}

struct HebrewDay: Decodable {
  let start: Double
  let weekday: String
  let date: String
  let year: String
  let parsha: String?
  let special: String?
  let changes: [String]

  var startDate: Date { Date(timeIntervalSince1970: start / 1000) }
}

enum SharedContent {
  static func list<T: Decodable>(_ key: String) -> [T] {
    let stored = UserDefaults(suiteName: appGroup)?.string(forKey: key) ?? "[]"
    return (try? JSONDecoder().decode([T].self, from: Data(stored.utf8))) ?? []
  }

  /// The clock of the chosen city, or that of the phone.
  static var timeZone: TimeZone {
    let name = UserDefaults(suiteName: appGroup)?.string(forKey: "timeZone") ?? ""
    return TimeZone(identifier: name) ?? .current
  }

  static var place: String {
    UserDefaults(suiteName: appGroup)?.string(forKey: "place") ?? ""
  }
}

/// The links that `ZmanimWidget.taps` reads in the app.
enum AppLink {
  static let zmanim = URL(string: "siddur://zmanim?homeWidget")
  static let calendar = URL(string: "siddur://calendar?homeWidget")
}

struct Palette {
  let isDark: Bool

  private static func rgb(_ red: Double, _ green: Double, _ blue: Double) -> Color {
    Color(red: red / 255, green: green / 255, blue: blue / 255)
  }

  var background: Color { isDark ? Self.rgb(11, 17, 32) : .white }
  var primary: Color { isDark ? Self.rgb(169, 193, 247) : Self.rgb(16, 42, 99) }
  var secondary: Color { isDark ? Self.rgb(163, 177, 207) : Self.rgb(79, 97, 140) }
  var line: Color { isDark ? Self.rgb(42, 54, 84) : Self.rgb(213, 221, 238) }
  var special: Color { isDark ? Self.rgb(240, 190, 130) : Self.rgb(138, 75, 8) }
  var specialSurface: Color { isDark ? Self.rgb(56, 40, 22) : Self.rgb(253, 240, 224) }
}

/// The background, the colours and the direction of a home-screen widget.
struct Board<Content: View>: View {
  @Environment(\.colorScheme) private var colorScheme
  @ViewBuilder let content: (Palette) -> Content

  var body: some View {
    let palette = Palette(isDark: colorScheme == .dark)
    let styled = content(palette)
      .foregroundColor(palette.primary)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .environment(\.layoutDirection, .rightToLeft)
    if #available(iOS 17.0, *) {
      styled.containerBackground(palette.background, for: .widget)
    } else {
      styled.padding(14).background(palette.background)
    }
  }
}

/// The wide widget: a summary on the right and details on the left.
struct WideBoard<Summary: View, Details: View>: View {
  let palette: Palette
  @ViewBuilder let summary: Summary
  @ViewBuilder let details: Details

  var body: some View {
    HStack(spacing: 12) {
      VStack(spacing: 3) { summary }
        .multilineTextAlignment(.center)
        .frame(width: 116)
      Rectangle().fill(palette.line).frame(width: 1)
      VStack(alignment: .leading, spacing: 5) { details }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
  }
}

struct ZmanRow: View {
  let zman: Zman

  var body: some View {
    HStack(spacing: 6) {
      Text(zman.label).lineLimit(1).minimumScaleFactor(0.7)
      Spacer(minLength: 4)
      Text(zman.clock).fontWeight(.heavy).monospacedDigit().fixedSize()
    }
    .font(.system(size: 14))
  }
}

/// When the two weeks that the app prepared are over.
struct OpenTheApp: View {
  var body: some View {
    Text("פתחו את הסידור לעדכון")
      .font(.system(size: 15, weight: .semibold))
      .multilineTextAlignment(.center)
  }
}
