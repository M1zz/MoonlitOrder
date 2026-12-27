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

    init() { search() }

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

    func refresh() { service?.refreshAfterForeground() }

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
            now { $0.rooms = hosts.filter { TVRoom.isSketch($0.gameName) } }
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
