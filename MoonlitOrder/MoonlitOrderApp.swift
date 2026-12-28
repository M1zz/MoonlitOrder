import SwiftUI
import TipKit
import LeeoKit

@main
struct MoonlitOrderApp: App {
    #if os(iOS) && !targetEnvironment(macCatalyst)
    @UIApplicationDelegateAdaptor(MoonlitOrderAppDelegate.self) private var appDelegate
    #endif
    @StateObject private var game = GameViewModel.shared

    init() {
        // 백업 금고 — 예약된 복원 적용 · 매일/업데이트 직전 백업. 아래가 기록을 읽고 쓰기 전에 먼저.
        // (bootstrap 도 금고를 켜지만 그 전에 기록을 읽으므로 여기서 먼저 켠다. 두 번째 부름은 아무것도 안 한다)
        LeeoVault.start(MoonlitOrderSpec.self)

        // 첫 실행 안내가 생기기 전부터 쓰던 사람에게는 안내를 띄우지 않는다 (뷰모델이 ID 를 만들기 전에 판단).
        MoonlitOrderOnboarding.skipForExistingPlayers()

        // 사용량 기록 · 크래시 진단 · 익명 사용 통계 · 원격 킬스위치. 실패해도 게임은 그대로 돈다.
        // 통계·진단 스위치는 지난 실행에 받아 둔 값으로 판단한다(이번 갱신은 다음 실행부터 반영).
        LeeoKit.bootstrap(
            MoonlitOrderSpec.self,
            flags: MoonlitOrderFlag.self,
            diagnostics: LeeoRemoteFlags.isEnabled(MoonlitOrderFlag.diagnosticsEnabled),
            usageReporting: LeeoRemoteFlags.isEnabled(MoonlitOrderFlag.usageReportingEnabled))

        // 사용 팁 — 화면당 하나씩, TipKit 이 표시 빈도를 관리한다.
        try? Tips.configure([.displayFrequency(.daily)])
        if RootView.isScriptedLaunch { Tips.hideAllTipsForTesting() }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(game)
                // 방장이 TV 를 이으면 달빛 화실 게임판을 띄운다 (→ Views/TVBoard.swift)
                .tvBoard(game)
                .preferredColorScheme(.dark)
                .leeoSatisfactionCheck(MoonlitOrderSpec.self)
                // 개발자가 보낸 의견에 답장하면, 앱이 앞으로 올 때 답장을 시트로 보여 준다 (LeeoKit).
                .leeoFeedbackReplyNotice(MoonlitOrderSpec.self)
                // 유료가 되면 축하, 모든 사용자가 한 번은 감사를 받는다 (LeeoKit).
                .leeoCelebrations(appName: MoonlitOrderSpec.displayName)
                // 아이폰 듀오: 접힘을 재서 아래로 흘리고, 시트 · 알림창이 접힌 선을 비킨다 (LeeoKit Fold)
                .foldAware()
                // 숫자는 0-9 로 (아랍어에서 ١٢٣ 과 섞이지 않게 → Locale.app)
                .environment(\.locale, .app)
        }
        // Mac · Vision Pro 창의 처음 크기 — 두 쪽이 나란히 서는 넓이
        .defaultSize(width: 1100, height: 780)
    }
}

struct RootView: View {
    @EnvironmentObject var game: GameViewModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var showGMPreview = false
    @Environment(\.foldLayout) private var fold
    @Environment(\.horizontalSizeClass) private var sizeClass
    #if os(visionOS)
    /// LeeoKit 은 접히는 기기가 있는 iOS 에서만 창을 잰다.
    @State private var windowSize = CGSize.zero
    #else
    private var windowSize: CGSize { fold.windowSize }
    #endif
    @State private var showSupport = false
    @State private var showGraduation = false
    @State private var showSalePaywall = false
    /// 친구가 보낸 '링크로 한 판' — 앱이 깔려 있으면 링크가 여기로, 앱 클립에서 왔으면 처음 열 때 (→ ClipRound.swift)
    @State private var linkRound: ClipRound?
    /// 아이폰 듀오를 폈을 때 첫 화면 오른쪽(위)에 소개가 서는 게임 (→ FoldPanes.swift)
    @State private var foldMenuKind: GameViewModel.GameKind = .moonlit
    @AppStorage(MoonlitOrderOnboarding.hasSeenOnboardingKey) private var hasSeenOnboarding = false
    @ObservedObject private var shortcuts = ShortcutRouter.shared
    /// 새 짜임 미리 써 보기 (기본 꺼짐 → Views/NewLayout.swift)
    @AppStorage(NewDesign.key) private var newDesign = false

