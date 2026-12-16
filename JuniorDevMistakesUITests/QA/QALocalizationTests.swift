import XCTest

/// 언어마다 주요 화면을 돌며 번역 안 된 글 · 키 그대로 · 죽음을 잡는다.
/// 문구가 아니라 자리 · 종류 · 식별자로 찾는다.
final class QALocalizationTests: XCTestCase {
    var app: XCUIApplication!
    var problems: [String] = []
    var lang = ""

    override func setUp() { continueAfterFailure = true }

    func scan(_ screen: String) {
        qaShot(app, "\(lang)-\(screen)")
        var labels: [String] = []
        for q in [app.staticTexts, app.buttons, app.links, app.textViews, app.searchFields, app.navigationBars] {
            for e in q.allElementsBoundByIndex where e.exists {
                let l = e.label; if !l.isEmpty { labels.append(l) }
                if let p = e.placeholderValue, !p.isEmpty { labels.append(p) }
            }
        }
        let hangul = try! NSRegularExpression(pattern: "[가-힣]")
        let key = try! NSRegularExpression(pattern: "^[a-z][a-z0-9]*([._][a-z0-9]+)+$")
        let latinOnly = try! NSRegularExpression(pattern: "^[A-Za-z][A-Za-z ,.'!?:/&()-]{6,}$")
        for l in Set(labels) {
            let r = NSRange(l.startIndex..., in: l)
            if lang != "ko", hangul.firstMatch(in: l, range: r) != nil { problems.append("[\(lang)/\(screen)] 한글이 보임: \(l.prefix(80))") }
            if key.firstMatch(in: l, range: r) != nil, !["bookmark", "trash"].contains(l) { problems.append("[\(lang)/\(screen)] 키가 그대로: \(l)") }
            if lang == "ko", latinOnly.firstMatch(in: l, range: r) != nil, !["PRO", "Pro", "iCloud"].contains(where: { l == $0 }) {
                problems.append("[ko/\(screen)] 영어 문장이 보임(확인 필요): \(l.prefix(80))")
            }
        }
        print("QASCAN \(lang)/\(screen) labels=\(labels.count)")
    }

    func back() {
        let b = app.navigationBars.buttons["BackButton"]
        if b.exists { b.tap(); sleep(1) }
    }

    func walk(_ l: String, _ locale: String) {
        lang = l
        app = qaLaunch(lang: l, locale: locale)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "\(l): 첫 화면이 안 뜸")
        XCTAssertEqual(app.tabBars.firstMatch.buttons.count, 5, "\(l): 탭이 5개가 아님")
        scan("home")
        app.buttons.matching(qaPred("label BEGINSWITH '1., '")).firstMatch.tap(); sleep(2)
        scan("category")
        let row = app.buttons.matching(qaPred("label CONTAINS '#001,'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "\(l): 분야 목록이 안 뜸")
        row.tap(); sleep(2)
        scan("detail-top")
        app.swipeUp(); app.swipeUp(); sleep(1); scan("detail-mid")
        app.swipeUp(); app.swipeUp(); sleep(1); scan("detail-questions")
        let q1 = app.buttons.matching(qaPred("label BEGINSWITH 'Q1,'")).firstMatch
        if q1.exists { q1.tap(); sleep(2); scan("editor")
            app.navigationBars.allElementsBoundByIndex.last?.buttons.firstMatch.tap(); sleep(1) }
        back(); back()
        qaTab(app, 0)
        app.swipeUp(); sleep(1)
        let locked = app.buttons.matching(qaPred("label BEGINSWITH '4., '")).firstMatch
        if locked.exists { locked.tap(); sleep(3); scan("paywall")
            app.swipeUp(); sleep(1); scan("paywall-bottom")
            let x = app.buttons["xmark.circle.fill"]
            if x.exists { x.tap() } else { app.swipeDown(velocity: .fast) }
            sleep(1) }
        for i in 1...4 { qaTab(app, i); sleep(1); scan("tab\(i)") }
        app.swipeUp(); sleep(1); scan("settings-bottom")
        app.swipeUp(); sleep(1); scan("settings-bottom2")
        XCTAssertEqual(app.state, .runningForeground, "\(l): 앱이 죽음")
        for p in problems { print("QAPROBLEM " + p) }
        XCTAssertTrue(problems.isEmpty, "\(l): 번역 문제 \(problems.count)건 — QAPROBLEM 줄 참고")
    }

    func test_ko() { walk("ko", "ko_KR") }
    func test_enUS() { walk("en-US", "en_US") }
}
