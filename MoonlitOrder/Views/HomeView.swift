import SwiftUI
import TipKit
import LeeoKit

extension GameViewModel.GameKind: Identifiable {
    var id: String { rawValue }
}

struct HomeView: View {
    @EnvironmentObject var game: GameViewModel
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize: CGFloat = 36
    @FocusState private var nameFocused: Bool
    @State private var selectedGame: GameViewModel.GameKind?
    @Environment(\.foldLayout) private var fold
    /// 아이폰 듀오를 폈을 때 오른쪽(위) 판에 소개가 서는 게임. 펴져 있으면 시트 대신 이걸 바꾼다.
    @Binding var foldMenuKind: GameViewModel.GameKind
    @ObservedObject private var pro = MoonlitPro.shared

    private func gameCard(kind: GameViewModel.GameKind, icon: String, color: Color,
                          title: String, desc: String) -> some View {
        // 원격 킬스위치로 꺼진 게임은 '점검 중'으로 보이고 열리지 않는다.
        let enabled = kind.isRemotelyEnabled
        let isPicked = fold.isUnfolded && foldMenuKind == kind
        return Button {
            nameFocused = false
            if fold.isUnfolded {
                foldMenuKind = kind
            } else {
                selectedGame = kind
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                    .frame(width: 34)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.headline)
                            .foregroundColor(.white)
                        // 방장만 Pro — 카드는 그대로 눌린다(참가 · 연습은 무료).
                        if !pro.canHost(kind) {
                            ProLockBadge()
                        }
                    }
                    Text(enabled ? desc : String(localized: "잠시 점검 중이에요. 곧 다시 열게요."))
                        .font(.caption)
                        .multilineTextAlignment(.leading)
                        .foregroundColor(.white.opacity(0.6))
                }
                Spacer()
                Image(systemName: enabled ? "chevron.forward" : "wrench.and.screwdriver")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.4))
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 14)
            .cardStyle()
            .overlay {
                if isPicked {
                    RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(color, lineWidth: 2)
                }
            }
            .opacity(enabled ? 1 : 0.5)
        }
        .disabled(!enabled)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
            VStack(spacing: 10) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 48))
                    .accessibilityHidden(true)
                    .foregroundColor(Theme.gold)
                Text("달빛 오락실")
                    .font(.system(size: titleSize, weight: .heavy, design: .serif))
                    .foregroundColor(.white)
                    .accessibilityAddTraits(.isHeader)
                Text("가까운 친구들과 즐기는 파티게임 4종")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.65))
            }
            .padding(.top, 24)

            if let room = game.lastRoom {
                rejoinCard(room)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("닉네임")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
                TextField("이름을 입력하세요", text: $game.playerName)
                    .textFieldStyle(.plain)
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.white.opacity(0.1))
                    )
                    .foregroundColor(.white)
                    .focused($nameFocused)
                    .submitLabel(.done)
                    .accessibilityLabel("닉네임")
            }
            .padding(.horizontal, 28)

            VStack(spacing: 10) {
                gameCard(kind: .moonlit, icon: "moon.stars.fill", color: Theme.gold,
                         title: String(localized: "달빛 결사"),
                         desc: String(localized: "5~15인 · 숨어든 그림자를 찾는 정체 추리"))
                gameCard(kind: .liar, icon: "theatermasks.fill", color: Theme.moonlit,
                         title: String(localized: "라이어 게임"),
                         desc: String(localized: "3~15인 · 제시어를 모르는 한 명을 찾아라"))
                gameCard(kind: .wolf, icon: "flame.fill", color: Theme.shadow,
                         title: String(localized: "달 없는 밤"),
                         desc: String(localized: "3~15인 · 도깨비가 숨어든 하룻밤 추리"))
                gameCard(kind: .sketch, icon: "paintbrush.pointed.fill", color: Theme.mint,
                         title: String(localized: "달빛 화실"),
                         desc: String(localized: "3~15인 · 한 명이 그리고 나머지가 맞히는 그림 놀이"))

                Button {
                    nameFocused = false
                    game.startBrowsing()
                } label: {
                    Label("주변의 모든 방 찾기", systemImage: "antenna.radiowaves.left.and.right")
                        .font(.footnote)
                        .foregroundColor(Theme.moonlit)
                }
                .padding(.top, 8)
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 24)
            }
        }
        #if !os(visionOS)
        .scrollDismissesKeyboard(.interactively)
        #endif
        // 피사계 심도: 게임 소개 시트가 뜬 동안 선반이 뒤로 물러난다
        .leeoDepth(selectedGame != nil)
        .sheet(item: $selectedGame) { kind in
            GameMenuView(kind: kind)
                .presentationDetents([.medium])
        }
    }

    /// 마지막으로 참가했거나 열었던 방 이어서 하기 카드
    private func rejoinCard(_ room: GameViewModel.LastRoom) -> some View {
        HStack(spacing: 12) {
            Button {
                nameFocused = false
                game.rejoinLastRoom()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.uturn.forward.circle.fill")
                        .font(.title2)
                        .foregroundColor(Theme.gold)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("이어서 하기")
                            .font(.headline)
                            .foregroundColor(.white)
                        Text("\(room.hostName)의 방\(room.gameName.isEmpty ? "" : " · \(room.gameName)")")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.65))
                    }
                    Spacer()
                }
            }
            Button {
                game.forgetLastRoom()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.white.opacity(0.5))
            }
            .accessibilityLabel("이어서 하기 기록 지우기")
            .accessibilityInputLabels([Text("기록 지우기"), Text("이어서 하기 기록 지우기")])
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.gold.opacity(0.12)))
        .padding(.horizontal, 28)
    }
}

