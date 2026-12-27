//
//  TVBoard.swift
//  MoonlitOrder
//
//  TV로 함께 보기 (설정 ▸ 앞으로 만들 기능 ▸ 미리 써 보기 `tv.board`, 기본 꺼짐).
//  실행 인자 `-leeo.preview.tv.board YES` 로 켠다.
//
//  방장이 화면 미러링(AirPlay)이나 유선 어댑터로 TV 를 이으면, 폰 화면 대신 달빛 화실의 게임판이 뜬다.
//
//  - 스위치가 꺼졌거나, 방장이 아니거나, 달빛 화실이 아니면 창을 세우지 않는다 → 시스템이 폰 화면을 그대로 비춘다.
//  - TV 화면은 모두에게 가는 공개 상태(`SketchGameState`)만 받는다. 제시어 같은 비밀은 넘기지 않는다.
//
//  모두에게 낼 때: 스위치 대신 방장의 Pro 를 묻고, 로드맵 항목을 `.shipped` 로 옮긴다.
//

import Combine
import SwiftUI
import LeeoKit

enum TVBoard {
    static let previewID = "tv.board"

    /// TV 에 게임판을 띄울 때의 상태. nil 이면 폰 화면을 그대로 비춘다.
    static func state(isOn: Bool, isHost: Bool, sketch: SketchGameState?) -> SketchGameState? {
        isOn && isHost ? sketch : nil
    }
}

// MARK: - 외부 화면 (iOS 27 부터)

extension View {
    /// 외부 화면이 이어지면 게임판을 내준다. iOS 26 까지는 아래 `TVSceneDelegate` 가 같은 일을 한다.
    @ViewBuilder
    func tvBoard(_ game: GameViewModel) -> some View {
        if #available(iOS 27.0, *) {
            modifier(TVBoardAccessory(game: game))
        } else {
            self
        }
    }
}

@available(iOS 27.0, *)
private struct TVBoardAccessory: ViewModifier {
    @ObservedObject var game: GameViewModel
    @AppStorage(LeeoPreview.key(TVBoard.previewID)) private var isOn = false

    func body(content: Content) -> some View {
        let shows = TVBoard.state(isOn: isOn, isHost: game.isHost, sketch: game.sketchState) != nil
        content.sceneAccessory {
            ExternalNonInteractiveAccessory(isEnabled: .constant(shows)) {
                TVBoardRoot(game: game)
            }
        }
    }
}

// MARK: - 외부 화면 (iOS 26 까지)

/// 외부 화면이 이어졌을 때 그 장면을 `TVSceneDelegate` 에 맡긴다. 나머지 장면은 SwiftUI 가 하던 대로 한다.
final class MoonlitOrderAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        if #unavailable(iOS 27.0), session.role == .windowExternalDisplayNonInteractive {
            configuration.delegateClass = TVSceneDelegate.self
        }
        return configuration
    }
}

@MainActor
final class TVSceneDelegate: NSObject, UIWindowSceneDelegate {
    var window: UIWindow?
    private var changes: AnyCancellable?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let game = GameViewModel.shared
        let switched = NotificationCenter.default
            .publisher(for: UserDefaults.didChangeNotification).map { _ in () }
        changes = game.$sketchState.map { _ in () }
            .merge(with: switched)
            .receive(on: DispatchQueue.main)   // @Published 는 값이 바뀌기 직전에 알린다
            .sink { [weak self, weak scene] in
                guard let self, let scene else { return }
                self.refresh(on: scene, game: game)
            }
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        changes = nil
        window = nil
    }

    private func refresh(on scene: UIWindowScene, game: GameViewModel) {
        let shows = TVBoard.state(isOn: LeeoPreview.isOn(TVBoard.previewID),
                                  isHost: game.isHost, sketch: game.sketchState) != nil
        guard shows != (window != nil) else { return }
        guard shows else {
            window?.isHidden = true
            window?.windowScene = nil
            window = nil
            return
        }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: TVBoardRoot(game: game))
        window.isHidden = false
        self.window = window
    }
}

private struct TVBoardRoot: View {
    @ObservedObject var game: GameViewModel

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let state = game.sketchState {
                TVSketchView(state: state, roomCode: game.roomCode)
            }
        }
        .preferredColorScheme(.dark)
        .environment(\.locale, .app)
    }
}

// MARK: - 달빛 화실 게임판

/// 멀리서 보는 화면. 1920×1080 으로 짜서 TV 크기에 맞춰 통째로 키우고 줄인다.
struct TVSketchView: View {
    let state: SketchGameState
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
                    Text(RoomCode.spaced(roomCode))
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
