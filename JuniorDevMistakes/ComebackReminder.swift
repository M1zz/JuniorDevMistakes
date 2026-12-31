import SwiftUI
import UserNotifications

/// 평일 아침 정한 시각에 아직 안 읽은 실수 하나를 보내는 알림 — 기기 안에서만 예약한다(서버 없음). 무료 기능이라 요금제 게이트가 없다.
/// 날마다 다른 실수라 앞으로 평일 10일을 하나씩 예약한다(64개 한도 안). 체크하지 않은 것 가운데 지금 열 수 있는 것만, 번호 순으로.
/// 다 읽었으면 보내지 않는다. 앱이 뒤로 갈 때 · 설정이 바뀔 때 다시 채운다. 누르면 그 실수 화면을 연다 (→ MistakeRouter).
enum ComebackReminder {
    static let onKey = "comeback.on"
    /// 자정부터 센 분.
    static let timeKey = "comeback.minutes"
    static let defaultMinutes = 8 * 60 + 30
    static let days = 10
    static let idPrefix = "comeback.weekday."
    static let mistakeKey = "mistake"
    /// 읽은(체크한) 실수. 앱이 켜질 때 넣는다.
    @MainActor static weak var checklist: ChecklistManager?

    /// `now` 뒤로 평일(월~금) 그 시각을 차례로 `count` 개.
    static func weekdayFires(after now: Date, minutes: Int, count: Int, calendar: Calendar = .current) -> [Date] {
        var fires: [Date] = []
        var cursor = now
        while fires.count < count,
              let next = calendar.nextDate(after: cursor, matching: DateComponents(hour: minutes / 60, minute: minutes % 60),
                                           matchingPolicy: .nextTime) {
            cursor = next
            let weekday = calendar.component(.weekday, from: next)
            if (2...6).contains(weekday) { fires.append(next) }
        }
        return fires
    }

    /// 보낼 실수들 — 체크하지 않았고 열 수 있는 것, 번호 순.
    static func queue(checked: Set<Int>, premium: Bool) -> [MistakeItem] {
        allCategories
            .filter { premium || $0.id < StoreKitManager.freeCategoryLimit }
            .flatMap(\.items)
            .filter { !checked.contains($0.id) }
            .sorted { $0.id < $1.id }
    }

    /// 켜져 있으면 앞으로 평일 10일을 다시 채우고, 꺼져 있으면 지운다.
    @MainActor static func refresh() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: (0..<days).map { idPrefix + "\($0)" })
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: onKey) else { return }
        let minutes = defaults.object(forKey: timeKey) as? Int ?? defaultMinutes
        let items = queue(checked: checklist?.checkedItems ?? [], premium: defaults.bool(forKey: "isPremiumUnlocked"))

        let calendar = Calendar.current
        for (n, (fire, item)) in zip(weekdayFires(after: .now, minutes: minutes, count: days, calendar: calendar), items).enumerated() {
            let content = UNMutableNotificationContent()
            content.title = String(localized: "오늘의 실수 \(item.numberString)")
            content.body = item.mistake
            content.sound = .default
            content.userInfo = [mistakeKey: item.id]
            let when = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            center.add(UNNotificationRequest(identifier: idPrefix + "\(n)", content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }
}

/// 알림을 누르면 그 실수를 연다. 앱이 앞에 있어도 배너를 보인다.
final class ComebackReminderDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = ComebackReminderDelegate()

    /// `@MainActor` 가 없으면 끝났다는 답이 메인 밖에서 나가 UIKit 이 앱을 멈춘다(알림을 누르면 꺼짐).
    @MainActor
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard let id = response.notification.request.content.userInfo[ComebackReminder.mistakeKey] as? Int else { return }
        await MainActor.run { MistakeRouter.shared.mistakeID = id }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

/// 설정의 스위치 하나 + 시각. 처음 켤 때 권한을 묻고, 막혀 있으면 설정 앱으로 가는 한 줄을 보인다.
struct ComebackReminderRows: View {
    let title: LocalizedStringKey
    @AppStorage(ComebackReminder.onKey) private var on = false
    @AppStorage(ComebackReminder.timeKey) private var minutes = ComebackReminder.defaultMinutes
    @State private var denied = false

    var body: some View {
        Toggle(title, isOn: $on)
            .onChange(of: on) { _, isOn in
                guard isOn else { return ComebackReminder.refresh() }
                Task {
                    let granted = (try? await UNUserNotificationCenter.current()
                        .requestAuthorization(options: [.alert, .sound])) ?? false
                    denied = !granted
                    if !granted { on = false }
                    ComebackReminder.refresh()
                }
            }
            .task {
                let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
                denied = on && status == .denied
            }
        if on {
            DatePicker("시간", selection: time, displayedComponents: .hourAndMinute)
        }
        if denied {
            Button("알림이 꺼져 있어요. 설정에서 켜 주세요.") {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
            .font(.body)
        }
    }

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        } set: { date in
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            minutes = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            ComebackReminder.refresh()
        }
    }
}
