import XCTest

/// 만든 것 · 지운 것이 앱을 강제로 끄고 다시 켠 뒤에도 그대로인가 (한국어 고정)
final class QAPersistenceTests: XCTestCase {
    var app: XCUIApplication!
    override func setUp() { continueAfterFailure = false; app = qaLaunch() }
    override func tearDown() {
        if let r = testRun, r.failureCount > 0 { qaDump(app, "FAIL-\(name)") }
    }
    func relaunch() { app.terminate(); sleep(1); qaLaunch(app, relaunch: true) }

    func test01_experienceSurvivesRelaunch() {
        qaOpenMistake(app, category: 2, "011")
        if app.buttons["경험 완료"].exists { app.buttons["경험 완료"].tap(); sleep(1) }
        app.buttons["이 실수 경험했어요"].tap(); sleep(2)
        let n = qaHomeCount(app)
        relaunch()
        XCTAssertEqual(qaHomeCount(app), n, "다시 켠 뒤 경험 수가 다름")
        qaOpenCategory(app, 2)
        XCTAssertTrue(app.buttons.matching(qaPred("label BEGINSWITH '선택됨, #011,'")).firstMatch.waitForExistence(timeout: 5), "다시 켠 뒤 #011 체크가 풀림")
        // 풀기 → 다시 켜도 풀려 있어야
        qaOpenMistake(app, category: 2, "011")
        app.buttons["경험 완료"].tap(); sleep(2)
        relaunch()
        qaOpenCategory(app, 2)
        XCTAssertTrue(qaMistakeRow(app, "011").waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons.matching(qaPred("label BEGINSWITH '선택됨, #011,'")).firstMatch.exists, "푼 체크가 다시 켜니 되살아남")
    }

    func test02_reflectionSurvivesRelaunchAndDeleteToo() {
        let text = "QA저장 \(Int.random(in: 1000...9999))"
        qaOpenMistake(app, category: 2, "012")
        let q2 = app.buttons.matching(qaPred("label BEGINSWITH 'Q2,'")).firstMatch
        qaScrollTo(app, q2); q2.tap(); sleep(2)
        app.textViews.firstMatch.typeText(text)
        app.buttons["저장"].tap(); sleep(2)
        relaunch()
        qaTab(app, 2)
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 5), "다시 켠 뒤 회고 일지에 답이 없음")
        qaOpenMistake(app, category: 2, "012")
        qaScrollTo(app, app.staticTexts[text])
        XCTAssertTrue(app.staticTexts[text].exists, "다시 켠 뒤 상세에 답이 없음")
        app.buttons.matching(identifier: "trash").firstMatch.tap(); sleep(1)
        if app.alerts.count > 0 || app.sheets.count > 0 { app.buttons.matching(qaPred("label == '삭제'")).allElementsBoundByIndex.last?.tap(); sleep(1) }
        sleep(1)
        relaunch()
        qaTab(app, 2)
        sleep(2)
        XCTAssertFalse(app.staticTexts[text].exists, "지운 답이 다시 켜니 되살아남")
    }

    func test03_bookmarkSurvivesRelaunch() {
        let title = "로그 없이 문제를 추측으로 해결하려 한다"
        qaOpenMistake(app, category: 2, "013")
        let shown = app.staticTexts.matching(qaPred("label BEGINSWITH '#013'")).firstMatch.exists
        XCTAssertTrue(shown)
        let realTitle = app.staticTexts.element(boundBy: 0).label
        _ = realTitle; _ = title
        if app.buttons["bookmark.fill"].exists { app.buttons["bookmark.fill"].tap(); sleep(1) }
        app.buttons["bookmark"].tap(); sleep(2)
        relaunch()
        qaTab(app, 3)
        XCTAssertFalse(app.staticTexts["북마크한 항목이 없습니다"].exists, "다시 켠 뒤 북마크가 비어 있음")
        qaOpenMistake(app, category: 2, "013")
        XCTAssertTrue(app.buttons["bookmark.fill"].exists, "다시 켠 뒤 북마크 표시가 꺼짐")
        app.buttons["bookmark.fill"].tap(); sleep(2)
        relaunch()
        qaOpenMistake(app, category: 2, "013")
        XCTAssertTrue(app.buttons["bookmark"].exists, "푼 북마크가 다시 켜니 되살아남")
    }

    func test04_onboardingNotShownAgain() {
        app.terminate(); sleep(1); app.launch(); sleep(4)
        XCTAssertFalse(app.buttons["건너뛰기"].exists, "다시 켤 때마다 온보딩이 뜸")
    }
}
