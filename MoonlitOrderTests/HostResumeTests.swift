import XCTest
@testable import MoonlitOrder

/// 방장 앱이 꺼졌다 켜져도 판이 그대로 이어지는지. 저장은 실제처럼 JSON 을 거친다.
final class HostResumeTests: XCTestCase {

    private let ids = (0..<5).map { _ in UUID() }
    private var host: UUID { ids[0] }

    private func reopened<T: Codable>(_ saved: T) throws -> T {
        try JSONDecoder().decode(T.self, from: JSONEncoder().encode(saved))
    }

    private func everyoneJoins(_ join: (UUID, String, Bool) -> GameEngine.JoinResult) {
        for (i, id) in ids.enumerated() { _ = join(id, "P\(i)", i == 0) }
    }

    // MARK: - 달빛 결사

    func testMoonlitGoesOnInTheMiddleOfAVote() throws {
        var rolesBefore: [UUID: PrivateInfo] = [:]
        let before = GameEngine()
        before.onPrivateInfo = { rolesBefore[$0] = $1 }
        everyoneJoins(before.join)
        before.handle(.startGame(playerID: host))
        ids.forEach { before.handle(.confirmRole(playerID: $0)) }
        before.handle(.proposeTeam(playerID: before.publicState().leaderID!, members: Array(ids.prefix(2))))
        ids.prefix(3).forEach { before.handle(.teamVote(playerID: $0, approve: true)) }

        var rolesAfter: [UUID: PrivateInfo] = [:]
        let after = GameEngine()
        after.onPrivateInfo = { rolesAfter[$0] = $1 }
        after.restore(try reopened(before.snapshot()))

        XCTAssertEqual(after.phase, .teamVoting)
        XCTAssertEqual(after.publicState().disconnectedPlayers.map(\.id), Array(ids.dropFirst()),
                       "방장 말고는 아직 안 돌아왔다")

        everyoneJoins(after.join)
        XCTAssertTrue(after.publicState().disconnectedPlayers.isEmpty)
        XCTAssertEqual(rolesAfter, rolesBefore, "모두 하던 역할 그대로다")
        XCTAssertEqual(after.publicState().players, before.publicState().players, "낸 표도 그대로다")
        XCTAssertEqual(after.publicState().leaderID, before.publicState().leaderID)

        // 남은 두 사람만 표를 내면 다음으로 넘어간다
        ids.suffix(2).forEach { after.handle(.teamVote(playerID: $0, approve: false)) }
        XCTAssertEqual(after.phase, .voteResult)
        XCTAssertTrue(after.publicState().lastVoteApproved)
    }

    /// 대기실에서 꺼졌으면 방장만 남기고, 나머지는 새로 들어오면 된다.
    func testLobbyReopensWithOnlyTheHost() throws {
        let before = GameEngine()
        everyoneJoins(before.join)
        let after = GameEngine()
        after.restore(try reopened(before.snapshot()))
        XCTAssertEqual(after.players.map(\.id), [host])
        everyoneJoins(after.join)
        XCTAssertEqual(after.players.map(\.name), before.players.map(\.name))
    }

    // MARK: - 라이어 게임

    func testLiarGoesOnWithTheSameWordAndLiar() throws {
        let before = LiarEngine()
        everyoneJoins(before.join)
        before.handle(host, .startGame)
        ids.forEach { before.handle($0, .confirmWord) }

        var stateAfter: LiarGameState?
        var words: [UUID: LiarPrivateInfo] = [:]
        let after = LiarEngine()
        after.onStateChange = { stateAfter = $0 }
        after.onPrivateInfo = { words[$0] = $1 }
        after.restore(try reopened(before.snapshot()))
        everyoneJoins(after.join)

        XCTAssertEqual(after.secretWord, before.secretWord)
        XCTAssertEqual(after.liarID, before.liarID)
        XCTAssertEqual(words.filter { $0.value.isLiar }.map(\.key), [before.liarID])
        XCTAssertEqual(stateAfter?.phase, .describing)

        stateAfter?.speakingOrder.forEach { after.handle($0, .finishSpeech) }
        XCTAssertEqual(stateAfter?.phase, .voting)
        let liar = try XCTUnwrap(after.liarID)
        let scapegoat = try XCTUnwrap(ids.first { $0 != liar })
        ids.forEach { after.handle($0, .vote(targetID: $0 == liar ? scapegoat : liar)) }
        XCTAssertEqual(stateAfter?.phase, .liarGuess)
        after.handle(liar, .guessWord(after.secretWord))
        XCTAssertEqual(stateAfter?.liarWins, true)
    }

    // MARK: - 달 없는 밤

