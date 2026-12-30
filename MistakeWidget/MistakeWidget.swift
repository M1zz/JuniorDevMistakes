//
//  MistakeWidget.swift
//  MistakeWidget
//
//  홈 · 잠금 화면에 오늘의 실수 하나를 띄운다. 누르면 앱이 그 실수를 연다.
//  무료로 열린 카테고리에서 날짜로 고르므로(→ DailyMistake) 앱과 주고받는 자료가 없다.
//

import SwiftUI
import WidgetKit

struct MistakeEntry: TimelineEntry {
    let date: Date
    let item: MistakeItem
}

struct MistakeProvider: TimelineProvider {
    func placeholder(in context: Context) -> MistakeEntry { entry(.now) }

    func getSnapshot(in context: Context, completion: @escaping (MistakeEntry) -> Void) { completion(entry(.now)) }

    /// 자정마다 다음 실수로. 이레치를 미리 준다.
    func getTimeline(in context: Context, completion: @escaping (Timeline<MistakeEntry>) -> Void) {
        let today = Calendar.current.startOfDay(for: .now)
        let days = (0..<7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: today) }
        completion(Timeline(entries: days.map(entry), policy: .atEnd))
    }

    private func entry(_ date: Date) -> MistakeEntry { MistakeEntry(date: date, item: DailyMistake.item(on: date)) }
}

struct MistakeWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let item: MistakeItem

    /// 앱의 AppTheme.accentText 와 같은 산호색 — 밝은 화면 5.4:1.
    private static let accent = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.94, green: 0.42, blue: 0.42, alpha: 1)
            : UIColor(red: 0.75, green: 0.23, blue: 0.23, alpha: 1)
    })

    var body: some View {
        Group {
            if family == .accessoryRectangular {
                Text(item.mistake)
                    .font(.system(.headline, design: .rounded))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .dynamicTypeSize(.large)
            } else {
                home
            }
        }
        .containerBackground(Color(.systemBackground), for: .widget)
        .widgetURL(DailyMistake.url(item.id))
    }

    /// 글자를 줄이지 않는다. 다 들어가지 않으면 덜 중요한 것부터 뺀다: 대신 할 일(먼저 두 줄로 줄이고, 그다음 뺀다), 그다음 이름표.
    private var home: some View {
        ViewThatFits(in: .vertical) {
            if family != .systemSmall {
                card(showsLabel: true, actionLines: nil)
                card(showsLabel: true, actionLines: 2)
            }
            card(showsLabel: true, actionLines: 0)
            card(showsLabel: false, actionLines: 0)
            Text(item.mistake)
                .font(.system(.headline, design: .rounded))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .dynamicTypeSize(.large)
    }

    /// actionLines: nil 이면 대신 할 일을 끝까지, 0 이면 뺀다
    private func card(showsLabel: Bool, actionLines: Int?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if showsLabel {
                Text("오늘의 실수")
                    .font(.system(.body, design: .rounded, weight: .semibold))
                    .foregroundStyle(Self.accent)
                    .fixedSize(horizontal: false, vertical: true)
                    .widgetAccentable()
            }
            Text(item.mistake)
                .font(.system(.headline, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)
            if actionLines != 0 {
                Text(item.action)
                    .font(.system(.body, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(actionLines)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

@main
struct MistakeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MistakeWidget", provider: MistakeProvider()) { entry in
            MistakeWidgetView(item: entry.item)
        }
        .configurationDisplayName("오늘의 실수")
        .description("실수 하나와 대신 할 일을 날마다 홈 화면에서 봐요.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }
}

#Preview(as: .systemMedium) {
    MistakeWidget()
} timeline: {
    MistakeEntry(date: .now, item: DailyMistake.item(on: .now))
}
