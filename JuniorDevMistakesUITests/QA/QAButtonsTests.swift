import XCTest

/// 주요 화면의 누를 수 있는 것을 하나씩 눌러 반응 없음 · 죽음 · 막다른 화면을 잡는다 (한국어 고정).
/// 결제 확정 · 데이터 전체 삭제 · 바깥 링크는 누르기 전까지만(또는 확인창에서 취소).
final class QAButtonsTests: XCTestCase {
    var app: XCUIApplication!
    override func setUp() { continueAfterFailure = true; app = qaLaunch() }
    override func tearDown() {
        if let r = testRun, r.failureCount > 0 { qaDump(app, "FAIL-\(name)") }
    }

    func fingerprint() -> Set<String> {
        var s = Set<String>()
        for q in [app.staticTexts, app.buttons, app.navigationBars, app.textFields, app.textViews] {
            for e in q.allElementsBoundByIndex where e.exists { s.insert(e.label + "|" + e.identifier) }
        }
        return s
    }

    /// 누르면 화면이 바뀌어야 하고, 돌아올 길이 있어야 한다
    func tapAndReturn(_ el: XCUIElement, _ what: String, shot: Bool = false) {
        guard el.exists else { XCTFail("\(what): 버튼이 없음"); return }
        let before = fingerprint()
        el.tap(); sleep(2)
        XCTAssertEqual(app.state, .runningForeground, "\(what): 누르니 앱이 꺼짐")
        let after = fingerprint()
        XCTAssertNotEqual(before, after, "\(what): 눌러도 아무 반응이 없음")
        if shot { qaShot(app, "btn-\(what)") }
        print("QABTN \(what): new=\(Array(after.subtracting(before)).prefix(6))")
        // 돌아가기
        let ways: [XCUIElement] = [
            app.buttons["취소"], app.buttons["xmark.circle.fill"], app.buttons["xmark"],
            app.buttons["닫기"], app.buttons["완료"], app.navigationBars.buttons["BackButton"]]
        var back = false
        for w in ways where w.exists && w.isHittable { w.tap(); sleep(1); back = true; break }
        if !back { app.swipeDown(velocity: .fast); sleep(1) }
        if !app.tabBars.firstMatch.isHittable { app.swipeDown(velocity: .fast); sleep(1) }
        XCTAssertTrue(app.tabBars.firstMatch.isHittable, "\(what): 돌아올 길이 없음(막다른 화면)")
    }

    func settingsRow(_ label: String) -> XCUIElement {
        qaTab(app, 4)
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
        qaScrollTo(app, b)
        return b
    }

    func test00_cleanLeftovers() {
        // 탐색 때 남긴 #001 자료 정리(답 · 북마크 · 체크)
        qaOpenMistake(app, category: 1, "001")
        if app.buttons["bookmark.fill"].exists { app.buttons["bookmark.fill"].tap(); sleep(1) }
        if app.buttons["경험 완료"].exists { app.buttons["경험 완료"].tap(); sleep(1) }
        for _ in 0..<5 {
            let t = app.buttons.matching(identifier: "trash").firstMatch
            qaScrollTo(app, t, max: 6)
            guard t.exists else { break }
            t.tap(); sleep(1)
            if app.alerts.count > 0 || app.sheets.count > 0 { app.buttons.matching(qaPred("label == '삭제'")).allElementsBoundByIndex.last?.tap(); sleep(1) }
        }
        qaTab(app, 2)
        XCTAssertTrue(app.staticTexts["회고 기록이 없습니다"].waitForExistence(timeout: 5), "정리 후에도 회고 기록이 남음")
    }

    func test01_settingsRows() {
        tapAndReturn(settingsRow("PRO로 업그레이드"), "PRO로 업그레이드")
        tapAndReturn(settingsRow("Pro 선물하기"), "Pro 선물하기", shot: true)
        tapAndReturn(settingsRow("선물 코드 입력"), "선물 코드 입력", shot: true)
        tapAndReturn(settingsRow("개발자 응원하기"), "개발자 응원하기", shot: true)
        tapAndReturn(settingsRow("백업 및 복원"), "백업 및 복원", shot: true)
        let siri = app.buttons.matching(qaPred("label CONTAINS 'Siri'")).firstMatch
        qaTab(app, 4); qaScrollTo(app, siri)
        tapAndReturn(siri, "Siri와 단축어", shot: true)
    }

