import XCTest

extension XCTestCase {
    /// 앱을 켜고, 온보딩 · 새 소식 같은 첫 화면 덮개를 걷어 낸다.
    @discardableResult
    func qaLaunch(_ app: XCUIApplication = XCUIApplication(), lang: String = "ko", locale: String = "ko_KR", relaunch: Bool = false) -> XCUIApplication {
        if !relaunch {
            app.launchArguments = ["-AppleLanguages", "(\(lang))", "-AppleLocale", locale]
        }
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20))
        qaDismissCovers(app)
        return app
    }

    func qaDismissCovers(_ app: XCUIApplication) {
        sleep(2)
        let skips = ["건너뛰기", "Skip", "시작하기", "Get Started", "Start", "계속", "Continue", "닫기", "Close", "확인", "OK"]
        for _ in 0..<6 {
            var tapped = false
            for s in skips {
                let b = app.buttons[s]
                if b.exists && b.isHittable && !app.tabBars.buttons[s].exists { b.tap(); tapped = true; sleep(1); break }
            }
            if !tapped { break }
        }
    }

    func qaDump(_ app: XCUIApplication, _ tag: String) {
        print("QADUMP-\(tag)\n" + app.debugDescription + "\nQAEND-\(tag)")
        qaShot(app, tag)
    }

    func qaShot(_ app: XCUIApplication, _ tag: String) {
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = tag; a.lifetime = .keepAlways; add(a)
    }

    func qaTab(_ app: XCUIApplication, _ index: Int) {
        let tabs = app.tabBars.firstMatch.buttons
        XCTAssertTrue(tabs.element(boundBy: index).waitForExistence(timeout: 5))
        tabs.element(boundBy: index).tap()
        sleep(1)
    }
}

// MARK: - 실수100 화면 길잡이 (한국어 고정)
extension XCTestCase {
    func qaPred(_ f: String) -> NSPredicate { NSPredicate(format: f) }

    /// 홈 '나의 성장 여정, N / 100 경험 완료' 의 N
    func qaHomeCount(_ app: XCUIApplication) -> Int? {
        qaGoHome(app)
        let t = app.staticTexts.matching(qaPred("label CONTAINS '/ 100' AND label CONTAINS ','")).firstMatch
        guard t.waitForExistence(timeout: 5) else { return nil }
        let s = t.label.components(separatedBy: ",").last ?? ""
        return Int(s.trimmingCharacters(in: .whitespaces).components(separatedBy: " ").first ?? "")
    }

    func qaGoHome(_ app: XCUIApplication) {
        qaTab(app, 0)
        for _ in 0..<4 {
            let back = app.navigationBars.buttons["BackButton"]
            if back.exists && back.isHittable { back.tap(); sleep(1) } else { break }
        }
        // 탭을 한 번 더 누르면 맨 위로
        qaTab(app, 0)
    }

    func qaOpenCategory(_ app: XCUIApplication, _ n: Int) {
        qaGoHome(app)
        let b = app.buttons.matching(qaPred("label BEGINSWITH '\(n)., '")).firstMatch
        XCTAssertTrue(b.waitForExistence(timeout: 5), "분야 \(n) 버튼이 없다")
        var i = 0
        while !b.isHittable && i < 5 { app.swipeUp(); i += 1 }
        b.tap(); sleep(2)
    }

    func qaMistakeRow(_ app: XCUIApplication, _ num: String) -> XCUIElement {
        app.buttons.matching(qaPred("label CONTAINS '#\(num),'")).firstMatch
    }

    /// 분야 n 에서 실수 #num 상세로
    func qaOpenMistake(_ app: XCUIApplication, category: Int, _ num: String) {
        qaOpenCategory(app, category)
        let row = qaMistakeRow(app, num)
        _ = row.waitForExistence(timeout: 3)
        var i = 0
        while !(row.exists && row.isHittable) && i < 8 { app.swipeUp(); sleep(1); i += 1 }
        XCTAssertTrue(row.exists, "#\(num) 행이 없다")
        row.tap(); sleep(2)
    }

    func qaScrollTo(_ app: XCUIApplication, _ el: XCUIElement, max: Int = 8) {
        var i = 0
        while !(el.exists && el.isHittable) && i < max { app.swipeUp(); i += 1 }
    }
}
