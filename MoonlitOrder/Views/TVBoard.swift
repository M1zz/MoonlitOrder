//
//  TVBoard.swift
//  MoonlitOrder
//
//  TV로 함께 보기 (설정 ▸ 앞으로 만들 기능 ▸ 미리 써 보기 `tv.board`, 기본 꺼짐).
//  실행 인자 `-leeo.preview.tv.board YES` 로 켠다.
//  TV 가 없는 사람은 이 기능을 몰라도 된다 — TV 를 한 번이라도 이은 기기에서만 로드맵에 항목이 선다.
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
    private static let seenKey = "tv.seen"

    /// 이 기기를 TV 에 이은 적이 있는가.
    static func hasSeenTV(_ defaults: UserDefaults = .standard) -> Bool { defaults.bool(forKey: seenKey) }
    static func noteTV(_ defaults: UserDefaults = .standard) { defaults.set(true, forKey: seenKey) }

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
        #if os(iOS) && !targetEnvironment(macCatalyst)
        if #available(iOS 27.0, *) {
            modifier(TVBoardAccessory(game: game))
        } else {
            self
        }
        #else
        self   // Mac · Vision Pro 는 화면이 이미 크거나 스스로 비춘다
        #endif
    }
}

#if os(iOS) && !targetEnvironment(macCatalyst)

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
            .onAvailabilityChange { if $0 { TVBoard.noteTV() } }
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
        TVBoard.noteTV()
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
                TVSketchView(state: state, roomCode: game.roomCode.map(RoomCode.spaced))
            }
        }
        .preferredColorScheme(.dark)
        .environment(\.locale, .app)
    }
}
#endif
