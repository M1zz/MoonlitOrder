import XCTest

/// 버그인지 설계인지 가르지 못한 것. 실패해도 보고서의 '의심' 으로만 적는다.
/// 스토어: "앱이 꺼지거나 연결이 끊겨도 홈 화면의 이어서 하기로 하던 게임에 그대로 돌아옵니다."
/// 실제 여러 명 게임 중 끊김은 폰이 여러 대 있어야 해서 사람이 본다.
final class QASuspectTests: QABase {
    // MARK: 이어서 하기 — "앱이 꺼져도 홈 화면의 이어서 하기로 하던 게임에 그대로 돌아옵니다"

    func test12_ResumeAfterKillInRoom() {
        launch(); setNick("방장큐에이")
        openGameSheet("라이어 게임")
        app.buttons["방 만들기 (호스트)"].tap(); sleep(3)
        dismissGameCenterWelcome()
        app.terminate(); launch(); sleep(2)
        dump("resume-home")
        let resume = app.buttons.matching(NSPredicate(format: "label CONTAINS '이어서'")).firstMatch
        XCTAssertTrue(resume.exists, "방을 연 채로 앱이 꺼진 뒤 홈에 이어서 하기가 없다")
        if resume.exists {
            resume.tap(); sleep(4); dump("resume-after")
            XCTAssertTrue(app.staticTexts["방장큐에이"].exists, "이어서 하기를 눌렀는데 하던 방으로 안 돌아간다")
        }
    }

    func test13_ResumeAfterKillInPractice() {
        launch(); setNick("큐에이")
        startPractice("라이어 게임")
        let go = app.buttons["게임 시작"]
        _ = go.waitForExistence(timeout: 15); sleep(5); if go.isEnabled { go.tap() }
        sleep(3)
        app.terminate(); launch(); sleep(2)
        dump("resume-practice-home")
        let resume = app.buttons.matching(NSPredicate(format: "label CONTAINS '이어서'")).firstMatch
        XCTAssertTrue(resume.exists, "봇 연습 도중 앱이 꺼진 뒤 홈에 이어서 하기가 없다")
    }

}