// MARK: - 게임별 메뉴 (방 만들기 / 참가 / 게임방법)

struct GameMenuView: View {
    @EnvironmentObject var game: GameViewModel
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var pro = MoonlitPro.shared
    @State private var showsPaywall = false
    @State private var showsLinkRound = false
    let kind: GameViewModel.GameKind

    private var icon: String { kind.symbol }

    private var color: Color {
        switch kind {
        case .moonlit: return Theme.gold
        case .liar:    return Theme.moonlit
        case .wolf:    return Theme.shadow
        case .sketch:  return Theme.mint
        }
    }

    private var summary: String { kind.summary }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 44))
                    .accessibilityHidden(true)
                    .foregroundColor(color)
                    .padding(.top, 28)
                Text(kind.displayName)
                    .font(.title.weight(.heavy))
                    .foregroundColor(.white)
                    .accessibilityAddTraits(.isHeader)
                Text(summary)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white.opacity(0.75))
                    .padding(.horizontal, 28)

                Spacer()

                VStack(spacing: 12) {
                    Button {
                        // 잠긴 게임은 이 시트 위에 페이월을 띄운다 (닫히는 시트 뒤에서는 띄울 수 없다).
                        guard pro.canHost(kind) else {
                            showsPaywall = true
                            return
                        }
                        dismiss()
                        game.hostGame(kind: kind)
                        HostRoomIntent.donate(kind)
                    } label: {
                        Label("방 만들기 (호스트)", systemImage: pro.canHost(kind) ? "house.fill" : "lock.fill")
                    }
                    .accessibilityHint(pro.canHost(kind) ? Text(verbatim: "") : Text("Pro 방장이 열 수 있어요"))
                    // 게임 색은 모두 밝아서 검은 글씨로 쓴다
                    .buttonStyle(BigButtonStyle(color: color, textColor: .black))

                    Button {
                        dismiss()
                        game.startBrowsing(filter: kind)
                    } label: {
                        Label("게임 참가", systemImage: "antenna.radiowaves.left.and.right")
                    }
                    .buttonStyle(BigButtonStyle(color: Color.white.opacity(0.12),
                                                textColor: .white))

                    Button {
                        dismiss()
                        game.startDemo(kind: kind)
                    } label: {
                        Label("게임방법 (봇과 연습)", systemImage: "questionmark.circle")
                    }
                    .buttonStyle(BigButtonStyle(color: Color.white.opacity(0.12),
                                                textColor: .white))
                    .popoverTip(PracticeTip(), arrowEdge: .bottom)

                    // 라이어 게임은 링크 하나로도 한 판 — 앱이 없는 친구도 카드를 받는다 (→ LinkRoundSheet.swift)
                    if kind == .liar {
                        Button {
                            showsLinkRound = true
                        } label: {
                            Label("링크로 한 판", systemImage: "link")
                        }
                        .buttonStyle(BigButtonStyle(color: Color.white.opacity(0.12),
                                                    textColor: .white))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            // 피사계 심도: 요금제 · 링크 한 판 시트가 뜬 동안 소개가 뒤로 물러난다
            .leeoDepth(showsPaywall || showsLinkRound)
        }
        .sheet(isPresented: $showsPaywall) {
            ProPaywallView(lockedKind: kind)
        }
        .sheet(isPresented: $showsLinkRound) { LinkRoundSheet() }
    }
}

