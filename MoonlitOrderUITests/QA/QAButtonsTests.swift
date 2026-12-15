import XCTest

/// 주요 화면의 버튼을 하나씩 눌러 반응 없음 · 죽음 · 막다른 화면을 잡는다 (한국어).
/// 결제 확정 · 바깥 링크(개인정보 처리방침 · 지원 페이지 · 리뷰)는 누르지 않는다.
final class QAButtonsTests: QABase {
    var problems: [String] = []

    func goBack() {
        let nav = app.navigationBars.buttons.firstMatch
        if nav.exists && nav.isHittable { nav.tap() }
        else {
            let close = app.buttons.matching(NSPredicate(format: "label IN %@", ["닫기", "취소", "완료", "뒤로", "Close"])).firstMatch
            if close.exists && close.isHittable { close.tap() } else { app.swipeDown(velocity: .fast) }
        }
        sleep(2)
    }

    func openSettings() { app.buttons["gearshape"].tap(); sleep(2) }

    func testSettingsRows() {
        launch()
        let rows = ["달빛 오락실 Pro", "피드백 보내기", "Siri와 단축어", "백업 및 복원", "앞으로 만들 기능", "개발자 응원하기", "Pro 선물하기", "평생으로 바꾸기", "친구에게 소개하기"]
        for r in rows {
            openSettings()
            let b = button(prefix: r)
            for _ in 0..<3 where !(b.exists && b.isHittable) { app.swipeUp(); sleep(1) }
            guard b.exists else { problems.append("설정에 '\(r)' 이 없다"); app.terminate(); launch(); continue }
            let before = Set(staticTexts() + buttonLabels())
            b.tap(); sleep(3)
            dismissNoise()
            let after = Set(staticTexts() + buttonLabels())
            if app.state != .runningForeground { problems.append("'\(r)' 을 누르니 앱이 꺼졌다"); launch(); continue }
            if before == after && !app.otherElements["ActivityListView"].exists && !app.sheets.firstMatch.exists {
                problems.append("'\(r)' 을 눌러도 아무 반응이 없다"); dump("noreact-\(r)")
            }
            goBack()
            if app.otherElements["ActivityListView"].exists { app.buttons["닫기"].firstMatch.tap(); sleep(1) }
            // 설정이나 홈으로 돌아올 길이 있는가
            let backOK = app.buttons["gearshape"].exists || app.staticTexts["설정"].exists || app.navigationBars["설정"].exists
            if !backOK { problems.append("'\(r)' 화면에서 돌아갈 길을 못 찾았다"); dump("deadend-\(r)") }
            app.terminate(); launch()
        }
        attachLog("problems-settings", problems)
        XCTAssertTrue(problems.isEmpty, problems.joined(separator: " | "))
    }

    func testHomeAndSheetButtons() {
        launch(); setNick("큐에이")
        // 주변의 모든 방 찾기 → 뒤로
        app.buttons["주변의 모든 방 찾기"].tap(); sleep(3)
        XCTAssertFalse(app.buttons["주변의 모든 방 찾기"].isHittable, "주변의 모든 방 찾기를 눌러도 화면이 안 바뀐다")
        dismissGameCenterWelcome()
        goBack()
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 5), "방 찾기 화면에서 홈으로 못 돌아온다")
        // 게임 시트의 게임방법 → 홈으로
        openGameSheet("라이어 게임")
        app.buttons["게임방법 (봇과 연습)"].tap(); sleep(2)
        app.buttons["홈으로"].tap(); sleep(2)
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 5), "규칙 화면의 홈으로를 눌러도 홈에 안 간다")
        // 연습 대기실의 나가기
        startPractice("라이어 게임")
        app.buttons["나가기"].firstMatch.tap(); sleep(2)
        for l in ["나가기", "방 닫기", "확인"] where app.alerts.buttons[l].exists { app.alerts.buttons[l].tap(); sleep(1) }
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 5), "연습 대기실에서 나가기를 눌러도 홈에 안 간다")
        // 게임 도중 X(나가기)
        startPractice("라이어 게임")
        let go = app.buttons["게임 시작"]; _ = go.waitForExistence(timeout: 10); sleep(5); if go.isEnabled { go.tap() }; sleep(3)
        app.buttons["xmark"].firstMatch.tap(); sleep(2)
        dump("ingame-exit")
        // 확인 창: "게임 중단하고 대기실로" / "방 닫기 (전원 종료됨)"
        let close = button(prefix: "방 닫기")
        XCTAssertTrue(close.waitForExistence(timeout: 3), "게임 도중 X 를 눌렀는데 나갈지 묻는 창이 없다")
        close.tap(); sleep(2)
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 6), "게임 도중 X 를 눌러 나갈 수 없다")
        // 결과 화면의 '같은 멤버로 다시 하기'
        launch(); startPractice("라이어 게임")
        _ = app.buttons["게임 시작"].waitForExistence(timeout: 10); sleep(5); app.buttons["게임 시작"].tap(); sleep(2)
        var log: [String] = []
        XCTAssertTrue(playPracticeToEnd(maxSteps: 25, log: &log), "결과 화면까지 못 감")
        button(prefix: "같은 멤버로 다시").tap(); sleep(3)
        dump("replay")
        let restarted = app.buttons["게임 시작"].exists || buttonLabels().contains { $0.hasPrefix("다음") }
        XCTAssertTrue(restarted, "같은 멤버로 다시 하기를 눌러도 새 판이 안 열린다: \(buttonLabels())")
    }
}
