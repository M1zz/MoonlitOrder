import Foundation
import GameKit
import os
import UIKit

/// 방 코드: 숫자 여섯 자리. 가까이든 멀리든 이 코드를 치면 같은 방에 모인다.
enum RoomCode {
    static let length = 6

    static func make() -> String {
        String(Int.random(in: 100_000..<1_000_000))
    }

    /// 사람이 친 글에서 숫자만 남긴다. 여섯 자리가 아니면 nil.
    static func normalize(_ text: String) -> String? {
        let digits = text.unicodeScalars.compactMap { scalar -> Character? in
            // 전각 · 아랍 숫자로 쳐도 받는다
            scalar.properties.numericType == .decimal
                ? scalar.properties.numericValue.map { Character(String(Int($0))) } : nil
        }
        return digits.count == length ? String(digits) : nil
    }

    /// Game Center 가 같은 방끼리만 묶게 하는 번호. 0 은 "묶음 없음" 이라 비켜 둔다.
    static func group(for code: String) -> Int {
        1_000_000 + (Int(code) ?? 0)
    }

    /// 읽기 쉽게 세 자리씩: "482 913".
    static func spaced(_ code: String) -> String {
        guard code.count == length else { return code }
        return code.prefix(3) + " " + code.suffix(3)
    }
}

/// Game Center 로그인. 방을 열 때는 조용히 보고(로그인 창을 띄우지 않는다),
/// 코드로 들어가려 할 때만 로그인 창을 보인다.
@MainActor
enum GameCenterAuth {

    /// 멀리서 함께 할 수 있는 상태인가.
    static var isReady: Bool {
        GKLocalPlayer.local.isAuthenticated && !GKLocalPlayer.local.isMultiplayerGamingRestricted
    }

    static func signIn(presenting: Bool) async -> Bool {
        if GKLocalPlayer.local.isAuthenticated { return isReady }
        return await withCheckedContinuation { continuation in
            var answered = false
            func answer(_ value: Bool) {
                guard !answered else { return }
                answered = true
                continuation.resume(returning: value)
            }
            GKLocalPlayer.local.authenticateHandler = { controller, _ in
                Task { @MainActor in
                    if let controller {
                        // 로그인이 필요하다. 창을 띄우면 닫힌 뒤 이 핸들러가 한 번 더 불린다.
                        guard presenting, let top = topViewController() else { return answer(false) }
                        top.present(controller, animated: true)
                    } else {
                        answer(isReady)
                    }
                }
            }
        }
    }

    private static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive && $0.session.role == .windowApplication }   // TV 화면은 빼고
        var top = scene?.keyWindow?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}

/// 방 코드 하나로 묶인 Game Center 실시간 연결.
///
/// 애플 서버가 사이를 이어 주므로 근거리 연결의 릴레이 트리가 필요 없다.
/// 방장은 모든 사람에게 바로 보내고, 참가자는 방장에게만 보낸다.
///
/// 같은 코드를 친 사람은 누구든 한 매치에 묶일 수 있어서(방장 없이 참가자끼리만 먼저 묶이기도 한다)
/// 누가 방장인지는 메시지로 가린다: 방장만 보내는 종류(`senderPlayerID == nil`)를 처음 보낸 사람이 방장이다.
/// 방장을 못 만난 매치는 버리고 다시 찾는다.
///
/// 모든 접근은 메인에서 한다.
final class GameCenterRoom: NSObject {

    enum Role { case host, client }

    private static let log = Logger(subsystem: "MoonlitOrder", category: "GameCenterRoom")
    /// 참가자: 매치에 묶인 뒤 이만큼 안에 방장을 못 만나면 다시 찾는다.
    private static let hostWait: Duration = .seconds(12)

    let role: Role
    let code: String

    /// 받은 메시지와 보낸 사람(Game Center 플레이어 ID).
    var onMessage: ((NetMessage, String) -> Void)?
    /// 방장: 누가 끊겼다.
    var onPlayerLeft: ((String) -> Void)?
    /// 참가자: 매치에 묶였다(또는 새 사람이 들어왔다). 방장에게 참가 요청을 보낼 때.
    var onLinkUp: (() -> Void)?
    /// 참가자: 방장과 끊겼다. 스스로 다시 찾는다.
    var onConnectionLost: (() -> Void)?

    private var match: GKMatch?
    private var hostPlayer: GKPlayer?
    private var searchTask: Task<Void, Never>?
    private var isOpen = true
    private var isStopped = false

    init(role: Role, code: String) {
        self.role = role
        self.code = code
        super.init()
    }

    /// 지금 이어져 있는 사람이 있는가.
    var hasPlayers: Bool { !(match?.players.isEmpty ?? true) }

    // MARK: - 시작 · 멈춤

    func start() {
        guard searchTask == nil else { return }
        searchTask = Task { @MainActor [weak self] in
            while let self, !self.isStopped, !Task.isCancelled {
                await self.searchOnce()
            }
        }
    }

    func stop() {
        isStopped = true
        searchTask?.cancel()
        searchTask = nil
        GKMatchmaker.shared().cancel()
        dropMatch()
    }

