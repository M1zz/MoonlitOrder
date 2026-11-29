import SwiftUI
import LeeoKit

struct MoonlitOrderSupportView: View {
    var body: some View {
        NavigationStack {
            List {
                // 달빛 오락실 Pro · 구독 관리 열기 · 평생으로 바꾸기 · 구매 복원 (팔기 시작한 뒤에만)
                ProSettingsSection()

                Section {
                    LeeoSupportSection<MoonlitOrderSpec>()
                    // 앞으로 만들 기능 — 원본은 MoonlitOrderRoadmap.swift
                    NavigationLink(LeeoRoadmapText.entry) { RoadmapScreen() }
                    // 친구에게 소개하기 — App Store ID 가 없으면 그리지 않는다
                    LeeoShareAppLink<MoonlitOrderSpec>()
                    // 개발자 응원하기(팁) — 판매 중인 팁이 없으면 그리지 않는다
                    LeeoTipJarLink<MoonlitOrderSpec>(tipJar: MoonlitOrderSpec.tipJar)
                } header: { Text("지원") }
            }
            .navigationTitle("설정")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
    }
}
