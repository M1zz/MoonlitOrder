//
//  LinkRoundSheet.swift
//  MoonlitOrder
//
//  링크로 한 판 — 라이어 게임 메뉴에서 연다. 인원을 정해 링크를 보내면, 앱이 없는 친구도
//  앱 클립에서 자기 카드를 받는다. 보낸 사람도 같은 화면에서 자기 자리를 골라 카드를 본다 (→ ClipRound.swift).
//  다시 부르는 장치라 무료다(요금제로 막지 않는다).
//

import SwiftUI

struct LinkRoundSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var players = 4
    @State private var round: ClipRound

    /// 받은 링크로 열면 그 판, 아니면 새 판.
    init(round: ClipRound? = nil) {
        _round = State(initialValue: round ?? .random(players: 4))
        _players = State(initialValue: round?.players ?? 4)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Text("앱이 없는 친구도 링크만 열면 카드를 받아요")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Stepper(value: $players, in: ClipRound.playerRange) {
                        Text("\(players)명이 함께해요").font(.headline)
                    }
                    .onChange(of: players) { _, count in round = .random(players: count) }
                    HStack(spacing: 12) {
                        ShareLink(item: round.url,
                                  message: Text("같이 라이어 게임 해요. 링크를 열고 내 자리 번호를 골라 주세요.")) {
                            Label("링크 보내기", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        Button {
                            round = .random(players: players)
                        } label: {
                            Label("새 판 만들기", systemImage: "arrow.clockwise")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                    .controlSize(.large)
                    Divider()
                    ClipRoundView(round: round)
                }
                .frame(maxWidth: 520)
                .padding(24)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("링크로 한 판")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
        }
        .tint(Theme.moonlit)
        .preferredColorScheme(.dark)
    }
}
