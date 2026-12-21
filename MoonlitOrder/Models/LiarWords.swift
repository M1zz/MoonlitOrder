import Foundation

/// 라이어 게임의 주제와 단어 — 앱과 앱 클립(링크로 한 판)이 함께 쓴다.
/// ⚠️ 순서를 바꾸지 않는다: 링크로 한 판은 주제를 몇 번째인지로, 제시어를 그 안의 몇 번째인지로 보낸다.
///    더할 때는 맨 뒤에 더한다.
enum LiarWords {
    static let all: [(category: String, words: [String])] = [
        (String(localized: "음식"), [String(localized: "김치찌개"), String(localized: "삼겹살"), String(localized: "떡볶이"), String(localized: "치킨"), String(localized: "피자"), String(localized: "초밥"), String(localized: "라면"), String(localized: "비빔밥"),
                String(localized: "냉면"), String(localized: "갈비탕"), String(localized: "파스타"), String(localized: "햄버거"), String(localized: "김밥"), String(localized: "순대"), String(localized: "족발"), String(localized: "샐러드")]),
        (String(localized: "동물"), [String(localized: "코끼리"), String(localized: "기린"), String(localized: "펭귄"), String(localized: "호랑이"), String(localized: "판다"), String(localized: "고슴도치"), String(localized: "캥거루"), String(localized: "부엉이"),
                String(localized: "돌고래"), String(localized: "문어"), String(localized: "다람쥐"), String(localized: "악어"), String(localized: "낙타"), String(localized: "수달"), String(localized: "앵무새"), String(localized: "두더지")]),
        (String(localized: "장소"), [String(localized: "놀이공원"), String(localized: "도서관"), String(localized: "찜질방"), String(localized: "영화관"), String(localized: "편의점"), String(localized: "지하철역"), String(localized: "미용실"), String(localized: "병원"),
                String(localized: "학교"), String(localized: "캠핑장"), String(localized: "수영장"), String(localized: "공항"), String(localized: "시장"), String(localized: "카페"), String(localized: "노래방"), String(localized: "헬스장")]),
        (String(localized: "직업"), [String(localized: "소방관"), String(localized: "의사"), String(localized: "요리사"), String(localized: "프로그래머"), String(localized: "유튜버"), String(localized: "선생님"), String(localized: "경찰관"), String(localized: "농부"),
                String(localized: "파일럿"), String(localized: "미용사"), String(localized: "가수"), String(localized: "운동선수"), String(localized: "사진작가"), String(localized: "변호사"), String(localized: "어부"), String(localized: "바리스타")]),
        (String(localized: "물건"), [String(localized: "우산"), String(localized: "선풍기"), String(localized: "냉장고"), String(localized: "칫솔"), String(localized: "베개"), String(localized: "리모컨"), String(localized: "텀블러"), String(localized: "이어폰"),
                String(localized: "가위"), String(localized: "담요"), String(localized: "거울"), String(localized: "시계"), String(localized: "충전기"), String(localized: "슬리퍼"), String(localized: "마스크"), String(localized: "지갑")]),
        (String(localized: "스포츠"), [String(localized: "축구"), String(localized: "야구"), String(localized: "농구"), String(localized: "배드민턴"), String(localized: "수영"), String(localized: "볼링"), String(localized: "태권도"), String(localized: "골프"),
                String(localized: "탁구"), String(localized: "스키"), String(localized: "클라이밍"), String(localized: "요가"), String(localized: "복싱"), String(localized: "양궁"), String(localized: "펜싱"), String(localized: "마라톤")]),
    ]
}