    /// 시연·스크린샷용 실행 인자로 켠 실행인가. 이때는 첫 실행 안내·팁을 띄우지 않는다.
    static var isScriptedLaunch: Bool {
        ProcessInfo.processInfo.arguments.contains { arg in
            arg.hasPrefix("-demo") || arg.hasPrefix("-kickPreview")
                || ["-gmPreview", "-autoHost", "-autoJoin", "-screenshotScene"].contains(arg)
        }
    }

    private var showOnboarding: Binding<Bool> {
        Binding(
            get: { !hasSeenOnboarding && !Self.isScriptedLaunch },
            set: { if !$0 { finishOnboarding() } })
    }

    /// 첫 실행 안내를 마쳤다 — 허브 품질 탭의 온보딩 줄(새 설치 중 안내를 지나 들어온 몫)에 남긴다.
    private func finishOnboarding() {
        guard !hasSeenOnboarding else { return }
        hasSeenOnboarding = true
        LeeoAnalyticsCenter.track(.custom(name: "onboarding_completed", parameters: [:]))
    }

    /// 두 쪽으로 나눌 자리. 넓은 아이패드 · Mac · Vision Pro 는 접히지 않지만 가로로 편 화면과 같은 짝을 세운다.
    /// Slide Over · 좁은 분할(compact)은 아이폰처럼 한 쪽만.
    private var paneLayout: FoldLayout {
        guard UIDevice.current.userInterfaceIdiom != .phone, sizeClass == .regular,
              windowSize != .zero else { return fold }
        return FoldLayout(posture: .innerLandscape, windowSize: windowSize)
    }

