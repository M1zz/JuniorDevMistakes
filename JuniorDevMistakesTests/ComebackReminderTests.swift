import XCTest
@testable import JuniorDevMistakes

/// 평일 아침 실수 알림 — 주말은 건너뛰고, 읽은 것과 잠긴 것은 보내지 않는다.
final class ComebackReminderTests: XCTestCase {
    func testSkipsTheWeekend() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        // 2026-12-18 금요일 오전 9시 — 오늘 8시 반은 지났다.
        let friday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 9))!
        let fires = ComebackReminder.weekdayFires(after: friday, minutes: 8 * 60 + 30, count: 2, calendar: calendar)
        XCTAssertEqual(fires, [
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 8, minute: 30))!,
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 8, minute: 30))!,
        ])
    }

    func testQueueSkipsReadAndLocked() {
        let free = ComebackReminder.queue(checked: [], premium: false)
        XCTAssertFalse(free.isEmpty)
        let lockedIDs = Set(allCategories.filter { $0.id >= StoreKitManager.freeCategoryLimit }.flatMap(\.items).map(\.id))
        XCTAssertTrue(free.allSatisfy { !lockedIDs.contains($0.id) })
        let first = free[0].id
        XCTAssertNotEqual(ComebackReminder.queue(checked: [first], premium: false).first?.id, first)
        XCTAssertEqual(ComebackReminder.queue(checked: [], premium: true).count, allCategories.flatMap(\.items).count)
    }
}
