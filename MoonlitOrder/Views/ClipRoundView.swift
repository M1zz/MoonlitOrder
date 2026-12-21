//
//  ClipRoundView.swift
//  MoonlitOrder · MoonlitOrderClip
//
//  링크로 한 판의 화면 — 자리 번호를 고르고, 꾹 누르는 동안만 내 카드를 본다 (→ ClipRound.swift).
//  앱 클립과 앱(보낸 사람 자신의 카드)이 함께 쓴다.
//

import SwiftUI

struct ClipRoundView: View {
    let round: ClipRound
    @State private var seat: Int?
    @State private var revealing = false

    private static let accent = Color(red: 0.62, green: 0.56, blue: 0.96)

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text("라이어 게임 한 판").font(.title.bold())
                Text("\(round.players)명이 함께해요").foregroundStyle(.secondary)
            }
            if let seat {
                card(seat)
                Button("다른 자리 고르기") { self.seat = nil }
            } else {
                Text("내 자리 번호를 골라 주세요").font(.headline)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 10)], spacing: 10) {
                    ForEach(1...round.players, id: \.self) { number in
                        Button { seat = number } label: {
                            Text("\(number)번")
                                .font(.title3.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 56)
                                .background(Color.white.opacity(0.1), in: .rect(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Text("돌아가며 제시어를 한 마디씩 설명하고, 다 같이 라이어를 지목하세요.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .onChange(of: round) { _, _ in seat = nil }
    }

    /// 꾹 누르는 동안만 보인다 — 옆 사람이 넘겨보지 못하게.
    private func card(_ seat: Int) -> some View {
        let isLiar = seat == round.liarSeat
        return VStack(spacing: 14) {
            Text("\(seat)번").font(.headline).foregroundStyle(.secondary)
            if revealing {
                if isLiar {
                    Image(systemName: "theatermasks.fill").font(.system(size: 48))
                    Text("당신은 라이어예요").font(.title2.bold())
                } else {
                    Text("제시어").font(.subheadline).foregroundStyle(.secondary)
                    Text(verbatim: round.word).font(.largeTitle.bold())
                }
                Text("주제: \(round.category)").foregroundStyle(.secondary)
            } else {
                Image(systemName: "hand.tap.fill").font(.system(size: 44))
                Text("꾹 누르고 있는 동안 카드가 보여요").font(.headline)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 240)
        .padding(20)
        .background(revealing ? Self.accent.opacity(0.45) : Color.white.opacity(0.08), in: .rect(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.white.opacity(0.15)))
        .contentShape(.rect)
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in revealing = true }
            .onEnded { _ in revealing = false })
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { revealing.toggle() }
    }
}
