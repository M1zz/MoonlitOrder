//
//  MoonlitOrderClipApp.swift
//  MoonlitOrderClip
//
//  친구가 보낸 링크를 누르면 앱 없이 열린다. 자리 번호를 고르고 내 카드를 받아 라이어 게임을 한 판 한다
//  (→ MoonlitOrder/Models/ClipRound.swift). 받은 판은 담아 두었다가 앱을 받으면 그대로 나온다.
//

import StoreKit
import SwiftUI

@main
struct MoonlitOrderClipApp: App {
    @State private var round: ClipRound?

    var body: some Scene {
        WindowGroup {
            ClipView(round: round)
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { open($0.webpageURL) }
                .onOpenURL { open($0) }
                #if DEBUG
                // 시뮬레이터에서 링크를 흉내 낼 때(`_XCAppClipURL`) — simctl 로 띄우면 시스템이 넘겨 주지 않는다.
                .onAppear { open(ProcessInfo.processInfo.environment["_XCAppClipURL"].flatMap(URL.init(string:))) }
                #endif
                .preferredColorScheme(.dark)
        }
    }

    private func open(_ url: URL?) {
        guard let found = ClipRound(url: url) else { return }
        round = found
        found.keepForApp()
    }
}

struct ClipView: View {
    let round: ClipRound?
    @State private var showsStore = false

    private static let accent = Color(red: 0.62, green: 0.56, blue: 0.96)

    var body: some View {
        ScrollView {
            Group {
                if let round {
                    ClipRoundView(round: round)
                } else {
                    Text("받은 링크를 열면 내 카드가 나와요")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .padding(.top, 120)
                }
            }
            .frame(maxWidth: 520)
            .padding(24)
            .padding(.top, 16)
            .frame(maxWidth: .infinity)
        }
        .background(LinearGradient(colors: [Color(red: 0.06, green: 0.04, blue: 0.13), Color(red: 0.14, green: 0.10, blue: 0.24)],
                                   startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            Button { showsStore = true } label: {
                Label("앱 받고 다음 판도 하기", systemImage: "arrow.down.circle.fill")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(Self.accent)
            .frame(maxWidth: 520)
            .padding(24)
        }
        .appStoreOverlay(isPresented: $showsStore) { SKOverlay.AppClipConfiguration(position: .bottom) }
    }
}
