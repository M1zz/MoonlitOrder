//
//  NewLayout.swift
//  MoonlitOrder
//
//  새 짜임 (설정 ▸ 앞으로 만들 기능 ▸ 새 디자인 미리 써 보기 `design.new`, 기본 꺼짐).
//  실행 인자 `-leeo.preview.design.new YES` 로 켠다.
//
//  본보기는 보드게임 상자를 꽂아 둔 선반이다 — 상자 옆면에는 이름과 인원만 있고, 설명은 상자를 꺼내야 보인다.
//  금색은 "누르면 일이 벌어지는 단추" 한 가지 뜻에만 쓴다.
//
//  - 첫 화면: 게임 네 줄 · 게임 참가 · 닉네임. 앱 이름 · 소개 글 · 게임별 설명 줄은 없다.
//  - 게임을 고르면 한 단계 들어가 방 만들기 · 연습 두 가지만 고른다(소개 글은 그 아래).
//    게임별 '게임 참가' 는 첫 화면의 '게임 참가' 하나로 모았다 — 목록이 방마다 게임 이름을 보여 준다.
//  - 방 찾기 · 대기실도 시스템 내비게이션 + List.
//
//  모두에게 낼 때: 이 파일의 화면을 기본으로 두고 HomeView · GameMenuView · BrowseView 와
//  LobbyView · PartyLobbyView 의 옛 몸통을 지운다(GameMenuView 는 펼친 화면의 오른쪽 판이 아직 쓴다).
//

import SwiftUI
import TipKit
import LeeoKit

enum NewDesign {
    static let key = LeeoPreview.key("design.new")
}

extension GameViewModel.GameKind {
    static let shelf: [GameViewModel.GameKind] = [.moonlit, .liar, .wolf, .sketch]

    var symbol: String {
        switch self {
        case .moonlit: return "moon.stars.fill"
        case .liar:    return "theatermasks.fill"
        case .wolf:    return "flame.fill"
        case .sketch:  return "paintbrush.pointed.fill"
        }
    }

    var playerRange: ClosedRange<Int> {
        switch self {
        case .moonlit: return GameRules.playerRange
        case .liar:    return LiarRules.playerRange
        case .wolf:    return WolfRules.playerRange
        case .sketch:  return SketchRules.playerRange
        }
    }

    /// 상자 뒷면의 소개 글.
    var summary: String {
        switch self {
        case .moonlit:
            return String(localized: "원정대에 숨어든 그림자 진영을 찾아내는 5~15인 정체 추리 게임. 미션 3회를 먼저 성공(또는 실패)시키는 진영이 승리합니다.")
        case .liar:
            return String(localized: "라이어만 빼고 모두 같은 제시어를 받는 3~15인 눈치 게임. 한 마디씩 설명한 뒤 라이어를 찾아내세요. 라이어는 잡혀도 제시어를 맞히면 역전승!")
        case .wolf:
            return String(localized: "도깨비가 숨어든 하룻밤의 3~15인 추리 게임. 밤사이 카드가 뒤바뀌고, 단 한 번의 투표로 승패가 갈립니다.")
        case .sketch:
            return String(localized: "매 라운드 한 명이 제시어를 그림으로 그리고, 나머지는 채팅으로 맞히는 3~15인 그림 놀이. 빨리 맞힐수록 높은 점수! 모두 한 번씩 그리면 최고 점수자가 승리합니다.")
        }
    }
}

private extension View {
    /// 달빛 바탕 위에 선 시스템 목록.
    func moonlitList() -> some View {
        self.scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .tint(Theme.gold)
    }
}

// MARK: - 첫 화면

