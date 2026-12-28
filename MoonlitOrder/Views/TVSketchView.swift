import SwiftUI

// 외부 화면(→ TVBoard.swift)과 Apple TV 앱(→ MoonlitOrderTV)이 함께 쓴다. 공개 상태만 받는다.

// MARK: - 달빛 화실 게임판

/// 멀리서 보는 화면. 1920×1080 으로 짜서 TV 크기에 맞춰 통째로 키우고 줄인다.
struct TVSketchView: View {
    let state: SketchGameState
    /// 화면에 그대로 뜰 방 코드 ("482 913"). Apple TV 앱은 코드를 모르므로 nil.
    var roomCode: String?

    private static let canvas = CGSize(width: 1920, height: 1080)

    var body: some View {
        GeometryReader { geo in
            content
                .padding(60)
                .frame(width: Self.canvas.width, height: Self.canvas.height)
                .scaleEffect(min(geo.size.width / Self.canvas.width, geo.size.height / Self.canvas.height))
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .foregroundColor(.white)
        .dynamicTypeSize(.large)   // 폰의 글자 크기 설정이 TV 짜임을 흔들지 않게
    }

    @ViewBuilder
    private var content: some View {
        switch state.phase {
        case .lobby:    lobby
        case .gameOver: gameOver
        case .wordSelect, .drawing, .roundResult:
            HStack(spacing: 60) {
                board
                VStack(alignment: .leading, spacing: 32) {
                    Group {
                        header
                        hint
                    }
                    .fixedSize(horizontal: false, vertical: true)   // 사람이 많아도 제시어는 크게
                    TVPlayerGrid(state: state)
                    guesses
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
    }

    // MARK: 대기실

    private var lobby: some View {
        VStack(spacing: 40) {
            VStack(spacing: 12) {
                Text("달빛 화실").font(.system(size: 96, weight: .heavy))
                Text("한 명이 그리고 나머지가 맞히는 그림 놀이")
                    .font(.system(size: 40)).foregroundColor(.white.opacity(0.75))
            }
            if let roomCode {
                VStack(spacing: 4) {
                    Text("방 코드").font(.system(size: 36)).foregroundColor(.white.opacity(0.75))
                    Text(roomCode)
                        .font(.system(size: 88, weight: .bold).monospacedDigit())
                        .foregroundColor(Theme.gold)
                }
            }
            TVPlayerGrid(state: state)
                .frame(maxWidth: 1300)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: 그리는 동안 · 라운드 결과

    private var board: some View {
        SketchCanvasView(strokes: state.strokes)
            .overlay {
                if state.phase == .wordSelect {
                    Text("\(state.drawer?.name ?? "화가")님이 제시어를 고르는 중…")
                        .font(.system(size: 44, weight: .bold))
                        .multilineTextAlignment(.center)
                        .foregroundColor(.black.opacity(0.75))   // 종이색 위
                        .padding(48)
                }
            }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                Text("\(state.round) / \(state.totalRounds) 라운드")
                    .font(.system(size: 52, weight: .heavy))
                if let drawer = state.drawer {
                    Label(String(localized: "화가: \(drawer.name)"), systemImage: "paintbrush.pointed.fill")
                        .font(.system(size: 38, weight: .semibold))
                        .foregroundColor(Theme.mint)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            Spacer()
            if let seconds = state.phaseSeconds {
                TVTimer(seconds: seconds, startedAt: state.phaseStartedAt)
            }
        }
    }

    @ViewBuilder
    private var hint: some View {
        switch state.phase {
        case .drawing:
            HStack(spacing: 24) {
                Text(state.category)
                    .font(.system(size: 36, weight: .bold))
                    .padding(.horizontal, 24).padding(.vertical, 8)
                    .background(Capsule().fill(Theme.mint.opacity(0.15)))
                    .foregroundColor(Theme.mint)
                Text(String(repeating: "○ ", count: max(state.wordLength, 0)))
                    .font(.system(size: 44, weight: .bold))
                Spacer(minLength: 0)
                Label("\(state.solvedIDs.count)/\(state.guesserCount) 정답", systemImage: "checkmark.seal.fill")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(Theme.right)
                    .layoutPriority(1)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
        case .roundResult:
            VStack(alignment: .leading, spacing: 0) {
                Text("제시어는").font(.system(size: 36)).foregroundColor(.white.opacity(0.75))
                Text(state.revealedWord ?? "-")
                    .font(.system(size: 96, weight: .heavy))
                    .foregroundColor(Theme.gold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
            }
        default:
            EmptyView()
        }
    }

    /// 최근 추측. 사람이 많으면 남은 자리에 온전히 들어가는 만큼만 보인다.
    private var guesses: some View {
        ViewThatFits(in: .vertical) {
            ForEach((1...6).reversed(), id: \.self) { guessLines($0) }
            Color.clear
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
    }

    private func guessLines(_ count: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(state.chat.suffix(count)) { line in
                HStack(spacing: 16) {
                    Text(line.name).fontWeight(.bold)
                        .foregroundColor(line.correct ? Theme.right : Theme.mint)
                    Text(line.text)
                        .foregroundColor(line.correct ? Theme.right : .white.opacity(0.9))
                }
                .font(.system(size: 36))
                .lineLimit(1)
            }
        }
    }

    // MARK: 게임 종료

    private var gameOver: some View {
        VStack(spacing: 48) {
            VStack(spacing: 16) {
                Image(systemName: "trophy.fill").font(.system(size: 110))
                Text(state.winnerNames.isEmpty
                     ? String(localized: "게임 종료")
                     : String(localized: "\(state.winnerNames.joined(separator: ", ")) 승리!"))
                    .font(.system(size: 96, weight: .heavy))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
            }
            .foregroundColor(Theme.gold)
            TVPlayerGrid(state: state)
                .frame(maxWidth: 1300)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// 참가자와 점수. 게임이 끝나면 순위 순서로 선다.
private struct TVPlayerGrid: View {
    let state: SketchGameState

    private var players: [PlayerPublic] {
        state.phase == .gameOver ? state.ranking.map(\.player) : state.players
    }

    var body: some View {
        let columns = players.count > 5 ? 2 : 1
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: columns), spacing: 12) {
            ForEach(players) { row($0) }
        }
    }

    private func row(_ player: PlayerPublic) -> some View {
        let solved = state.phase != .gameOver && state.solvedIDs.contains(player.id)
        let gain = state.phase == .roundResult ? state.lastRoundGains[player.id.uuidString] ?? 0 : 0
        return HStack(spacing: 14) {
            Text(player.name).fontWeight(.semibold)
            if state.phase != .gameOver, player.id == state.drawerID {
                Image(systemName: "paintbrush.pointed.fill").foregroundColor(Theme.mint)
            }
            if solved, gain == 0 {   // 얻은 점수가 뜨면 맞힌 표시는 겹친다
                Image(systemName: "checkmark.circle.fill").foregroundColor(Theme.right)
            }
            Spacer(minLength: 0)
            if gain > 0 {
                Text(TextDirection.isolated("+\(gain)")).foregroundColor(Theme.right)
            }
            if state.phase != .lobby {
                Text("\(state.scores[player.id.uuidString] ?? 0)")
                    .fontWeight(.bold).monospacedDigit().foregroundColor(Theme.gold)
            }
        }
        .font(.system(size: 34))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.horizontal, 24)
        .frame(height: 60)
        .cardStyle()
        .opacity(player.isConnected ? 1 : 0.4)
    }
}

private struct TVTimer: View {
    let seconds: Int
    let startedAt: Date

    var body: some View {
        TimelineView(.periodic(from: startedAt, by: 1)) { context in
            let remaining = max(0, seconds - Int(context.date.timeIntervalSince(startedAt)))
            Text("\(remaining)")
                .font(.system(size: 88, weight: .heavy).monospacedDigit())
                .foregroundColor(remaining <= 10 ? Theme.shadow : .white)
        }
    }
}
