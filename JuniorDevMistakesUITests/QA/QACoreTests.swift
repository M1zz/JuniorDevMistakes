import XCTest

/// 스토어 설명이 약속한 일을 첫 화면부터 결과가 보일 때까지 따라간다(한국어 고정).
/// 각 테스트는 자기가 바꾼 것을 끝에 되돌린다(앞 테스트에 기대지 않음).
final class QACoreTests: XCTestCase {
    var app: XCUIApplication!
    override func setUp() { continueAfterFailure = false; app = qaLaunch() }
    override func tearDown() {
        if let r = testRun, r.failureCount > 0 { qaDump(app, "FAIL-\(name)") }
    }

    /// 10개 분야, 실수마다 세 부분 설명 + 회고 질문 4개
    func test01_tenCategoriesAndThreePartDetail() {
        for n in 1...10 {
            XCTAssertTrue(app.buttons.matching(qaPred("label BEGINSWITH '\(n)., '")).firstMatch.exists, "분야 \(n) 없음")
        }
        qaOpenMistake(app, category: 1, "001")
        for h in ["이런 상황이 벌어집니다", "이렇게 하세요", "이것을 배우며 성장합니다", "회고 질문"] {
            XCTAssertTrue(app.staticTexts[h].exists, "상세에 '\(h)' 없음")
        }
        for q in 1...4 {
            XCTAssertTrue(app.buttons.matching(qaPred("label BEGINSWITH 'Q\(q),'")).firstMatch.exists, "Q\(q) 없음")
        }
    }

    /// 무료 3개 분야는 열리고 각 10개 항목
    func test02_freeCategoriesOpen() {
        for (n, first) in [(1, "001"), (2, "011"), (3, "021")] {
            qaOpenCategory(app, n)
            XCTAssertTrue(app.staticTexts["10개 항목"].waitForExistence(timeout: 5), "분야 \(n): 10개 항목 아님")
            XCTAssertTrue(qaMistakeRow(app, first).exists, "분야 \(n): #\(first) 없음")
        }
    }

    /// 잠긴 분야(4~10)를 누르면 PRO 안내가 뜨고 닫으면 돌아온다
    func test03_lockedCategoryShowsPaywall() {
        qaOpenCategory(app, 4)
        XCTAssertTrue(app.buttons["지금 시작하기"].waitForExistence(timeout: 5), "페이월이 안 뜸")
        XCTAssertTrue(app.buttons.matching(qaPred("label BEGINSWITH '월간 구독'")).firstMatch.exists)
        XCTAssertTrue(app.buttons.matching(qaPred("label BEGINSWITH '연간 구독'")).firstMatch.exists)
        XCTAssertTrue(app.buttons.matching(qaPred("label BEGINSWITH '평생 이용권'")).firstMatch.exists)
        app.buttons["닫기"].tap(); sleep(1)
        XCTAssertFalse(app.buttons["지금 시작하기"].exists, "닫기 후에도 페이월이 남음")
        XCTAssertTrue(app.tabBars.firstMatch.isHittable)
    }

    /// 경험 체크 → 홈 · 분야 · 진행률 숫자가 함께 오른다
    func test04_experienceCheckUpdatesProgress() {
        qaOpenMistake(app, category: 1, "003")
        if app.buttons["경험 완료"].exists { app.buttons["경험 완료"].tap(); sleep(1) } // 남은 상태 정리
        let before = qaHomeCount(app) ?? -1
        qaOpenMistake(app, category: 1, "003")
        app.buttons["이 실수 경험했어요"].tap(); sleep(1)
        XCTAssertTrue(app.buttons["경험 완료"].exists, "버튼이 '경험 완료'로 안 바뀜")
        let after = qaHomeCount(app) ?? -1
        XCTAssertEqual(after, before + 1, "홈 경험 수가 1 오르지 않음")
        qaTab(app, 1)
        XCTAssertTrue(app.staticTexts["\(after)"].exists, "진행률 탭 큰 숫자가 \(after) 가 아님")
        // 되돌리기 → 다시 내려가는지
        qaOpenMistake(app, category: 1, "003")
        app.buttons["경험 완료"].tap(); sleep(1)
        XCTAssertEqual(qaHomeCount(app), before, "체크를 풀어도 수가 그대로")
    }

