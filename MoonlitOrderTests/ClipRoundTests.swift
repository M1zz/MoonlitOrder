import XCTest
@testable import MoonlitOrder

/// 링크로 한 판: 링크가 판을 그대로 나르고, 누구 폰에서나 라이어 · 제시어가 같으며, 이상한 링크는 거른다.
final class ClipRoundTests: XCTestCase {

    func testLinkCarriesTheRound() throws {
        let round = ClipRound.random(players: 6)
        XCTAssertEqual(round.url.host, "appclip.apple.com")
        XCTAssertEqual(URLComponents(url: round.url, resolvingAgainstBaseURL: false)?
            .queryItems?.first { $0.name == "p" }?.value, "com.example.MoonlitOrder.Clip")
        let received = try XCTUnwrap(ClipRound(url: round.url))
        XCTAssertEqual(received, round)
        XCTAssertEqual(received.liarSeat, round.liarSeat)
        XCTAssertEqual(received.word, round.word)
        // 제시어는 링크에 글자로 들어 있지 않다.
        XCTAssertFalse(round.url.absoluteString.removingPercentEncoding!.contains(round.word))
    }

    func testEverySeedGivesASeatAndAWordOfTheTopic() {
        for players in ClipRound.playerRange {
            for seed in stride(from: 0, to: 1_000_000, by: 7919) {
                for topic in LiarWords.all.indices {
                    let round = ClipRound(players: players, topic: topic, seed: seed)!
                    XCTAssertTrue((1...players).contains(round.liarSeat))
                    XCTAssertTrue(LiarWords.all[topic].words.contains(round.word))
                }
            }
        }
        XCTAssertEqual(ClipRound.playerRange, LiarRules.playerRange)
    }

    func testTurnsAwayOddLinks() {
        let base = "https://appclip.apple.com/id?p=com.example.MoonlitOrder.Clip"
        XCTAssertNil(ClipRound(url: URL(string: "https://example.com/id?n=4&t=0&s=1")))
        XCTAssertNil(ClipRound(url: URL(string: base + "&n=4&t=0")))
        XCTAssertNil(ClipRound(url: URL(string: base + "&n=2&t=0&s=1")))          // 인원이 모자람
        XCTAssertNil(ClipRound(url: URL(string: base + "&n=40&t=0&s=1")))         // 인원이 넘침
        XCTAssertNil(ClipRound(url: URL(string: base + "&n=4&t=\(LiarWords.all.count)&s=1")))
        XCTAssertNil(ClipRound(url: URL(string: base + "&n=4&t=0&s=-1")))
        XCTAssertNil(ClipRound(url: URL(string: base + "&n=4&t=0&s=99999999")))
        XCTAssertNil(ClipRound(url: URL(string: base + "&n=4&t=0&s=1e3")))
        XCTAssertNotNil(ClipRound(url: URL(string: base + "&n=4&t=0&s=0")))
    }

    /// 주제 목록이 라이어 게임의 단어 은행과 같다 — 둘이 갈라지지 않게.
    func testWordsAreTheLiarWordBank() {
        XCTAssertEqual(LiarWords.all.count, LiarRules.wordBank.count)
        for entry in LiarWords.all { XCTAssertEqual(LiarRules.wordBank[entry.category], entry.words) }
    }
}