/// 방장만 Pro 인 게임의 표.
struct ProLockBadge: View {
    var body: some View {
        Label {
            Text(verbatim: "Pro")
        } icon: {
            Image(systemName: "lock.fill")
        }
        .font(.caption.weight(.bold))
        .foregroundColor(.black)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(Capsule().fill(Theme.gold))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Pro 방장이 열 수 있어요"))
    }
}

struct BrowseView: View {
    @EnvironmentObject var game: GameViewModel
    @State private var code = ""

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Button {
                    game.leaveGame()
                } label: {
                    Label("뒤로", systemImage: "chevron.backward")
                        .foregroundColor(.white)
                }
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            Text(game.browseFilter.map { String(localized: "\($0.displayName) 방 찾기") } ?? String(localized: "주변의 방 찾기"))
                .font(.title2).bold()
                .foregroundColor(.white)

            if game.mode == .connecting {
                Spacer()
                ProgressView("방에 연결하는 중…")
                    .tint(.white)
                    .foregroundColor(.white)
                Spacer()
            } else if game.hosts.isEmpty {
                codeEntry
                Spacer()
                ProgressView()
                    .tint(.white)
                Text("주변에서 방을 찾고 있습니다…\n호스트가 '방 만들기'를 눌렀는지 확인하세요.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white.opacity(0.6))
                Spacer()
            } else {
                codeEntry
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(game.hosts) { host in
                            Button {
                                game.join(host: host)
                            } label: {
                                HStack {
                                    Image(systemName: "moon.fill")
                                        .foregroundColor(Theme.gold)
                                        .accessibilityHidden(true)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(host.hostName)의 방")
                                            .foregroundColor(.white)
                                        if let gameName = host.gameName {
                                            Text(gameName)
                                                .font(.caption)
                                                .foregroundColor(Theme.moonlit)
                                        }
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.forward")
                                        .foregroundColor(.white.opacity(0.4))
                                        .accessibilityHidden(true)
                                }
                                .padding(16)
                                .cardStyle()
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                Spacer()
            }
        }
    }

    /// 멀리 있어도 방장이 불러 준 코드로 들어간다.
    private var codeEntry: some View {
        HStack(spacing: 10) {
            TextField("", text: $code, prompt: Text("방 코드 6자리").foregroundColor(.white.opacity(0.45)))
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .font(.title3.monospacedDigit())
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .cardStyle()
                .accessibilityLabel(Text("방 코드"))
            Button {
                game.join(code: code)
            } label: {
                Text("코드로 참가")
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.gold)
            .foregroundColor(.black)
            .disabled(RoomCode.normalize(code) == nil)
            .layoutPriority(1)
        }
        .padding(.horizontal, 20)
    }
}