    /// 방장: 자리가 있는 동안만 새 사람을 받는다. 다 찼거나 게임 중이면 찾기를 쉰다.
    func setOpen(_ open: Bool) {
        guard role == .host, open != isOpen else { return }
        isOpen = open
        if !open { GKMatchmaker.shared().cancel() }
    }

    @MainActor
    private func searchOnce() async {
        do {
            switch role {
            case .host:
                guard isOpen else { return try await Task.sleep(for: .seconds(1)) }
                if let match, !match.players.isEmpty {
                    try await GKMatchmaker.shared().addPlayers(to: match, matchRequest: request())
                } else {
                    dropMatch()
                    adopt(try await GKMatchmaker.shared().findMatch(for: request()))
                }
            case .client:
                guard match == nil else { return try await Task.sleep(for: .seconds(1)) }
                let found = try await GKMatchmaker.shared().findMatch(for: request())
                adopt(found)
                onLinkUp?()
                // 방장 없이 참가자끼리만 묶였으면 버리고 다시 찾는다.
                try await Task.sleep(for: Self.hostWait)
                if match === found, hostPlayer == nil {
                    Self.log.info("방장을 못 만나 다시 찾는다")
                    dropMatch()
                }
            }
        } catch is CancellationError {
            return
        } catch {
            // 찾기를 멈췄거나(자리 닫음) 네트워크가 잠깐 끊겼다. 조금 쉬고 다시.
            Self.log.info("찾기 실패: \(error.localizedDescription)")
            try? await Task.sleep(for: .seconds(2))
        }
    }

    private func request() -> GKMatchRequest {
        let request = GKMatchRequest()
        request.minPlayers = 2
        request.maxPlayers = GKMatchRequest.maxPlayersAllowedForMatch(of: .peerToPeer)
        request.playerGroup = RoomCode.group(for: code)
        return request
    }

    private func adopt(_ found: GKMatch) {
        guard !isStopped else { return found.disconnect() }
        found.delegate = self
        match = found
        hostPlayer = nil
    }

    private func dropMatch() {
        match?.delegate = nil
        match?.disconnect()
        match = nil
        hostPlayer = nil
    }

    // MARK: - 보내기

    func broadcast(_ message: NetMessage) {
        guard let match, !match.players.isEmpty, let data = NetCoder.encode(message) else { return }
        do {
            try match.sendData(toAllPlayers: data, with: .reliable)
        } catch {
            Self.log.error("전체 전송 실패(\(data.count)바이트): \(error.localizedDescription)")
        }
    }

    func send(_ message: NetMessage, to playerID: String) {
        guard let match, let player = match.players.first(where: { $0.gamePlayerID == playerID }),
              let data = NetCoder.encode(message) else { return }
        send(data, to: [player], in: match)
    }

    /// 참가자 → 방장. 아직 누가 방장인지 모르면 모두에게 보낸다(방장만 듣는다).
    func sendToHost(_ message: NetMessage) {
        guard let match, !match.players.isEmpty, let data = NetCoder.encode(message) else { return }
        send(data, to: hostPlayer.map { [$0] } ?? match.players, in: match)
    }

    private func send(_ data: Data, to players: [GKPlayer], in match: GKMatch) {
        do {
            try match.send(data, to: players, dataMode: .reliable)
        } catch {
            Self.log.error("전송 실패(\(data.count)바이트): \(error.localizedDescription)")
        }
    }
}

extension GameCenterRoom: GKMatchDelegate {

    func match(_ match: GKMatch, didReceive data: Data, fromRemotePlayer player: GKPlayer) {
        DispatchQueue.main.async { [weak self] in
            guard let self, match === self.match, let message = NetCoder.decode(data) else { return }
            let fromHost = message.senderPlayerID == nil
            switch self.role {
            case .host:
                // 방장이 듣는 것은 참가자가 올려 보낸 것뿐이다.
                guard !fromHost else { return }
            case .client:
                // 다른 참가자가 방장을 찾느라 뿌린 것은 내 것이 아니다.
                guard fromHost else { return }
                if self.hostPlayer == nil { self.hostPlayer = player }
            }
            self.onMessage?(message, player.gamePlayerID)
        }
    }

    func match(_ match: GKMatch, player: GKPlayer, didChange state: GKPlayerConnectionState) {
        DispatchQueue.main.async { [weak self] in
            guard let self, match === self.match else { return }
            switch (self.role, state) {
            case (.client, .connected):
                // 늦게 들어온 사람이 방장일 수 있다. 아직 못 만났으면 다시 참가를 청한다.
                if self.hostPlayer == nil { self.onLinkUp?() }
            case (.client, .disconnected):
                guard player == self.hostPlayer else { return }
                self.dropMatch()          // 찾기 고리가 같은 코드로 다시 찾는다
                self.onConnectionLost?()
            case (.host, .disconnected):
                self.onPlayerLeft?(player.gamePlayerID)
            default:
                break
            }
        }
    }

    func match(_ match: GKMatch, didFailWithError error: Error?) {
        DispatchQueue.main.async { [weak self] in
            guard let self, match === self.match else { return }
            Self.log.error("매치 오류: \(error?.localizedDescription ?? "-")")
            let players = match.players.map(\.gamePlayerID)
            self.dropMatch()
            switch self.role {
            case .host: players.forEach { self.onPlayerLeft?($0) }
            case .client: self.onConnectionLost?()
            }
        }
    }
}
