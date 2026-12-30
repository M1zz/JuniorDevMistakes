import XCTest
import LeeoKit
@testable import JuniorDevMistakes

/// 앱이 파는 것은 실수 100개의 글이다. 글이 빠지거나 번호가 어긋나면 내면 안 된다.
@MainActor
final class MistakeContentTests: XCTestCase {

    func testHundredMistakesInTenCategories() {
        XCTAssertEqual(allCategories.count, 10)
        for category in allCategories {
            XCTAssertEqual(category.items.count, 10, "카테고리 \(category.id) 의 항목 수")
            XCTAssertFalse(category.title.isEmpty)
        }
        let ids = allCategories.flatMap(\.items).map(\.id)
        XCTAssertEqual(ids, Array(1...100), "번호는 1~100 이 차례로 한 번씩")
    }

    func testEveryMistakeHasAllParts() {
        for item in allCategories.flatMap(\.items) {
            XCTAssertFalse(item.mistake.isEmpty, "\(item.numberString) 제목")
            XCTAssertFalse(item.situation.isEmpty, "\(item.numberString) 상황")
            XCTAssertFalse(item.action.isEmpty, "\(item.numberString) 할 일")
            XCTAssertFalse(item.growth.isEmpty, "\(item.numberString) 성장")
            XCTAssertFalse(item.retroQuestions.isEmpty, "\(item.numberString) 회고 질문")
            XCTAssertTrue(item.retroQuestions.allSatisfy { !$0.isEmpty }, "\(item.numberString) 빈 회고 질문")
        }
    }

    /// 어느 언어로 열어도 실수 글이 그 언어로 나온다. 한국어도 표에 있어야 한다:
    /// 표에 없으면 코드의 원문이 아니라 개발 언어(영어) 글이 나온다.
    func testEveryLanguageHasEveryMistakeText() throws {
        let parts = ["mistake", "situation", "action", "growth", "retro.1", "retro.2", "retro.3", "retro.4"]
        let missing = "\u{0}missing"
        let languages = Bundle.main.localizations.filter { $0 != "Base" }
        XCTAssertTrue(languages.contains("ko"))
        XCTAssertGreaterThan(languages.count, 1)
        for language in languages {
            let path = try XCTUnwrap(Bundle.main.path(forResource: language, ofType: "lproj"), language)
            let bundle = try XCTUnwrap(Bundle(path: path), language)
            var gaps: [String] = []
            for id in 1...100 {
                for part in parts {
                    let key = String(format: "mistake.%03d.", id) + part
                    if bundle.localizedString(forKey: key, value: missing, table: "Mistakes") == missing {
                        gaps.append(key)
                    }
                }
            }
            XCTAssertTrue(gaps.isEmpty, "\(language) 에 없는 글 \(gaps.count)개: \(gaps.prefix(5))")
        }
    }

    func testSpecIsReleasable() {
        XCTAssertTrue(LeeoPreflight.audit(JuniorDevMistakesSpec.self).isReleasable)
    }
}

// MARK: - 오늘의 실수 (위젯 · Siri)

final class DailyMistakeTests: XCTestCase {
    /// 무료 카테고리 안에서 하루에 하나, 날마다 바뀐다.
    func testOneFreeMistakePerDay() {
        let start = Calendar.current.startOfDay(for: .now)
        let ids = (0..<30).map { DailyMistake.item(on: Calendar.current.date(byAdding: .day, value: $0, to: start)!).id }
        XCTAssertEqual(Set(ids).count, 30)
        XCTAssertTrue(ids.allSatisfy { $0 <= 30 })
        XCTAssertEqual(DailyMistake.item(on: start).id, DailyMistake.item(on: start.addingTimeInterval(3600 * 20)).id)
    }

    /// 위젯 주소는 그 실수를 가리키고, 요금제 주소는 건드리지 않는다.
    func testWidgetLink() {
        XCTAssertEqual(DailyMistake.id(from: DailyMistake.url(12)), 12)
        XCTAssertNil(DailyMistake.id(from: URL(string: "com.leeo.juniordevmistakes://paywall")!))
    }
}
