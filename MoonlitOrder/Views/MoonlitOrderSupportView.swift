import SwiftUI
import LeeoKit

struct MoonlitOrderSupportView: View {
    var body: some View {
        NavigationStack {
            List {
                // 요금제와 응원: 달빛 오락실 Pro · 구독 관리 · 평생으로 바꾸기 (팔기 시작한 뒤에만)
                // · 개발자 응원하기 · 선물하기 · 구매 복원
                ProSettingsSection {
                    // 개발자 응원하기(팁): 판매 중인 팁이 없으면 그리지 않는다
                    LeeoTipJarLink<MoonlitOrderSpec>(tipJar: MoonlitOrderSpec.tipJar)
                    if let first = MoonlitPro.shared.store.gifts.first, let last = MoonlitPro.shared.store.gifts.last {
                        GiftLink(first: first, last: last, gifts: MoonlitPro.shared.store.gifts)
                    }
                }

                Section {
                    LeeoSupportSection<MoonlitOrderSpec>()
                    // 앞으로 만들 기능 — 원본은 MoonlitOrderRoadmap.swift
                    NavigationLink(LeeoRoadmapText.entry) { RoadmapScreen() }
                    // 친구에게 소개하기 — App Store ID 가 없으면 그리지 않는다
                    LeeoShareAppLink<MoonlitOrderSpec>()
                } header: { Text("지원") }
            }
            .navigationTitle("설정")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
    }
}

// MARK: - 선물하기

/// 설정 ▸ Pro 선물하기. 들어가면 기간(1개월 · 1년)을 고르고 선물하는 한 화면이다(LeeoKit `LeeoGiftPickerView`).
/// ⚠️ 상품이 App Store 에서 와야 줄이 선다(`isAvailable`). 이미 보냈거나 결제만 되고 코드를 못 받은 선물이 있으면 늘 선다.
/// ⚠️ 선물 엔진은 따로 지켜본다 — 상품은 앱이 뜬 뒤에 온다. 적힌 순서대로 불러오므로 마지막이 오면 다 온 것이다.
/// ⚠️ 문구는 모두 LeeoKit 카탈로그(`LeeoGiftText`)에 있다.
private struct GiftLink: View {
    @ObservedObject var first: LeeoGiftStore
    @ObservedObject var last: LeeoGiftStore
    let gifts: [LeeoGiftStore]
    @State private var showSupport = false

    private var senders: [LeeoGiftStore] {
        gifts.filter { $0.isAvailable || $0.pendingCount > 0 || !$0.sentGifts.isEmpty }
    }

    var body: some View {
        let senders = self.senders
        if !senders.isEmpty {
            NavigationLink {
                LeeoGiftPickerView<MoonlitOrderSpec>(gifts: senders, showsRedeemLink: false,
                                                     onContactSupport: { showSupport = true })
                    .sheet(isPresented: $showSupport) {
                        NavigationStack {
                            LeeoFeedbackView<MoonlitOrderSpec>(initialType: .bug,
                                                               extraInfo: gifts.flatMap(\.supportLines),
                                                               initialCategory: .purchase)
                        }
                    }
            } label: {
                Label(LeeoGiftText.sendEntry, systemImage: "gift")
            }
        }
    }
}