    var body: some View {
        // 접혀 있거나 보통 아이폰이면 고르는 쪽(이 화면)만 선다. 지금 화면 그대로.
        // 아이폰 듀오를 펴면 오른쪽(세로면 위)에 고른 게임의 소개 · 방의 현황이 선다 (→ Views/FoldPanes.swift).
        FoldSplitView {
            ZStack {
                switch game.mode {
                case .idle:
                    if newDesign {
                        NewHomeView(foldMenuKind: $foldMenuKind, showSupport: $showSupport)
                    } else {
                        HomeView(foldMenuKind: $foldMenuKind)
                    }
                case .browsing, .connecting:
                    if newDesign {
                        NewBrowseView()
                    } else {
                        BrowseView()
                    }
                case .hosting, .playing:
                    if game.showDemoIntro {
                        DemoIntroView()
                    } else if let liarState = game.liarState {
                        LiarRootView(state: liarState)
                    } else if let wolfState = game.wolfState {
                        WolfRootView(state: wolfState)
                    } else if let sketchState = game.sketchState {
                        SketchRootView(state: sketchState)
                    } else if let state = game.publicState {
                        if state.phase == .lobby {
                            LobbyView(state: state)
                        } else {
                            GameView(state: state)
                        }
                    } else {
                        ProgressView("연결 중…")
                            .tint(.white)
                    }
                }

                // 홈 화면에서만 노출되는 설정(지원) 진입점 (새 짜임은 내비게이션 막대에 있다)
                if game.mode == .idle, !newDesign {
                    VStack {
                        HStack {
                            Spacer()
                            Button {
                                showSupport = true
                            } label: {
                                Image(systemName: "gearshape")
                                    .font(.title3)
                                    .foregroundColor(.white.opacity(0.7))
                                    .padding(10)
                            }
                            .accessibilityLabel("설정")
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 8)
                    .padding(.top, 4)
                }
            }
        } result: {
            FoldResultPane(menuKind: foldMenuKind)
        }
        // 넓은 아이패드(모임 탁자 가운데)도 펼친 화면처럼 두 쪽으로 — 왼쪽은 고르기 · 게임, 오른쪽은 소개 · 방의 현황.
        .environment(\.foldLayout, paneLayout)
        #if os(visionOS)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { windowSize = $0 }
        .buttonStyle(.plain)   // 단추마다 제 바탕을 그리므로 시스템 바탕을 겹치지 않는다
        #endif
        .background(Theme.background.ignoresSafeArea())
        .sheet(isPresented: $showSupport) {
            MoonlitOrderSupportView()
        }
        // 단축어 · Siri 로 잠긴 게임의 방을 열려 했을 때
        .sheet(item: $game.lockedHostKind) { kind in
            ProPaywallView(lockedKind: kind)
        }
        // 할인 기간이면 앱을 연 뒤 한 번 할인 배너를 띄운다. 단추는 Pro 요금제를 연다 (LeeoKit).
        .leeoSaleBanner { showSalePaywall = true }
        .sheet(isPresented: $showSalePaywall) {
            ProPaywallView(source: "sale")
        }
        // 구독 6개월째 · 갱신 7일 전에 한 번씩, 홈에서만
        .sheet(isPresented: $showGraduation) {
            ProGraduationSheet()
        }
        .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
            if let round = ClipRound(url: activity.webpageURL) { linkRound = round }
        }
        .sheet(item: $linkRound) { LinkRoundSheet(round: $0) }
        .task { if let round = ClipRound.takeFromClip() { linkRound = round } }
        .task {
            // Pro 영수증 · 상품 · 구독을 읽는다. 팁도 같은 LeeoStore 가 맡는다(계약의 tipJar).
            await MoonlitPro.shared.refresh()
            guard MoonlitPro.shared.graduationIsDue, game.mode == .idle, hasSeenOnboarding,
                  !Self.isScriptedLaunch, shortcuts.pending == nil else { return }
            LeeoGraduation.markOffered()
            showGraduation = true
        }
        .fullScreenCover(isPresented: showOnboarding) {
            MoonlitOrderOnboardingView { finishOnboarding() }
                .foldConfined()
        }
        .onReceive(shortcuts.$pending) { _ in runPendingShortcut() }
        .onChange(of: hasSeenOnboarding) { _, _ in runPendingShortcut() }
        .alert("알림", isPresented: Binding(
            get: { game.errorMessage != nil },
            set: { if !$0 { game.errorMessage = nil } }
        )) {
            Button("확인", role: .cancel) { game.errorMessage = nil }
        } message: {
            Text(game.errorMessage ?? "")
        }
        .onChange(of: scenePhase) { _, newPhase in
            game.handleScenePhase(newPhase)
        }
        .onAppear {
            // 실행 인자로 게임방법(데모) 판을 바로 연다 (시뮬레이터 시연용)
            guard game.mode == .idle else { return }
            let args = ProcessInfo.processInfo.arguments
            if let scene = GameViewModel.screenshotScene {
                game.startScreenshotScene(scene)
            } else if args.contains("-demoLiar") {
                game.startDemo(kind: .liar)
            } else if args.contains("-demoWolf") {
                game.startDemo(kind: .wolf)
            } else if args.contains("-demoSketchAuto") {
                game.startDemo(kind: .sketch, auto: true)
            } else if args.contains("-demoSketch") {
                game.startDemo(kind: .sketch)
            } else if args.contains("-demo") {
                game.startDemo(kind: .moonlit)
            } else if args.contains("-kickPreviewGame") {
                game.startKickPreview(midGame: true)
            } else if args.contains("-kickPreview") {
                game.startKickPreview(midGame: false)
            } else if args.contains("-gmPreview") {
                // GM 패널 시연: 봇 게임을 열고 패널을 띄운 뒤 강제 진행까지 실행
                game.startKickPreview(midGame: true)
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { showGMPreview = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) { game.gmForceAdvance() }
            } else if args.contains("-autoHost") {
                // 멀티 기기 시연: 즉시 방을 연다
                if let name = argValue(args, "-playerName") { game.playerName = name }
                game.hostGame(kind: .moonlit)
            } else if args.contains("-autoJoin") {
                // 멀티 기기 시연: 발견되는 첫 방에 자동 참가
                if let name = argValue(args, "-playerName") { game.playerName = name }
                game.autoJoinRoom = true
                game.startBrowsing()
            }
        }
        .sheet(isPresented: $showGMPreview) {
            GMPanelView()
                .presentationDetents([.medium, .large])
        }
    }

    /// 단축어·Siri 로 받은 할 일을 실행한다. 첫 실행 안내를 다 본 뒤 홈 화면에서만 한다 —
    /// 게임 중이면 진행 중인 판을 깨지 않도록 버린다.
    private func runPendingShortcut() {
        guard let action = shortcuts.pending, hasSeenOnboarding || Self.isScriptedLaunch else { return }
        shortcuts.pending = nil
        guard game.mode == .idle else { return }
        showSupport = false

        switch action {
        case .browse:
            game.startBrowsing()
        case .host(let kind), .practice(let kind):
            guard kind.isRemotelyEnabled else {
                game.errorMessage = String(localized: "\(kind.displayName)은(는) 잠시 점검 중이에요. 다른 게임을 골라 주세요.")
                return
            }
            if case .host = action {
                game.hostGame(kind: kind)
            } else {
                game.startDemo(kind: kind)
            }
        }
    }

    /// 실행 인자에서 "-이름 값" 쌍의 값을 읽는다 (시연용)
    private func argValue(_ args: [String], _ name: String) -> String? {
        guard let i = args.firstIndex(of: name), args.indices.contains(i + 1) else { return nil }
        return args[i + 1]
    }
}
