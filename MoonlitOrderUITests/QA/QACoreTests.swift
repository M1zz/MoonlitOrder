import XCTest

/// 스토어가 약속한 일을 한 대로 끝까지 따라간다 (한국어 고정).
final class QACoreTests: QABase {

    // MARK: 봇 연습 — "봇들과 함께 한 단계씩 직접 해 보며 규칙을 익힐 수 있습니다"

    func practiceReachesResult(_ game: String, steps: Int) {
        launch(); setNick("큐에이")
        startPractice(game)
        // 대기실: 봇이 모이면 게임 시작
        let go = app.buttons["게임 시작"]
        XCTAssertTrue(go.waitForExistence(timeout: 15), "\(game): 연습 대기실에 게임 시작이 없다")
        let enabled = NSPredicate(format: "isEnabled == true")
        expectation(for: enabled, evaluatedWith: go); waitForExpectations(timeout: 20)
        go.tap(); sleep(2)
        var log: [String] = []
        let done = playPracticeToEnd(maxSteps: steps, log: &log)
        attachLog("log-\(game)", log)
        dump("end-\(game)")
        XCTAssertTrue(done, "\(game): 봇 연습이 \(steps)단계 안에 결과 화면(같은 멤버로 다시 하기)에 닿지 않았다")
    }

    func test01_LiarPracticeToResult() { practiceReachesResult("라이어 게임", steps: 25) }
    func test02_StudioPracticeToResult() { practiceReachesResult("달빛 화실", steps: 30) }
    func test03_OrderPracticeToResult() { practiceReachesResult("달빛 결사", steps: 60) }
    func test04_NightPracticeToResult() { practiceReachesResult("달 없는 밤", steps: 30) }

    // MARK: 무료 방 만들기 — "라이어 게임과 달빛 화실은 무료로 방을 만들 수 있고"

    func freeHostShowsRoom(_ game: String) {
        launch(); setNick("방장큐에이")
        openGameSheet(game)
        app.buttons["방 만들기 (호스트)"].tap(); sleep(3)
        dismissGameCenterWelcome()
        let texts = staticTexts()
        let hasCode = texts.contains { $0.range(of: #"^\d{3} ?\d{3}$"#, options: .regularExpression) != nil }
        dump("room-\(game)")
        XCTAssertTrue(hasCode, "\(game): 방을 만들었는데 6자리 방 코드가 안 보인다. 보인 글: \(texts)")
        XCTAssertTrue(texts.contains("방장큐에이"), "\(game): 참가자 목록에 내 닉네임이 없다")
        XCTAssertFalse(app.staticTexts["달빛 오락실 Pro"].exists, "\(game): 무료라던 방 만들기에 Pro 화면이 떴다")
        // 1명뿐이면 시작할 수 없어야 한다(3~15인)
        let start = app.buttons["게임 시작"]
        XCTAssertTrue(start.exists, "\(game): 대기실에 게임 시작 버튼이 없다")
        XCTAssertFalse(start.isEnabled, "\(game): 1명뿐인데 게임 시작이 눌린다")
        // 방장 대기실의 '나가기' 는 누르지 않는다: 이 폰은 게임 센터 환영 화면(시스템)이 방 위를 덮고,
        // 그 자리에 시스템의 'Sign Out' 버튼이 있어 잘못 누르면 폰의 게임 센터가 로그아웃된다. 사람이 본다.
    }

    func test05_FreeHostLiar() { freeHostShowsRoom("라이어 게임") }
    func test06_FreeHostStudio() { freeHostShowsRoom("달빛 화실") }

    // MARK: Pro 방 만들기 — "달빛 결사와 달 없는 밤의 방 만들기는 Pro 로 열리며"

    func proHostShowsPaywall(_ game: String) {
        launch(); setNick("큐에이")
        openGameSheet(game)
        app.buttons["방 만들기 (호스트)"].tap(); sleep(3)
        dump("paywall-\(game)")
        XCTAssertTrue(app.staticTexts["달빛 오락실 Pro"].waitForExistence(timeout: 5), "\(game): Pro 없이 방 만들기를 눌렀는데 Pro 안내가 안 뜬다")
        XCTAssertTrue(app.buttons["Pro 열기"].exists, "\(game): 페이월에 구매 버튼이 없다")
        // 결제는 누르지 않는다. 닫고 돌아갈 수 있는가
        let close = app.buttons.matching(NSPredicate(format: "label IN %@", ["닫기", "Close", "xmark"])).firstMatch
        if close.exists { close.tap() } else { app.swipeDown(velocity: .fast) }
        sleep(2)
        XCTAssertFalse(app.buttons["Pro 열기"].exists, "\(game): 페이월을 닫을 수 없다")
    }

    func test07_ProHostOrderPaywall() { proHostShowsPaywall("달빛 결사") }
    func test08_ProHostNightPaywall() { proHostShowsPaywall("달 없는 밤") }

    // MARK: 참가 — 방 코드로 들어가는 화면

    func test09_JoinByCodeScreen() {
        launch(); setNick("큐에이")
        openGameSheet("라이어 게임")
        app.buttons["게임 참가"].tap(); sleep(2)
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "참가 화면에 방 코드 칸이 없다")
        let join = app.buttons["코드로 참가"]
        XCTAssertTrue(join.exists, "코드로 참가 버튼이 없다")
        field.tap(); field.typeText("123")
        let disabledAt3 = !join.isEnabled
        field.typeText("456"); sleep(1)
        XCTAssertTrue(join.isEnabled, "6자리를 넣어도 코드로 참가가 눌리지 않는다")
        let before = Set(staticTexts())
        join.tap(); sleep(8)
        dump("join-wrongcode")
        let after = Set(staticTexts())
        let alert = app.alerts.firstMatch.exists
        XCTAssertTrue(alert || before != after, "없는 방 코드로 참가를 눌렀는데 아무 반응이 없다")
        attachLog("join-notes", ["3자리에서 꺼짐: \(disabledAt3)", "알림: \(alert)", "새 글: \(after.subtracting(before))"])
    }

    // MARK: 저장 — 닉네임 · 새 디자인 미리 써 보기

    func test10_NicknameSurvivesKill() {
        launch()
        let name = "저장\(Int.random(in: 100...999))"
        setNick(name)
        app.terminate(); launch()
        XCTAssertEqual(app.textFields.firstMatch.value as? String, name, "강제로 끄고 다시 켜면 닉네임이 사라진다")
    }

    func openRoadmap() {
        app.buttons["gearshape"].tap(); sleep(2)
        let r = button(prefix: "앞으로 만들 기능")
        for _ in 0..<3 where !r.isHittable { app.swipeUp() }
        r.tap(); sleep(2)
    }

    func test11_NewDesignToggleSurvivesKill() {
        launch(); openRoadmap()
        let t = app.switches.firstMatch
        XCTAssertTrue(t.waitForExistence(timeout: 5), "앞으로 만들 기능에 미리 써 보기 스위치가 없다")
        let before = (t.value as? String) == "1"
        t.switches.firstMatch.exists ? t.switches.firstMatch.tap() : t.tap(); sleep(2)
        dump("design-on")
        app.terminate(); launch()
        dump("design-home-after")
        openRoadmap()
        let after = (app.switches.firstMatch.value as? String) == "1"
        // 원래대로 돌려 둔다
        if after != before { app.switches.firstMatch.tap(); sleep(1) }
        XCTAssertNotEqual(before, after, "새 디자인 미리 써 보기를 바꿨는데 다시 켜면 원래대로 돌아간다")
    }
}