    func testWolfNightEndsTheSameWay() throws {
        var cards: [UUID: WolfPrivateInfo] = [:]
        let before = WolfEngine()
        before.onPrivateInfo = { cards[$0] = $1 }
        everyoneJoins(before.join)
        before.handle(host, .startGame)
        // 밤손님이 카드를 훔친 뒤(있다면) 꺼진다
        if let robber = cards.first(where: { $0.value.role == .robber })?.key {
            before.handle(robber, .nightAction(targets: [ids.first { $0 != robber }!], centers: []))
        }

        var stateAfter: WolfGameState?
        var cardsAfter: [UUID: WolfPrivateInfo] = [:]
        let after = WolfEngine()
        after.onStateChange = { stateAfter = $0 }
        after.onPrivateInfo = { cardsAfter[$0] = $1 }
        after.restore(try reopened(before.snapshot()))
        everyoneJoins(after.join)
        XCTAssertEqual(cardsAfter, cards, "역할과 밤에 본 것이 그대로다")
        XCTAssertEqual(stateAfter?.phase, .night)

        before.forceAdvance(by: host)
        after.forceAdvance(by: host)
        XCTAssertEqual(stateAfter?.phase, .day)
        XCTAssertEqual(after.gmSecrets(), before.gmSecrets(), "카드가 바뀐 결과도 같다")
        XCTAssertEqual(after.gmNote(), before.gmNote(), "가운데 카드도 같다")
    }

    // MARK: - 달빛 화실

    func testSketchKeepsTheDrawingAndScores() throws {
        var stateBefore: SketchGameState?
        let before = SketchEngine()
        before.onStateChange = { stateBefore = $0 }
        before.guaranteeFirstDrawer = host
        everyoneJoins(before.join)
        before.handle(host, .startGame)
        before.handle(host, .chooseWord(before.wordChoices[0]))
        before.handle(host, .addStroke(SketchStroke(points: [SketchPoint(x: 0.1, y: 0.2)], colorIndex: 1, width: 8)))
        before.handle(ids[1], .guess(before.secretWord))

        var stateAfter: SketchGameState?
        let after = SketchEngine()
        after.onStateChange = { stateAfter = $0 }
        after.restore(try reopened(before.snapshot()))
        everyoneJoins(after.join)
        XCTAssertEqual(stateAfter?.strokes, stateBefore?.strokes)
        XCTAssertEqual(stateAfter?.chat, stateBefore?.chat)
        XCTAssertEqual(stateAfter?.solvedIDs, [ids[1]])
        XCTAssertEqual(stateAfter?.drawerID, host)

        ids.dropFirst(2).forEach { after.handle($0, .guess(before.secretWord)) }
        XCTAssertEqual(stateAfter?.phase, .roundResult)
        XCTAssertEqual(stateAfter?.scores[ids[1].uuidString], SketchRules.guesserPoints(rank: 1),
                       "꺼지기 전에 맞힌 점수가 남아 있다")
    }

    // MARK: - 홈의 '이어서 하기'

    @MainActor
    func testHostSeesResumeAfterRelaunchAndClosingTheRoomForgetsIt() async throws {
        let first = GameViewModel()
        defer { first.forgetLastRoom() }
        first.playerName = "달님"
        first.hostGame(kind: .liar)
        try await Task.sleep(for: .milliseconds(300))
        let room = try XCTUnwrap(first.lastRoom)
        XCTAssertTrue(room.isMine)

        // 앱이 꺼졌다 켜졌다. 그사이 닉네임을 바꿔도 방은 같은 방이다
        let second = GameViewModel()
        XCTAssertEqual(second.lastRoom, room)
        second.playerName = "별님"
        second.rejoinLastRoom()
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertEqual(second.mode, .hosting)
        XCTAssertEqual(second.gameKind, .liar)
        XCTAssertEqual(second.lastRoom, room)
        XCTAssertEqual(second.liarState?.players.map(\.name), ["달님"])

        second.leaveGame()
        XCTAssertNil(second.lastRoom)
        XCTAssertNil(GameViewModel().lastRoom, "방을 닫으면 더 이어 할 것이 없다")
    }

    @MainActor
    func testPracticeDoesNotTouchTheRememberedRoom() async throws {
        let game = GameViewModel()
        defer { game.forgetLastRoom() }
        game.hostGame(kind: .liar)
        try await Task.sleep(for: .milliseconds(300))
        let relaunched = GameViewModel()
        relaunched.startDemo(kind: .sketch)
        try await Task.sleep(for: .milliseconds(300))
        relaunched.leaveGame()
        XCTAssertEqual(relaunched.lastRoom?.isMine, true)
        relaunched.rejoinLastRoom()
        XCTAssertEqual(relaunched.gameKind, .liar)
        relaunched.leaveGame()
    }
}
