import SwiftUI
import LeeoKit

struct GameView: View {
    @EnvironmentObject var game: GameViewModel
    let state: PublicGameState
    @State private var showRoleSheet = false
    @State private var showLeaveConfirm = false
    @State private var showGMPanel = false
    @Environment(\.foldLayout) private var fold

    var body: some View {
        VStack(spacing: 14) {
            header

            // 아이폰 듀오를 펴면 원정 트랙은 결과 쪽 판(방의 현황)에 선다 (→ FoldPanes.swift)
            if state.phase != .gameOver, !fold.isUnfolded {
                MissionTrackView(state: state)
                    .padding(.horizontal, 16)
            }

            if let guide = demoGuide {
                demoGuideCard(guide)
            }

            phaseContent
                .frame(maxHeight: .infinity)

            footer
        }
        .padding(.bottom, 10)
        .overlay(alignment: .top) { disconnectBanner }
        .sheet(isPresented: $showRoleSheet) {
            RoleSheet()
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showGMPanel) {
            GMPanelView()
                .presentationDetents([.medium, .large])
        }
        .confirmationDialog("게임에서 나갈까요?",
                            isPresented: $showLeaveConfirm,
                            titleVisibility: .visible) {
            if game.isHost, state.phase != .gameOver {
                Button("게임 중단하고 대기실로") {
                    game.abortToLobby()
                }
            }
            Button(game.isHost ? String(localized: "방 닫기 (전원 종료됨)") : String(localized: "나가기"), role: .destructive) {
                game.leaveGame()
            }
            Button("취소", role: .cancel) {}
        }
    }

    // MARK: 상단

