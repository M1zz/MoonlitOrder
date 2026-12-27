//
//  MoonlitOrderTVApp.swift
//  MoonlitOrderTV
//
//  Apple TV 앱. 근처의 달빛 화실 방을 골라 게임판을 크게 띄운다. TV 는 지켜보기만 한다 —
//  참가자가 되지 않고(자리 · 차례 · 제시어 없음), 아이폰 쪽 화면에는 아무것도 뜨지 않는다.
//
//  게임판 · 그림판 · 통신 · 모델 · 번역은 아이폰 앱의 파일을 그대로 쓴다(프로젝트의 타겟 예외 목록).
//

import SwiftUI

@main
struct MoonlitOrderTVApp: App {
    @StateObject private var room = TVRoom()

    var body: some Scene {
        WindowGroup {
            TVRootView()
                .environmentObject(room)
                .preferredColorScheme(.dark)
                .environment(\.locale, .app)
        }
    }
}

struct TVRootView: View {
    @EnvironmentObject var room: TVRoom
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if room.isWatching {
                watching
            } else {
                TVRoomList()
            }
        }
        // 찾기는 여기서만 시작한다. 켤 때 따로 또 시작하면 곧바로 멈췄다 다시 찾게 되는데, 그러면 방을 영영 못 찾을 때가 있다.
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { room.refresh() }
        }
    }

    private var watching: some View {
        ZStack(alignment: .top) {
            if let state = room.state {
                TVSketchView(state: state)
                    .ignoresSafeArea()   // 게임판이 스스로 가장자리를 비운다
            } else {
                ProgressView("방에 연결하는 중…")
                    .font(.title3)
            }
            if room.connectionLost, room.state != nil {
                Label("호스트와 연결이 끊겼습니다. 재접속 시도 중…", systemImage: "wifi.exclamationmark")
                    .font(.headline)
                    .foregroundColor(.black)
                    .padding(.vertical, 14).padding(.horizontal, 28)
                    .background(Capsule().fill(Theme.lantern))
                    .padding(.top, 12)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .focusable()                     // 리모컨의 '뒤로' 를 받으려면 초점이 있어야 한다
        .onExitCommand { room.leave() }
    }
}

/// 근처의 달빛 화실 방.
private struct TVRoomList: View {
    @EnvironmentObject var room: TVRoom

    var body: some View {
        VStack(spacing: 48) {
            VStack(spacing: 12) {
                Text("달빛 화실").font(.system(size: 96, weight: .heavy)).foregroundColor(.white)
                Text("한 명이 그리고 나머지가 맞히는 그림 놀이")
                    .font(.title3).foregroundColor(.white.opacity(0.75))
            }
            if room.rooms.isEmpty {
                VStack(spacing: 28) {
                    ProgressView()
                    Text("주변에서 방을 찾고 있습니다…\n호스트가 '방 만들기'를 눌렀는지 확인하세요.")
                        .font(.title3)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.white.opacity(0.75))
                }
            } else {
                VStack(spacing: 20) {
                    ForEach(room.rooms) { host in
                        Button { room.watch(host) } label: {
                            Label(String(localized: "\(host.hostName)의 방"), systemImage: "moon.fill")
                                .font(.title3)
                                .frame(width: 800)
                        }
                    }
                }
            }
        }
    }
}