    func test02_resetAllDataAsksFirst() {
        let b = settingsRow("모든 데이터 초기화")
        b.tap(); sleep(1)
        let asked = app.alerts.count > 0 || app.sheets.count > 0
        XCTAssertTrue(asked, "모든 데이터 초기화가 묻지 않고 바로 실행됨")
        qaShot(app, "btn-reset-confirm")
        let cancel = app.buttons["취소"]
        if cancel.exists { cancel.tap() } else { app.alerts.firstMatch.buttons.firstMatch.tap() }
        sleep(1)
        XCTAssertTrue(app.tabBars.firstMatch.isHittable)
    }

    func test03_detailButtons() {
        qaOpenMistake(app, category: 1, "005")
        if app.buttons["경험 완료"].exists { app.buttons["경험 완료"].tap(); sleep(1) } // 이전 실행이 남긴 체크 정리
        XCTAssertTrue(app.buttons["이 실수 경험했어요"].exists)
        for q in 2...4 {
            let b = app.buttons.matching(qaPred("label BEGINSWITH 'Q\(q),'")).firstMatch
            qaScrollTo(app, b)
            tapAndReturn(b, "회고 질문 Q\(q)")
            XCTAssertFalse(app.textViews.firstMatch.exists && app.keyboards.count > 0, "Q\(q): 취소 후에도 편집기가 남음")
        }
        // 취소하면 저장되지 않아야
        let q2 = app.buttons.matching(qaPred("label BEGINSWITH 'Q2,'")).firstMatch
        qaScrollTo(app, q2); q2.tap(); sleep(2)
        app.textViews.firstMatch.typeText("취소할 답")
        app.buttons["취소"].tap(); sleep(1)
        if app.alerts.count > 0 || app.sheets.count > 0 { qaShot(app, "btn-cancel-confirm"); app.buttons.allElementsBoundByIndex.last(where: { $0.label.contains("삭제") || $0.label.contains("버리") || $0.label.contains("나가") })?.tap(); sleep(1) }
        XCTAssertFalse(app.staticTexts["취소할 답"].exists, "취소한 답이 저장됨")
        XCTAssertTrue(app.buttons["이 실수 경험했어요"].exists, "질문을 열고 닫았을 뿐인데 '경험 완료'로 바뀜")
    }

    func test04_homeContinueAndJournalChips() {
        qaGoHome(app)
        let cont = app.buttons.matching(qaPred("label BEGINSWITH '이어서 보기'")).firstMatch
        XCTAssertTrue(cont.exists)
        cont.tap(); sleep(2)
        XCTAssertTrue(app.staticTexts["이렇게 하세요"].waitForExistence(timeout: 5), "'이어서 보기'가 상세를 안 엶")
        // 분야 칩은 기록이 있을 때 보인다 → 기록 하나 만들고 끝에 지운다
        qaOpenMistake(app, category: 1, "006")
        let q1 = app.buttons.matching(qaPred("label BEGINSWITH 'Q1,'")).firstMatch
        qaScrollTo(app, q1); q1.tap(); sleep(2)
        app.textViews.firstMatch.typeText("칩 확인용"); app.buttons["저장"].tap(); sleep(2)
        qaTab(app, 2)
        let chip = app.buttons["디버깅과 문제 해결"]
        XCTAssertTrue(chip.exists, "회고 일지 분야 칩 없음")
        chip.tap(); sleep(1)
        XCTAssertFalse(app.staticTexts["칩 확인용"].exists, "다른 분야 칩을 골라도 '코드 작성 습관' 기록이 보임")
        app.buttons["코드 작성 습관"].tap(); sleep(1)
        XCTAssertTrue(app.staticTexts["칩 확인용"].exists, "제 분야 칩에서 기록이 안 보임")
        app.buttons["전체"].tap(); sleep(1)
        qaOpenMistake(app, category: 1, "006")
        let t = app.buttons.matching(identifier: "trash").firstMatch
        qaScrollTo(app, t); t.tap(); sleep(1)
        if app.alerts.count > 0 || app.sheets.count > 0 { app.buttons.matching(qaPred("label == '삭제'")).allElementsBoundByIndex.last?.tap(); sleep(1) }
    }

    func test05_progressGridAndHomeLockedRows() {
        qaTab(app, 1)
        app.swipeUp(); sleep(1)
        qaShot(app, "progress-grid")
        qaGoHome(app)
        app.swipeUp(); sleep(2)
        qaShot(app, "home-locked-rows")
        let l4 = app.buttons.matching(qaPred("label BEGINSWITH '4., '")).firstMatch
        let l1 = app.buttons.matching(qaPred("label BEGINSWITH '1., '")).firstMatch
        print("QAFRAME free=\(l1.frame) locked=\(l4.frame)")
    }
}
