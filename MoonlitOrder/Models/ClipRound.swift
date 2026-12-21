//
//  ClipRound.swift
//  MoonlitOrder · MoonlitOrderClip
//
//  링크로 한 판 — 앱이 없는 친구도 링크를 열면 자기 카드를 받아 라이어 게임을 한 판 한다.
//  링크는 Apple 이 앱 클립마다 주는 기본 주소다. 앱이 깔려 있으면 앱이, 없으면 앱 클립이 열린다.
//  링크에는 인원 · 주제 · 씨앗만 들어 있다. 누가 라이어인지와 제시어는 씨앗에서 누구의 폰에서나 같게 나온다
//  (제시어는 링크에 글자로 들어 있지 않다). 서버도 근거리 연결도 쓰지 않는다.
//

import Foundation

struct ClipRound: Equatable, Identifiable {
    let players: Int
    /// `LiarWords.all` 의 몇 번째 주제인가. 그 목록의 순서는 바꾸지 않는다 — 보낸 링크가 다른 주제가 된다.
    let topic: Int
    let seed: Int

    /// 라이어 게임과 같은 인원(`LiarRules.playerRange`). 앱 클립은 LiarRules 를 싣지 않아 적어 둔다.
    static let playerRange = 3...15
    private static let seedRange = 0..<1_000_000
    private static let group = "group.com.example.MoonlitOrder"
    private static let handoffKey = "clipRound"

    var id: URL { url }

    init?(players: Int, topic: Int, seed: Int) {
        guard Self.playerRange.contains(players), LiarWords.all.indices.contains(topic), Self.seedRange.contains(seed) else { return nil }
        self.players = players
        self.topic = topic
        self.seed = seed
    }

    /// 새 판: 주제와 씨앗을 새로 뽑는다.
    static func random(players: Int) -> ClipRound {
        ClipRound(players: min(max(players, playerRange.lowerBound), playerRange.upperBound),
                  topic: Int.random(in: LiarWords.all.indices), seed: Int.random(in: seedRange))!
    }

    var category: String { LiarWords.all[topic].category }

    var word: String {
        let words = LiarWords.all[topic].words
        return words[(seed / Self.playerRange.upperBound) % words.count]
    }

    /// 라이어의 자리(1부터).
    var liarSeat: Int { seed % players + 1 }

    // MARK: 링크

    /// 주소 이름(n · t · s)은 바꾸지 않는다. 숫자가 아니거나 범위를 벗어나면 nil.
    init?(url: URL?) {
        guard let url, url.host == "appclip.apple.com",
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else { return nil }
        func number(_ name: String) -> Int? {
            guard let text = items.first(where: { $0.name == name })?.value, (1...6).contains(text.count),
                  text.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
            return Int(text)
        }
        guard let players = number("n"), let topic = number("t"), let seed = number("s") else { return nil }
        self.init(players: players, topic: topic, seed: seed)
    }

    var url: URL {
        URL(string: "https://appclip.apple.com/id?p=com.example.MoonlitOrder.Clip&n=\(players)&t=\(topic)&s=\(seed)")!
    }

    // MARK: 앱 클립 → 앱

    /// 앱 클립이 담아 둔다 — 앱을 받아 처음 열면 같은 판이 그대로 나온다.
    func keepForApp() {
        UserDefaults(suiteName: Self.group)?.set(url.absoluteString, forKey: Self.handoffKey)
    }

    static func takeFromClip() -> ClipRound? {
        guard let defaults = UserDefaults(suiteName: group), let text = defaults.string(forKey: handoffKey) else { return nil }
        defaults.removeObject(forKey: handoffKey)
        return ClipRound(url: URL(string: text))
    }
}