struct NewHomeView: View {
    @EnvironmentObject var game: GameViewModel
    @Environment(\.foldLayout) private var fold
    @Binding var foldMenuKind: GameViewModel.GameKind
    @Binding var showSupport: Bool
    @ObservedObject private var pro = MoonlitPro.shared
    @FocusState private var nameFocused: Bool
    @State private var path: [GameViewModel.GameKind] = []
    /// 다가가기: 선반에서 꺼낸 상자가 그대로 그 게임 화면이 된다.
    @Namespace private var shelf

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    ForEach(GameViewModel.GameKind.shelf) { kind in
                        gameRow(kind)
                    }
                }

                Section {
                    Button {
                        nameFocused = false
                        game.startBrowsing()
                    } label: {
                        Label("게임 참가", systemImage: "antenna.radiowaves.left.and.right")
                    }
                    if let room = game.lastRoom {
                        Button {
                            nameFocused = false
                            game.rejoinLastRoom()
                        } label: {
                            LabeledContent {
                                Text("\(room.hostName)의 방")
                            } label: {
                                Label("이어서 하기", systemImage: "arrow.uturn.forward")
                            }
                        }
                        .swipeActions(edge: .trailing) {
                            Button("기록 지우기", role: .destructive) { game.forgetLastRoom() }
                        }
                    }
                }

                Section {
                    LabeledContent("닉네임") {
                        TextField("이름을 입력하세요", text: $game.playerName)
                            .multilineTextAlignment(.trailing)
                            .focused($nameFocused)
                            .submitLabel(.done)
                    }
                }
            }
            .moonlitList()
            #if !os(visionOS)
            .scrollDismissesKeyboard(.interactively)
            #endif
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSupport = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("설정")
                }
            }
            .navigationDestination(for: GameViewModel.GameKind.self) { kind in
                NewGameMenuView(kind: kind)
                    .leeoPushIn(id: kind, in: shelf)
            }
        }
    }

    @ViewBuilder
    private func gameRow(_ kind: GameViewModel.GameKind) -> some View {
        // 원격 킬스위치로 꺼진 게임은 '점검 중'으로 보이고 열리지 않는다.
        let enabled = kind.isRemotelyEnabled
        let label = HStack {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.displayName)
                    if !enabled {
                        Text("잠시 점검 중이에요. 곧 다시 열게요.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } icon: {
                Image(systemName: kind.symbol)
                    .foregroundStyle(.white)
            }
            Spacer()
            // 방장만 Pro — 줄은 그대로 눌린다(참가 · 연습은 무료).
            if !pro.canHost(kind) {
                Image(systemName: "lock.fill")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(Text("Pro 방장이 열 수 있어요"))
            }
            HStack(spacing: 4) {
                Image(systemName: "person.2")
                    .accessibilityHidden(true)
                Text(verbatim: "\(kind.playerRange.lowerBound)~\(kind.playerRange.upperBound)")
                    .monospacedDigit()
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .foregroundStyle(.white)

        Group {
            if fold.isUnfolded {
                // 펼친 화면: 오른쪽(위) 판의 소개가 바뀐다.
                Button {
                    nameFocused = false
                    foldMenuKind = kind
                } label: {
                    label
                }
                .accessibilityAddTraits(foldMenuKind == kind ? .isSelected : [])
            } else {
                NavigationLink(value: kind) { label.leeoPushInSource(id: kind, in: shelf) }
            }
        }
        .disabled(!enabled)
    }
}

// MARK: - 게임 하나 (방 만들기 · 연습)

struct NewGameMenuView: View {
    @EnvironmentObject var game: GameViewModel
    @ObservedObject private var pro = MoonlitPro.shared
    @State private var showsPaywall = false
    @State private var showsLinkRound = false
    let kind: GameViewModel.GameKind

    var body: some View {
        List {
            Section {
                Button {
                    guard pro.canHost(kind) else {
                        showsPaywall = true
                        return
                    }
                    game.hostGame(kind: kind)
                    HostRoomIntent.donate(kind)
                } label: {
                    Label("방 만들기", systemImage: pro.canHost(kind) ? "house.fill" : "lock.fill")
                }
                .accessibilityHint(pro.canHost(kind) ? Text(verbatim: "") : Text("Pro 방장이 열 수 있어요"))

                Button {
                    game.startDemo(kind: kind)
                } label: {
                    Label("게임방법 (봇과 연습)", systemImage: "questionmark.circle")
                }
                .popoverTip(PracticeTip(), arrowEdge: .top)

                // 라이어 게임은 링크 하나로도 한 판 — 앱이 없는 친구도 카드를 받는다 (→ LinkRoundSheet.swift)
                if kind == .liar {
                    Button { showsLinkRound = true } label: {
                        Label("링크로 한 판", systemImage: "link")
                    }
                }
            } footer: {
                Text(kind.summary)
            }
        }
        .moonlitList()
        .navigationTitle(kind.displayName)
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showsPaywall) {
            ProPaywallView(lockedKind: kind)
        }
        .sheet(isPresented: $showsLinkRound) { LinkRoundSheet() }
    }
}

// MARK: - 방 찾기

struct NewBrowseView: View {
    @EnvironmentObject var game: GameViewModel
    @State private var code = ""

