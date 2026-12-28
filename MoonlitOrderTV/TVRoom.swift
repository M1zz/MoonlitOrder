import Combine
import Foundation
import UIKit

/// TV 가 지켜보는 방. 이어지기만 하고 `.join` 은 보내지 않는다 (→ MultipeerService 의 '지켜보는 TV').
@MainActor
final class TVRoom: ObservableObject {
    @Published private(set) var rooms: [MultipeerService.DiscoveredHost] = []
    @Published private(set) var isWatching = false
    @Published private(set) var state: SketchGameState?
    @Published private(set) var connectionLost = false

    private var service: MultipeerService?

    func watch(_ room: MultipeerService.DiscoveredHost) {
        isWatching = true
        UIApplication.shared.isIdleTimerDisabled = true   // 보는 동안 화면 보호기가 끼어들지 않게
        service?.join(host: room)
    }

    /// 방에서 나와 다시 찾는다.
    func leave() {
        isWatching = false
        state = nil
        connectionLost = false
        UIApplication.shared.isIdleTimerDisabled = false
        search()
    }

    /// 화면이 앞에 섰다 — 처음 켰거나, 다른 앱에 갔다 돌아왔다.
    func refresh() {
        #if DEBUG
        if let scene = TVRoom.screenshotState { isWatching = true; state = scene; return }
        #endif
        if isWatching { service?.refreshAfterForeground() } else { search() }
    }

    private func search() {
        service?.stop()
        rooms = []
        let service = MultipeerService(role: .client, displayName: MultipeerService.watcherName(Self.shortID))
        self.service = service
        // 콜백은 모두 메인에서 온다. 이미 놓은 방의 늦은 소식은 흘려보낸다.
        func now(_ action: @escaping @MainActor (TVRoom) -> Void) {
            Task { @MainActor [weak self, weak service] in
                guard let self, let service, self.service === service else { return }
                action(self)
            }
        }
        service.onHostsChanged = { hosts in
            now { room in
                room.rooms = hosts.filter { TVRoom.isSketch($0.gameName) }
                // 시연 · 스크린샷용 실행 인자: 처음 보이는 방에 바로 들어간다 (아이폰 앱의 -autoJoin 과 같다)
                if !room.isWatching, let first = room.rooms.first,
                   ProcessInfo.processInfo.arguments.contains("-autoWatch") { room.watch(first) }
            }
        }
        service.onPeerConnected = { _ in now { $0.connectionLost = false } }
        service.onConnectionLost = { now { $0.connectionLost = true } }
        service.onMessage = { message, _ in
            now { room in
                switch message {
                case .sketchState(let state):
                    if state != room.state { room.state = state }
                case .hostEnded:
                    room.leave()
                default:
                    break
                }
            }
        }
        service.startBrowsing()
    }

    // MARK: - 달빛 화실 방 가려내기

    /// 방장은 게임 이름을 자기 언어로 알린다. TV 와 폰의 언어가 달라도 알아보도록 모든 언어의 이름과 견준다.
    nonisolated static func isSketch(_ gameName: String?) -> Bool {
        gameName.map(sketchNames.contains) ?? false
    }

    nonisolated private static let sketchNames: Set<String> = {
        let key = "달빛 화실"
        let names = Bundle.main.localizations.compactMap { language in
            Bundle.main.path(forResource: language, ofType: "lproj")
                .flatMap(Bundle.init(path:))?.localizedString(forKey: key, value: key, table: nil)
        }
        return Set(names + [key])
    }()

    private static let shortID: String = {
        let key = "tv.id"
        if let saved = UserDefaults.standard.string(forKey: key) { return saved }
        let id = String(UUID().uuidString.prefix(8))
        UserDefaults.standard.set(id, forKey: key)
        return id
    }()
}

#if DEBUG
extension TVRoom {
    /// `-screenshotScene lobby|draw|result|over` — 방 없이 견본 판을 띄운다. 스토어 스크린샷용 (아이폰 앱의 같은 인자와 짝).
    static var screenshotState: SketchGameState? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-screenshotScene"), args.indices.contains(i + 1) else { return nil }
        let names = [String(localized: "달토끼"), String(localized: "밤바람"), String(localized: "은하수"),
                     String(localized: "그믐달"), String(localized: "별지기")]
        let players = names.enumerated().map {
            PlayerPublic(id: UUID(), name: $1, isHost: $0 == 0, isConnected: true, hasActed: false)
        }
        let word = String(localized: "자동차")
        var state = SketchGameState()
        state.players = players
        guard args[i + 1] != "lobby" else { return state }

        state.round = 3
        state.totalRounds = 5
        state.drawerID = players[0].id
        state.scores = Dictionary(uniqueKeysWithValues: zip(players.map(\.id.uuidString), [175, 230, 160, 145, 85]))
        state.strokes = SketchStroke.sampleCar
        state.category = SketchRules.category(of: word)
        state.wordLength = word.count
        state.chat = [
            SketchChat(name: names[3], text: String(localized: "강아지?"), correct: false),
            SketchChat(name: names[1], text: String(localized: "정답을 맞혔어요! 🎉"), correct: true),
            SketchChat(name: names[4], text: String(localized: "모르겠다 ㅋㅋ"), correct: false),
        ]
        state.solvedIDs = [players[1].id]
        switch args[i + 1] {
        case "over":
            state.phase = .gameOver
        case "result":
            state.phase = .roundResult
            state.revealedWord = word
            state.solvedIDs = players.dropFirst().map(\.id)
            state.chat = [1, 2, 3, 4].map { SketchChat(name: names[$0], text: String(localized: "정답을 맞혔어요! 🎉"), correct: true) }
            state.lastRoundGains = Dictionary(uniqueKeysWithValues: zip(players.map(\.id.uuidString), [90, 100, 85, 70, 55]))
        default:
            state.phase = .drawing
            state.phaseSeconds = SketchRules.phaseSeconds(for: .drawing)
            state.phaseStartedAt = Date().addingTimeInterval(-26)
        }
        return state
    }
}
#endif