    /// 회고 답 쓰기 → 회고 일지에 모인다 → 지우면 사라진다
    func test05_reflectionGoesToJournal() {
        let text = "QA회고 \(Int.random(in: 1000...9999))"
        qaOpenMistake(app, category: 1, "002")
        let q1 = app.buttons.matching(qaPred("label BEGINSWITH 'Q1,'")).firstMatch
        qaScrollTo(app, q1); q1.tap(); sleep(2)
        let tv = app.textViews.firstMatch
        XCTAssertTrue(tv.waitForExistence(timeout: 5), "답 쓰는 칸이 안 뜸")
        XCTAssertFalse(app.buttons["저장"].isEnabled, "빈 답인데 저장이 켜져 있음")
        tv.typeText(text)
        app.buttons["저장"].tap(); sleep(2)
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 5), "상세 화면에 쓴 답이 안 보임")
        qaTab(app, 2)
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 5), "회고 일지에 답이 없음")
        XCTAssertFalse(app.staticTexts["회고 기록이 없습니다"].exists)
        // 지우기
        qaOpenMistake(app, category: 1, "002")
        let row = app.staticTexts[text]; qaScrollTo(app, row)
        let trash = app.buttons.matching(identifier: "trash").firstMatch
        XCTAssertTrue(trash.exists, "지우기 버튼 없음")
        trash.tap(); sleep(1)
        let confirm = app.buttons.matching(qaPred("label == '삭제'")).allElementsBoundByIndex.last
        if app.alerts.count > 0 || app.sheets.count > 0 { confirm?.tap(); sleep(1) }
        XCTAssertFalse(app.staticTexts[text].exists, "지운 답이 남아 있음")
        qaTab(app, 2)
        XCTAssertFalse(app.staticTexts[text].exists, "지운 답이 회고 일지에 남음")
    }

    /// 북마크 → 북마크 탭에 그 실수가 보인다 → 풀면 사라진다
    func test06_bookmarkShowsInTab() {
        let title = "주석 없이 복잡한 비즈니스 로직을 작성한다"
        qaOpenMistake(app, category: 1, "004")
        if app.buttons["bookmark.fill"].exists { app.buttons["bookmark.fill"].tap(); sleep(1) }
        app.buttons["bookmark"].tap(); sleep(1)
        XCTAssertTrue(app.buttons["bookmark.fill"].exists, "북마크 표시가 안 바뀜")
        qaTab(app, 3)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch.waitForExistence(timeout: 5)
                      || app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch.exists, "북마크 탭에 없음")
        qaOpenMistake(app, category: 1, "004")
        app.buttons["bookmark.fill"].tap(); sleep(1)
        qaTab(app, 3)
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch.exists, "풀었는데 북마크 탭에 남음")
    }

    /// 검색으로 실수를 찾고 열 수 있다
    func test07_searchFindsMistake() {
        qaGoHome(app)
        let sf = app.searchFields.firstMatch
        XCTAssertTrue(sf.waitForExistence(timeout: 5))
        sf.tap(); sf.typeText("매직 넘버"); sleep(2)
        let hit = app.buttons.matching(qaPred("label CONTAINS '매직 넘버를 코드 곳곳에'")).firstMatch
        XCTAssertTrue(hit.waitForExistence(timeout: 5), "검색 결과에 '매직 넘버' 실수가 없음")
        XCTAssertFalse(app.buttons.matching(qaPred("label CONTAINS '복사-붙여넣기'")).firstMatch.exists, "관계없는 실수도 결과에 나옴")
        hit.tap(); sleep(2)
        XCTAssertTrue(app.staticTexts["이렇게 하세요"].waitForExistence(timeout: 5), "검색 결과를 눌러도 상세가 안 열림")
    }

    /// '다음 실수' 로 이어 읽기
    func test08_nextMistake() {
        qaOpenMistake(app, category: 1, "001")
        app.buttons["다음 실수"].tap(); sleep(2)
        XCTAssertTrue(app.staticTexts["#002"].waitForExistence(timeout: 5), "다음 실수가 #002 가 아님")
    }

    /// 무료의 끝(#030)에서 다음은 잠겨 있어야 한다
    func test09_freeLimitAt30() {
        qaOpenMistake(app, category: 3, "030")
        XCTAssertTrue(app.staticTexts["#030"].waitForExistence(timeout: 5))
        if app.buttons["다음 실수"].exists && app.buttons["다음 실수"].isEnabled {
            app.buttons["다음 실수"].tap(); sleep(2)
            let leaked = app.staticTexts["#031"].exists && app.staticTexts["이렇게 하세요"].exists && !app.buttons["지금 시작하기"].exists
            print("QANOTE next-from-30: paywall=\(app.buttons["지금 시작하기"].exists) #031=\(app.staticTexts["#031"].exists)")
            XCTAssertFalse(leaked, "무료 사용자인데 #031 내용이 그대로 열림")
        } else { print("QANOTE next-from-30: 다음 실수 버튼 없음/꺼짐") }
    }
}
