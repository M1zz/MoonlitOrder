import SwiftUI

struct LobbyView: View {
    @EnvironmentObject var game: GameViewModel
    let state: PublicGameState
    @State private var kickTarget: PlayerPublic?
    @AppStorage(NewDesign.key) private var newDesign = false

    private var countOK: Bool {
        GameRules.playerRange.contains(state.players.count)
    }

    private func canKick(_ p: PlayerPublic) -> Bool {
        game.isHost && !game.isDemo && !p.isHost
    }

    var body: some View {
        if newDesign {
            NewLobbyView(title: String(localized: "달빛 결사"),
                         players: state.players,
                         range: GameRules.playerRange,
                         note: state.players.count >= GameRules.playerRange.lowerBound ? shadowCountText : nil) {
                game.startGame()
            }
        } else {
            legacyBody
        }
    }

    private var legacyBody: some View {
        VStack(spacing: 18) {
            HStack {
                Button {
                    game.leaveGame()
                } label: {
                    Label("나가기", systemImage: "xmark")
                        .foregroundColor(.white.opacity(0.8))
                }
                Spacer()
                Text(game.isHost ? String(localized: "내가 만든 방") : String(localized: "대기실"))
                    .font(.headline)
                    .foregroundColor(.white)
                Spacer()
                // 좌우 균형용 투명 요소
                Label("나가기", systemImage: "xmark").opacity(0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            VStack(spacing: 4) {
                Image(systemName: "moon.stars.fill")
                    .font(.largeTitle)
                    .foregroundColor(Theme.gold)
                Text("달빛 결사")
                    .font(.title.weight(.heavy))
                    .foregroundColor(.white)
                Text("참가자 \(state.players.count)명 · \(GameRules.playerRange.lowerBound)~\(GameRules.playerRange.upperBound)명 필요")
                    .font(.subheadline)
                    .foregroundColor(countOK ? Theme.moonlit : .white.opacity(0.6))
            }

            if game.isHost, let code = game.roomCode {
                RoomCodeBadge(code: code)
            }

            ScrollView {
                VStack(spacing: 8) {
                    ForEach(state.players) { p in
                        PlayerRow(player: p, isMe: p.id == game.playerID,
                                  onKick: canKick(p) ? { kickTarget = p } : nil)
                    }
                }
                .padding(.horizontal, 20)
            }

            if state.players.count >= GameRules.playerRange.lowerBound {
                shadowCountInfo
            }

            if game.isDemo {
                Text("게임방법 배우기: 봇들이 입장하고 있어요.\n인원이 모이면 '게임 시작'을 눌러 시작하세요.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundColor(Theme.gold)
            }

            if game.isHost {
                Button {
                    game.startGame()
                } label: {
                    Text(String(localized: "게임 시작"))
                }
                .buttonStyle(BigButtonStyle())
                .disabled(!countOK)
                .opacity(countOK ? 1 : 0.5)
                .padding(.horizontal, 20)
            } else {
                Text("호스트가 게임을 시작하기를 기다리는 중…")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.6))
                    .padding(.bottom, 8)
            }
        }
        .padding(.bottom, 16)
        .confirmationDialog(kickTarget.map { String(localized: "\($0.name) 님을 내보낼까요?") } ?? "",
                            isPresented: Binding(get: { kickTarget != nil },
                                                 set: { if !$0 { kickTarget = nil } }),
                            titleVisibility: .visible,
                            presenting: kickTarget) { target in
            Button("내보내기", role: .destructive) { game.kickPlayer(target.id) }
            Button("취소", role: .cancel) {}
        }
    }

    private var shadowCountInfo: some View {
        let n = state.players.count
        let shadows = GameRules.shadowCount(for: n)
        return Text("이 인원이면 그림자 진영 \(shadows)명 · 달빛 결사 \(n - shadows)명")
            .font(.caption)
            .foregroundColor(.white.opacity(0.55))
    }

    private var shadowCountText: String {
        let n = state.players.count
        let shadows = GameRules.shadowCount(for: n)
        return String(localized: "이 인원이면 그림자 진영 \(shadows)명 · 달빛 결사 \(n - shadows)명")
    }
}
