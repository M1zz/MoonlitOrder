import XCTest
@testable import MoonlitOrder

/// TV 에는 방장이 켰을 때만 게임판이 뜨고, 맞히는 동안 제시어가 새지 않는다.
@MainActor
final class TVBoardTests: XCTestCase {

    func testBoardShowsOnlyForHostWhoTurnedItOn() {
        let sketch = SketchGameState()
        XCTAssertNotNil(TVBoard.state(isOn: true, isHost: true, sketch: sketch))
        XCTAssertNil(TVBoard.state(isOn: false, isHost: true, sketch: sketch))
        XCTAssertNil(TVBoard.state(isOn: true, isHost: false, sketch: sketch))
        XCTAssertNil(TVBoard.state(isOn: true, isHost: true, sketch: nil), "다른 게임은 폰 화면 그대로")
    }

    /// TV 가 받는 상태에 제시어 · 후보가 없다가, 라운드가 끝나야 나온다.
    func testSecretWordReachesTheBoardOnlyAfterTheRound() throws {
        let engine = SketchEngine()
        var latest = SketchGameState()
        engine.onStateChange = { latest = $0 }
        let ids = (0..<3).map { _ in UUID() }
        for (i, id) in ids.enumerated() { engine.join(playerID: id, name: "P\(i)", isHost: i == 0) }
        engine.guaranteeFirstDrawer = ids[1]
        engine.handle(ids[0], .startGame)

        let choices = engine.wordChoices
        XCTAssertFalse(choices.isEmpty)
        for word in choices { XCTAssertFalse(try text(latest).contains("\"\(word)\"")) }

        engine.handle(ids[1], .chooseWord(choices[0]))
        XCTAssertEqual(latest.phase, .drawing)
        XCTAssertFalse(try text(latest).contains("\"\(choices[0])\""))
        engine.handle(ids[2], .guess(choices[0]))   // 누가 맞혀도 그 말은 그대로 뜨지 않는다
        XCTAssertFalse(try text(latest).contains("\"\(choices[0])\""))
        engine.handle(ids[0], .guess(choices[0]))   // 모두 맞혀 라운드가 끝난다
        XCTAssertEqual(latest.phase, .roundResult)
        XCTAssertEqual(latest.revealedWord, choices[0])
    }

    /// TV 를 이은 적이 없는 사람에게는 TV 이야기가 보이지 않는다.
    func testRoadmapMentionsTVOnlyAfterOneWasConnected() throws {
        let key = "tv.seen", before = UserDefaults.standard.object(forKey: key)
        defer { UserDefaults.standard.set(before, forKey: key) }

        UserDefaults.standard.removeObject(forKey: key)
        XCTAssertFalse(MoonlitOrderSpec.roadmap.contains { $0.id == TVBoard.previewID || $0.title.contains("TV") })
        TVBoard.noteTV()
        XCTAssertTrue(MoonlitOrderSpec.roadmap.contains { $0.id == TVBoard.previewID })
    }

    /// 지켜보는 TV 와 사람을 이름으로 가른다. 닉네임을 어떻게 지어도 TV 로 보이지 않는다.
    func testPlayersAreNeverMistakenForAWatchingTV() {
        XCTAssertTrue(MultipeerService.isWatcher(MultipeerService.watcherName("1A2B3C4D")))
        XCTAssertFalse(MultipeerService.isWatcher("tv:거실#A1B2"))
        XCTAssertFalse(MultipeerService.isWatcher("달토끼#A1B2"))
    }

    private func text(_ state: SketchGameState) throws -> String {
        String(decoding: try JSONEncoder().encode(state), as: UTF8.self)
    }
}