    private var header: some View {
        HStack {
            Button {
                showLeaveConfirm = true
            } label: {
                Image(systemName: "xmark")
                    .foregroundColor(.white.opacity(0.7))
            }
            .accessibilityLabel("나가기")
            if game.isHost, !game.isDemo {
                Button { showGMPanel = true } label: {
                    Image(systemName: "crown.fill")
                        .foregroundColor(Theme.gold.opacity(0.85))
                }
                .accessibilityLabel("진행자 패널")
                .padding(.leading, 6)
            }
            Spacer()
            if state.phase != .gameOver {
                VStack(spacing: 2) {
                    Text("\(state.round)번째 원정")
                        .font(.headline)
                        .foregroundColor(.white)
                    if let leader = state.leader {
                        Label("리더: \(leader.name)", systemImage: "flag.fill")
                            .font(.caption)
                            .foregroundColor(Theme.moonlit)
                    }
                }
            } else {
                Text("게임 종료")
                    .font(.headline)
                    .foregroundColor(.white)
            }
            Spacer()
            if let seconds = state.phaseSeconds, state.phase != .gameOver {
                PhaseTimerView(seconds: seconds, startedAt: state.phaseStartedAt)
            } else {
                Image(systemName: "xmark").opacity(0)   // 균형용
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    // MARK: 단계별 화면

    @ViewBuilder
    private var phaseContent: some View {
        switch state.phase {
        case .roleReveal:
            RoleRevealView(state: state)
        case .teamProposal:
            TeamProposalView(state: state)
        case .teamVoting:
            VotingView(state: state)
        case .voteResult:
            VoteResultView(state: state)
        case .mission:
            MissionView(state: state)
        case .missionResult:
            MissionResultView(state: state)
        case .assassination:
            AssassinationView(state: state)
        case .gameOver:
            GameOverView(state: state)
        case .lobby:
            EmptyView()
        }
    }

    // MARK: 하단

    @ViewBuilder
    private var footer: some View {
        if state.phase != .gameOver {
            HStack(spacing: 12) {
                // 역할 확인 단계에서 아직 확인 전이면 본문에 같은 카드를 여는 단추가 있다.
                if game.privateInfo != nil,
                   state.phase != .roleReveal || state.player(game.playerID)?.hasActed == true {
                    Button {
                        showRoleSheet = true
                    } label: {
                        Label("내 역할 보기", systemImage: "person.text.rectangle")
                            .font(.subheadline.bold())
                            .padding(.vertical, 10)
                            .padding(.horizontal, 18)
                            .background(Capsule().fill(Color.white.opacity(0.12)))
                            .foregroundColor(.white)
                    }
                }
                // 결과 화면에는 큰 '다음으로' 버튼이 있으므로 '다음'은 행동 단계에서만 보인다
                if game.isDemo, ![.voteResult, .missionResult].contains(state.phase) {
                    Button {
                        game.advanceDemo()
                    } label: {
                        Label("다음", systemImage: TextDirection.nextSymbol)
                            .font(.subheadline.bold())
                            .padding(.vertical, 10)
                            .padding(.horizontal, 18)
                            .background(Capsule().fill(Theme.gold.opacity(0.12)))
                            .foregroundColor(Theme.gold)
                    }
                }
            }
        }
    }

    // MARK: 게임방법(데모) 단계 안내

    private var demoGuide: String? {
        guard game.isDemo else { return nil }
        switch state.phase {
        case .roleReveal:
            return String(localized: "각자 자신의 역할을 남몰래 확인하는 단계입니다. 역할을 확인한 뒤 '다음'을 누르면 봇들도 확인을 마칩니다.")
        case .teamProposal:
            return String(localized: "리더가 이번 원정을 떠날 원정대를 지명합니다. '다음'을 누르면 리더가 팀을 고릅니다. (내가 리더라면 직접 골라보세요!)")
        case .teamVoting:
            return String(localized: "전원이 원정대 구성에 찬성/반대를 투표합니다. 동수면 부결! 먼저 투표해보고 '다음'으로 봇들의 표를 확인하세요.")
        case .voteResult:
            return String(localized: "투표 결과입니다. 원정대가 5회 연속 부결되면 그림자 진영이 승리하니 무작정 반대만 할 수는 없어요.")
        case .mission:
            return String(localized: "원정대원만 성공/실패 카드를 냅니다. 달빛 결사는 성공만 낼 수 있고, 그림자만 몰래 실패를 낼 수 있어요. '다음'으로 원정대의 카드 제출을 지켜보세요.")
        case .missionResult:
            return String(localized: "실패 카드가 기준 수 이상이면 원정 실패! 어느 진영이든 먼저 3승을 가져가면 게임이 끝납니다.")
        case .assassination:
            return String(localized: "미션 3회가 성공해도 마지막 반전이 남아 있습니다 — 암살자가 예언자를 정확히 지목하면 그림자가 역전승합니다.")
        default:
            return nil
        }
    }

    private func demoGuideCard(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lightbulb.fill")
                .foregroundColor(Theme.gold)
                .accessibilityHidden(true)
            Text(text)
                .font(.footnote)
                .foregroundColor(.white.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12).fill(Theme.gold.opacity(0.12))
        )
        .padding(.horizontal, 16)
    }

    // MARK: 연결 끊김 안내

    @ViewBuilder
    private var disconnectBanner: some View {
        if game.connectionLost {
            banner(text: String(localized: "호스트와 연결이 끊겼습니다. 자동으로 재접속을 시도하는 중…"),
                   color: Theme.shadow)
        } else if state.phase != .gameOver, !state.disconnectedPlayers.isEmpty {
            ReconnectWaitBanner(disconnected: state.disconnectedPlayers)
        }
    }

    private func banner(text: String, color: Color) -> some View {
        HStack(spacing: 8) {
            ProgressView().tint(.black).scaleEffect(0.8)
            Text(text)
                .font(.caption)
                .foregroundColor(.black)   // 붉은 띠 위 작은 글씨는 검정이 더 또렷하다
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 14)
        .background(Capsule().fill(color.opacity(0.9)))
        .padding(.top, 4)
    }
}

// MARK: - 단계 타이머

/// 현재 단계의 남은 시간을 보여주는 카운트다운.
/// 호스트가 정한 단계 시작 시각 기준이라 모든 기기가 같은 시간을 본다.
/// 시간이 다 되어도 행동을 강제하지는 않는다 (재촉용).
struct PhaseTimerView: View {
    let seconds: Int
    let startedAt: Date

    var body: some View {
        TimelineView(.periodic(from: startedAt, by: 1)) { context in
            let elapsed = Int(context.date.timeIntervalSince(startedAt))
            let remaining = max(0, seconds - elapsed)
            let urgent = remaining <= 10
            Label(remaining > 0 ? "\(remaining)" : String(localized: "시간 초과"),
                  systemImage: "timer")
                .font(.subheadline.bold().monospacedDigit())
                .foregroundColor(urgent ? Theme.shadow : .white.opacity(0.85))
                .padding(.vertical, 6)
                .padding(.horizontal, 10)
                .background(
                    Capsule().fill((urgent ? Theme.shadow : Color.white).opacity(0.15))
                )
                .accessibilityLabel(remaining > 0 ? String(localized: "남은 시간 \(remaining)초", locale: .app)
                                                  : String(localized: "시간 초과"))
        }
    }
}

// MARK: - 내 역할 시트

struct RoleSheet: View {
    @EnvironmentObject var game: GameViewModel

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let info = game.privateInfo {
                VStack(spacing: 18) {
                    Text("다른 사람에게 보이지 않게 확인하세요")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                        .padding(.top, 24)

                    RoleCard(info: info)
                        .padding(.horizontal, 24)

                    Spacer()
                }
            }
        }
    }
}

struct RoleCard: View {
    let info: PrivateInfo

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: info.role.team == .moonlit ? "moon.stars.fill" : "theatermasks.fill")
                .font(.system(size: 44))
                .foregroundColor(Theme.teamColor(info.role.team))
                .accessibilityHidden(true)

            Text(info.role.displayName)
                .font(.title.weight(.heavy))
                .foregroundColor(.white)

            Text("\(info.role.team.displayName) 진영")
                .font(.subheadline.bold())
                .padding(.horizontal, 12).padding(.vertical, 4)
                .background(Capsule().fill(Theme.teamColor(info.role.team).opacity(0.12)))
                .foregroundColor(Theme.teamColor(info.role.team))

            Text(info.role.summary)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundColor(.white.opacity(0.85))
                .padding(.horizontal, 6)

            if !info.knownShadowNames.isEmpty {
                VStack(spacing: 6) {
                    Text(info.role == .seer ? String(localized: "그림자 단원으로 보이는 자들") : String(localized: "당신의 동료 그림자"))
                        .font(.caption.bold())
                        .foregroundColor(Theme.shadow)
                    Text(info.knownShadowNames.joined(separator: " · "))
                        .font(.headline)
                        .foregroundColor(.white)
                }
                .padding(12)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Theme.shadow.opacity(0.12))
                )
            }

            Text("목표: \(info.role.objective)")
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .cardStyle()
    }
}
