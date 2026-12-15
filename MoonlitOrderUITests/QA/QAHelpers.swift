import XCTest

/// QA 시험 공통: 한국어로 켜기, 설문 · 팁 닫기, 첨부 남기기.
class QABase: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        addUIInterruptionMonitor(withDescription: "로컬 네트워크") { alert in
            for l in ["Allow", "허용"] where alert.buttons[l].exists { alert.buttons[l].tap(); return true }
            return false
        }
    }

    func launch(lang: String = "ko", locale: String = "ko_KR", fresh: Bool = false) {
        app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(\(lang))", "-AppleLocale", locale]
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 15)
        sleep(2)
        dismissNoise()
    }

    /// 설문 시트 · 팁 · 게임센터 환영처럼 시험과 상관없는 덮개를 닫는다.
    func dismissNoise() {
        for _ in 0..<3 {
            var did = false
            for l in ["다음에", "Not Now", "Later"] where app.buttons[l].exists && app.buttons[l].isHittable { app.buttons[l].tap(); did = true; sleep(1) }
            let x = app.buttons["xmark.circle.fill"]
            if x.exists && x.isHittable && app.otherElements["TipView"].exists { x.tap(); did = true; sleep(1) }
            if !did { break }
        }
    }

    func dump(_ name: String) {
        let a = XCTAttachment(string: app.debugDescription)
        a.name = "tree-\(name)"; a.lifetime = .keepAlways; add(a)
        let s = XCTAttachment(screenshot: app.screenshot())
        s.name = "shot-\(name)"; s.lifetime = .keepAlways; add(s)
    }

    func button(prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    func setNick(_ n: String) {
        let f = app.textFields.firstMatch
        XCTAssertTrue(f.waitForExistence(timeout: 5))
        f.tap()
        if let v = f.value as? String, !v.isEmpty, v != f.placeholderValue {
            f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count + 2))
        }
        f.typeText(n + "\n"); sleep(1)
    }

    func openGameSheet(_ g: String) {
        let b = button(prefix: g)
        XCTAssertTrue(b.waitForExistence(timeout: 5), "\(g) 카드가 없다")
        b.tap(); sleep(2)
        dismissNoise()
    }
}

extension QABase {
    /// 지금 화면의 누를 수 있는 버튼 이름들(한 번에 찍은 사진에서 읽어 화면이 바뀌는 중에도 안전).
    func buttonLabels() -> [String] {
        guard let snap = try? app.snapshot() else { return [] }
        var out: [String] = []
        func walk(_ s: XCUIElementSnapshot) {
            if s.elementType == .button, s.isEnabled, !s.label.isEmpty { out.append(s.label) }
            s.children.forEach(walk)
        }
        walk(snap)
        return out
    }

    /// 봇 연습을 한 판 끝까지 민다. 끝 화면(같은 멤버로 다시 하기)에 닿으면 참.
    @discardableResult
    func playPracticeToEnd(maxSteps: Int, log: inout [String], prefer: [String] = ["다음", "확인", "계속", "시작"]) -> Bool {
        for i in 0..<maxSteps {
            dismissNoise()
            let labels = buttonLabels()
            log.append("[\(i)] " + labels.joined(separator: " ; "))
            if labels.contains(where: { $0.hasPrefix("같은 멤버로 다시") }) { return true }
            // 달빛 화실에서 내가 그릴 차례면 제시어(“분류, 낱말”)를 하나 고른다
            let pick = labels.first { l in prefer.contains { l.hasPrefix($0) } }
                ?? labels.first { $0.contains(", ") && !$0.hasPrefix("나가기") && labels.contains("나가기") }
            if let p = pick {
                let e = app.buttons[p].firstMatch
                if e.exists && e.isHittable { e.tap() }
            }
            sleep(2)
        }
        return buttonLabels().contains(where: { $0.hasPrefix("같은 멤버로 다시") })
    }
}

extension QABase {
    func staticTexts() -> [String] {
        guard let snap = try? app.snapshot() else { return [] }
        var out: [String] = []
        func walk(_ s: XCUIElementSnapshot) {
            if s.elementType == .staticText, !s.label.isEmpty { out.append(s.label) }
            s.children.forEach(walk)
        }
        walk(snap)
        return out
    }

    /// 방을 만들면 게임 센터 환영 화면(시스템, 앱 밖)이 뜰 수 있다. 닫는 버튼이 없고 왼쪽 위에 'Sign Out' 이 있어
    /// 건드리지 않는다 — 그 위를 누르는 동작을 하지 않고, 아래 화면은 계층으로만 읽는다.
    func dismissGameCenterWelcome() { sleep(1) }

    func startPractice(_ game: String) {
        openGameSheet(game)
        let how = app.buttons["게임방법 (봇과 연습)"]
        XCTAssertTrue(how.waitForExistence(timeout: 5), "\(game): 게임방법 버튼이 없다")
        how.tap()
        let start = app.buttons["연습 시작하기"]
        XCTAssertTrue(start.waitForExistence(timeout: 5), "\(game): 연습 시작하기가 없다")
        start.tap(); sleep(2)
    }

    func attachLog(_ name: String, _ lines: [String]) {
        let a = XCTAttachment(string: lines.joined(separator: "\n")); a.name = name; a.lifetime = .keepAlways; add(a)
    }
}
