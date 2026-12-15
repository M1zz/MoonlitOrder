import XCTest

/// 언어마다 주요 화면을 돌며 번역 구멍 · 키 노출 · 죽음을 잡는다.
/// 문구가 아니라 자리 · 아이콘 · 식별자로 찾는다.
final class QALocaleTests: QABase {
    var issues: [String] = []
    var lang = "ko"

    func hasHangul(_ s: String) -> Bool { s.unicodeScalars.contains { (0xAC00...0xD7A3).contains($0.value) || (0x3131...0x318E).contains($0.value) } }
    func looksLikeKey(_ s: String) -> Bool { s.range(of: #"^[a-z0-9]+([._][a-zA-Z0-9]+)+$"#, options: .regularExpression) != nil }

    func check(_ screen: String) {
        XCTAssertEqual(app.state, .runningForeground, "\(lang) \(screen): 앱이 꺼졌다")
        dump("\(lang)-\(screen)")
        var seen = Set<String>()
        guard let snap = try? app.snapshot() else { return }
        func walk(_ s: XCUIElementSnapshot) {
            if [.staticText, .button, .textField, .switch, .cell].contains(s.elementType) {
                for t in (s.elementType == .textField ? [s.label, s.placeholderValue ?? ""] : [s.label, (s.value as? String) ?? ""]) where !t.isEmpty && !seen.contains(t) {
                    seen.insert(t)
                    if lang != "ko" && hasHangul(t) { issues.append("[\(screen)] 한글이 보임: \(t)") }
                    if looksLikeKey(t) { issues.append("[\(screen)] 키가 그대로 보임: \(t)") }
                }
            }
            s.children.forEach(walk)
        }
        walk(snap)
    }

    func sheetButton(icon: String) -> XCUIElement {
        // 시트의 버튼은 화면 아래쪽(홈 카드보다 아래)에 있다
        let all = app.buttons.containing(.image, identifier: icon).allElementsBoundByIndex.filter { $0.exists && $0.frame.width > 300 }
        return all.max { $0.frame.minY < $1.frame.minY } ?? app.buttons.containing(.image, identifier: icon).firstMatch
    }

    func biggestButton() -> XCUIElement? {
        app.buttons.allElementsBoundByIndex.filter { $0.exists && $0.isHittable && $0.isEnabled }
            .max { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height }
    }

    func run(_ lang: String, _ locale: String, nick: String) {
        self.lang = lang
        launch(lang: lang, locale: locale)
        check("home")
        setNick(nick)
        let cards = app.scrollViews.firstMatch.buttons
        // 네 게임 시트
        for i in 0..<4 {
            let c = cards.element(boundBy: i)
            guard c.exists else { issues.append("홈에 게임 카드 \(i + 1) 이 없다"); continue }
            c.tap(); sleep(2); dismissNoise()
            check("sheet\(i)")
            if i == 0 { // 달빛 결사: Pro 방장 → 페이월
                sheetButton(icon: "lock.fill").tap(); sleep(3); check("paywall")
                app.swipeDown(velocity: .fast); sleep(2)
                if !sheetButton(icon: "questionmark.circle").isHittable { app.terminate(); launch(lang: lang, locale: locale); cards.element(boundBy: i).tap(); sleep(2); dismissNoise() }
            }
            if i == 1 { // 라이어: 참가 화면
                sheetButton(icon: "antenna.radiowaves.left.and.right").tap(); sleep(3); check("join")
                app.terminate(); launch(lang: lang, locale: locale); cards.element(boundBy: i).tap(); sleep(2); dismissNoise()
            }
            // 게임방법 → 규칙 → 연습 대기실 → 몇 단계
            sheetButton(icon: "questionmark.circle").tap(); sleep(2)
            check("rules\(i)")
            // 맨 아래 안내 글이 '연습 시작' 버튼에 가려지지 않는가(끝까지 올려 본 뒤)
            app.swipeUp(); sleep(1)
            if let snap = try? app.snapshot(), let big = biggestButton()?.frame {
                var last: CGRect = .zero
                func walk(_ s: XCUIElementSnapshot) { if s.elementType == .staticText && s.frame.maxY < big.maxY && s.frame.maxY > last.maxY && s.frame.minY < big.minY { last = s.frame }; s.children.forEach(walk) }
                walk(snap)
                if last.maxY > big.minY + 2 { issues.append("[rules\(i)] 안내 글 아래가 시작 버튼에 가려짐(글 끝 \(Int(last.maxY)) > 버튼 위 \(Int(big.minY)))"); dump("\(lang)-rules\(i)-overlap") }
            }
            biggestButton()?.tap(); sleep(3)
            check("lobby\(i)")
            if let go = biggestButton() { go.tap() }
            sleep(3)
            for k in 0..<3 {
                check("play\(i)-\(k)")
                // 앞으로 넘기는 버튼(▶▶ 다음)이 있으면 누른다
                let fwd = app.buttons.containing(.image, identifier: "forward.fill").firstMatch
                if fwd.exists && fwd.isHittable { fwd.tap() } else if let b = biggestButton(), b.frame.minY > 500 { b.tap() }
                sleep(3)
            }
            app.terminate(); launch(lang: lang, locale: locale)
        }
        // 설정
        app.buttons["gearshape"].tap(); sleep(2); check("settings")
        app.swipeUp(); sleep(1); check("settings-bottom")
        let rows = app.buttons.containing(.image, identifier: "chevron.forward")
        _ = rows
        attachLog("issues-\(lang)", issues)
        XCTAssertTrue(issues.isEmpty, "\(lang): \(issues.count)건 — \(issues.prefix(15).joined(separator: " | "))")
    }

    func test_ko() { run("ko", "ko_KR", nick: "큐에이") }
    func test_enUS() { run("en", "en_US", nick: "Tester") }
}
