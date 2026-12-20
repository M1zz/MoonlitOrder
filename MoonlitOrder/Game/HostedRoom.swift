import Foundation
import os

/// 방장이 열어 둔 방. 앱이 꺼져도 '이어서 하기' 로 같은 방 · 같은 판을 다시 연다.
/// 참가자들은 방 이름과 코드가 그대로라 하던 자리로 저절로 돌아온다.
struct HostedRoom: Codable {

    enum Game: Codable {
        case moonlit(GameEngine.Snapshot)
        case liar(LiarEngine.Snapshot)
        case wolf(WolfEngine.Snapshot)
        case sketch(SketchEngine.Snapshot)

        var kind: GameViewModel.GameKind {
            switch self {
            case .moonlit: return .moonlit
            case .liar:    return .liar
            case .wolf:    return .wolf
            case .sketch:  return .sketch
            }
        }
    }

    var hostName: String
    /// 멀리서 들어오는 방 코드. Game Center 에 로그인돼 있을 때만 있다.
    var code: String?
    var game: Game

    // MARK: - 저장

    private static let log = Logger(subsystem: "MoonlitOrder", category: "HostedRoom")
    private static let file = URL.applicationSupportDirectory.appending(path: "hostedRoom.json")

    static func load() -> HostedRoom? {
        guard let data = try? Data(contentsOf: file) else { return nil }   // 저장한 방이 없다
        do {
            return try JSONDecoder().decode(HostedRoom.self, from: data)
        } catch {
            log.error("저장한 방을 못 읽음: \(error.localizedDescription)")
            return nil
        }
    }

    func save() {
        do {
            try FileManager.default.createDirectory(at: .applicationSupportDirectory,
                                                    withIntermediateDirectories: true)
            try JSONEncoder().encode(self).write(to: Self.file, options: .atomic)
        } catch {
            Self.log.error("방을 저장하지 못함: \(error.localizedDescription)")
        }
    }

    static func forget() {
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        do {
            try FileManager.default.removeItem(at: file)
        } catch {
            log.error("저장한 방을 지우지 못함: \(error.localizedDescription)")
        }
    }
}