    var body: some View {
        NavigationStack {
            List {
                if game.mode == .connecting {
                    Section {
                        HStack(spacing: 12) {
                            ProgressView()
                            Text("방에 연결하는 중…")
                        }
                    }
                } else {
                    // 멀리 있어도 방장이 불러 준 코드로 들어간다.
                    Section {
                        HStack {
                            TextField("방 코드 6자리", text: $code)
                                .keyboardType(.numberPad)
                                .textContentType(.oneTimeCode)
                                .font(.body.monospacedDigit())
                                .accessibilityLabel(Text("방 코드"))
                            Button("코드로 참가") {
                                game.join(code: code)
                            }
                            .buttonStyle(.borderless)
                            .disabled(RoomCode.normalize(code) == nil)
                        }
                    }

                    Section {
                        ForEach(game.hosts) { host in
                            Button {
                                game.join(host: host)
                            } label: {
                                LabeledContent {
                                    if let gameName = host.gameName {
                                        Text(gameName)
                                    }
                                } label: {
                                    Text("\(host.hostName)의 방")
                                }
                            }
                        }
                        if game.hosts.isEmpty {
                            HStack(spacing: 12) {
                                ProgressView()
                                Text("주변에서 방을 찾고 있습니다…\n호스트가 '방 만들기'를 눌렀는지 확인하세요.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .moonlitList()
            .navigationTitle(game.browseFilter.map { String(localized: "\($0.displayName) 방 찾기") }
                             ?? String(localized: "주변의 방 찾기"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        game.leaveGame()
                    } label: {
                        Label("뒤로", systemImage: "chevron.backward")
                    }
                }
            }
        }
    }
}

// MARK: - 대기실 (네 게임 공용)

struct NewLobbyView: View {
    @EnvironmentObject var game: GameViewModel
    let title: String
    let players: [PlayerPublic]
    let range: ClosedRange<Int>
    /// 참가자 목록 아래에 서는 한 줄(달빛 결사의 진영 구성). 없으면 비운다.
    var note: String? = nil
    let onStart: () -> Void
    @State private var kickTarget: PlayerPublic?

    private var countOK: Bool { range.contains(players.count) }

    private func canKick(_ p: PlayerPublic) -> Bool {
        game.isHost && !game.isDemo && !p.isHost
    }

    var body: some View {
        NavigationStack {
            List {
                if game.isHost, let code = game.roomCode {
                    Section {
                        LabeledContent("방 코드") {
                            Text(RoomCode.spaced(code))
                                .font(.title3.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.white)
                                .textSelection(.enabled)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text("방 코드 \(code.map(String.init).joined(separator: " "))"))
                    } footer: {
                        Text("멀리 있는 친구는 이 방 코드로 들어와요")
                    }
                }

                Section {
                    ForEach(players) { p in
                        playerRow(p)
                    }
                } header: {
                    Text("\(players.count)명 참가 중 (\(range.lowerBound)~\(range.upperBound)명)")
                        .textCase(nil)
                } footer: {
                    VStack(alignment: .leading, spacing: 6) {
                        if let note { Text(note) }
                        if game.isDemo {
                            Text("게임방법 배우기: 봇들이 입장하고 있어요.\n인원이 모이면 '게임 시작'을 눌러 시작하세요.")
                        }
                    }
                }
            }
            .moonlitList()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        game.leaveGame()
                    } label: {
                        Label("나가기", systemImage: "xmark")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Group {
                    if game.isHost {
                        Button(action: onStart) {
                            Text(String(localized: "게임 시작"))
                                .font(.headline)
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(!countOK)
                    } else {
                        Text("호스트가 게임을 시작하기를 기다리는 중…")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
        }
        .confirmationDialog(kickTarget.map { String(localized: "\($0.name) 님을 내보낼까요?") } ?? "",
                            isPresented: Binding(get: { kickTarget != nil },
                                                 set: { if !$0 { kickTarget = nil } }),
                            titleVisibility: .visible,
                            presenting: kickTarget) { target in
            Button("내보내기", role: .destructive) { game.kickPlayer(target.id) }
            Button("취소", role: .cancel) {}
        }
    }

    /// 한 사람 한 줄. 이어져 있는 동안은 아무 표시도 없고, 끊겼을 때만 글자로 알린다.
    private func playerRow(_ p: PlayerPublic) -> some View {
        HStack(spacing: 8) {
            Text(p.name)
                .fontWeight(p.id == game.playerID ? .semibold : .regular)
            if p.isHost {
                Image(systemName: "house.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("방장")
            }
            Spacer()
            if !p.isConnected {
                Text("연결 끊김")
                    .font(.footnote)
                    .foregroundStyle(Theme.shadow)
            } else if p.id == game.playerID {
                Text("나")
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .swipeActions(edge: .trailing) {
            if canKick(p) {
                Button("내보내기") { kickTarget = p }
                    .tint(Theme.shadow)
            }
        }
    }
}
