import SwiftUI
import WidgetKit

/// Today's puzzle at a glance on the home screen and lock screen.
/// The app writes the day's progress into the shared App Group whenever the game screen changes.
struct DayStatus: Codable {
    var day: String          // "2026-11-29"
    var no: Int              // puzzle number
    var len: Int             // letters in today's station name
    var tier: String         // "easy" / "hard"
    var tries: Int           // guesses so far
    var done: Bool
    var won: Bool
    var name: String         // the answer, only once the game is over
    var streak: Int
    var nanDone: Bool        // today's 難読駅 played
    var nanScore: Int

    static let groupID = "group.com.mugyukobo.tsugiha"
    static func load() -> DayStatus? {
        guard let data = UserDefaults(suiteName: groupID)?.data(forKey: "status") else { return nil }
        return try? JSONDecoder().decode(DayStatus.self, from: data)
    }
    /// The game's day runs on Japan time, like the page.
    static var tokyo: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Tokyo")!; return c }
    static var todayKey: String {
        let f = DateFormatter(); f.calendar = tokyo; f.timeZone = tokyo.timeZone; f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }
    /// 0:00 in Japan, when the next puzzle starts
    static var nextPuzzle: Date { tokyo.startOfDay(for: Date().addingTimeInterval(86_400)) }
}

struct Entry: TimelineEntry {
    let date: Date
    let status: DayStatus?
    /// The saved status is from today (otherwise a new puzzle is waiting).
    var isToday: Bool { status?.day == DayStatus.todayKey }
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: Date(), status: nil) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: Date(), status: DayStatus.load()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let now = Date(), status = DayStatus.load()
        // show it now, and again just after midnight when the new puzzle starts
        let midnight = DayStatus.nextPuzzle.addingTimeInterval(5)
        completion(Timeline(entries: [Entry(date: now, status: status), Entry(date: midnight, status: status)], policy: .after(midnight)))
    }
}

private let green = Color(red: 0x1f / 255, green: 0x7a / 255, blue: 0x5c / 255)
private let amber = Color(red: 0xc9 / 255, green: 0x8a / 255, blue: 0x12 / 255)
/// The game's card colour (cream in light mode, dark slate in dark mode)
private let surface = Color(UIColor { $0.userInterfaceStyle == .dark
    ? UIColor(red: 0x1d / 255, green: 0x25 / 255, blue: 0x2f / 255, alpha: 1)
    : UIColor(red: 0xfb / 255, green: 0xfb / 255, blue: 0xf8 / 255, alpha: 1) })

struct TsugihaWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: Entry

    private var headline: String {
        guard let s = entry.status, entry.isToday else { return "今日の駅" }
        return s.done ? (s.won ? s.name : "また明日") : String(repeating: "？", count: max(1, s.len))
    }
    private var detail: String {
        guard let s = entry.status, entry.isToday else { return "新しい問題が出ています" }
        if s.done { return s.won ? "\(s.tries)回目で正解！" : "今日は残念…" }
        return s.tries == 0 ? "\(s.len)文字の駅・6回以内" : "\(s.tries) / 6 回目"
    }
    private var streak: Int { entry.status?.streak ?? 0 }
    /// The green band under the name: the streak on the small widget; on the medium one the streak
    /// is already on the right, so the band says where today stands.
    private var bandText: String {
        if family == .systemMedium {
            guard let s = entry.status, entry.isToday else { return "毎日1駅・6回以内" }
            return s.done ? (s.won ? "今日はクリア！" : "また明日") : "挑戦中 \(s.tries) / 6"
        }
        return streak > 0 ? "🔥 連続\(streak)日" : "毎日1駅"
    }

    var body: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text("ツギハ？").font(.caption2.bold())
                Text(headline).font(.headline).lineLimit(1)
                Text(detail).font(.caption2).lineLimit(1)
            }
        case .accessoryInline:
            Text("ツギハ？ \(headline)")
        case .systemMedium:
            HStack(spacing: 14) {
                sign
                VStack(alignment: .leading, spacing: 8) {
                    Label(streak > 0 ? "連続 \(streak)日" : "連続記録 0日", systemImage: "flame.fill").font(.subheadline.bold()).foregroundStyle(amber)
                    let nanToday = entry.isToday && (entry.status?.nanDone ?? false)
                    Label(nanToday ? "難読駅 \(entry.status?.nanScore ?? 0)/5" : "難読駅 5問が出題中", systemImage: "character.book.closed.fill").font(.subheadline)
                    if entry.isToday && (entry.status?.done ?? false) {
                        // counts down by itself on the home screen
                        HStack(spacing: 4) {
                            Text("次の問題まで")
                            Text(DayStatus.nextPuzzle, style: .timer).monospacedDigit()
                        }.font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text("タップして挑戦").font(.caption.bold()).foregroundStyle(green)
                    }
                }
                Spacer(minLength: 0)
            }
        default:
            sign
        }
    }

    /// The station-sign look of the game: name on top, a green line band below.
    private var sign: some View {
        VStack(spacing: 6) {
            HStack {
                Text("ツギハ？").font(.caption.bold())
                Spacer()
                if let s = entry.status, entry.isToday { Text("No.\(s.no)").font(.caption2.monospacedDigit()).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 0)
            Text(headline).font(.system(size: 30, weight: .black)).minimumScaleFactor(0.4).lineLimit(1)
            Text(detail).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            Spacer(minLength: 0)
            Text(bandText).font(.caption2.bold()).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 3).background(green, in: RoundedRectangle(cornerRadius: 4))
        }
    }
}

struct TsugihaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TsugihaToday", provider: Provider()) { entry in
            TsugihaWidgetView(entry: entry).containerBackground(for: .widget) { surface }
        }
        .configurationDisplayName("今日の駅")
        .description("今日の問題と連続記録を表示します。")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

@main
struct TsugihaWidgetBundle: WidgetBundle {
    var body: some Widget { TsugihaWidget() }
}
