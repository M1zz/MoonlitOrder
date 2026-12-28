# TODO

### 모든 플랫폼 — Mac(Catalyst) · Vision Pro · Apple TV (2026-12-27)
- [x] 앱 타겟 하나로 아이폰 · 아이패드 · Mac · Vision Pro, Apple TV 는 `MoonlitOrderTV`. 배포 전 게이트가 넷을 모두 빌드한다
- [x] 스토어 글: Mac · Vision Pro 는 `APPSTORE.md`, TV 는 `APPSTORE-tvOS.md`(`python3 scripts/make_tv_store.py` 가 만든다). 방침 본문도 이 스크립트가 채운다
- [x] 스크린샷 25개 언어: `scripts/capture_platforms.sh tv|vision|mac`
- [x] `deploy.env` 의 `PLATFORM=ios,macos,visionos,tvos`
- [x] 실물 아이폰이 연 방에 Mac 앱과 Vision Pro(시뮬레이터)가 함께 들어간다
- [x] 2026.52.4 심사 제출: 아이폰(빌드 23) · Mac(22) · Apple TV(21) · Vision Pro(19) (2026-12-28)
- [ ] 검색 결과 영상이 없는 언어: 독일어 · 스페인어 · 프랑스어 · 네덜란드어 (지금은 그림이 나간다)
- [ ] 사람: 실물 Apple TV · Vision Pro 에서 한 판
- [x] App Store Connect: 연령 등급 · 개인정보 라벨 · 수출 규정 채워져 있음 (2026-12-27 확인)

### Apple TV 앱 (2026-12-27, 타겟 `MoonlitOrderTV` · 스킴 같은 이름 · tvOS 17)
- [x] 근처의 달빛 화실 방을 골라 게임판을 띄운다. 연결만 하고 참가를 청하지 않아 자리 · 차례 · 제시어를 받지 않는다. 이미 나간 아이폰 앱과도 통한다
- [x] TV 가 판 도중에 끊기면 방장이 다시 광고해 돌아온다 (이 판의 아이폰 앱부터)
- [x] 아이폰: TV 를 이은 적이 있는 기기에서만 로드맵에 TV 항목이 보인다 (`tv.seen`)
- [ ] 실제 Apple TV 와 아이폰으로 확인
- [ ] 처음 들어가는 것은 대기실일 때만 된다(판이 시작되면 방장이 방을 알리지 않는다)
- [ ] LeeoKit 은 tvOS 를 지원하지 않아 뺐다(통계 · 의견 보내기 없음)
- 아이콘 다시 만들기: `python3 scripts/make_tv_icon.py`

### TV로 함께 보기 — 달빛 화실 (2026-12-27, 미리 써 보기 `tv.board`, 기본 꺼짐 → `Views/TVBoard.swift`)
- [x] 방장이 TV를 이으면 폰 화면 대신 게임판: 대기실 · 그림 · 힌트 · 추측 · 점수 · 결과 · 순위. 공개 상태만 넘긴다
- [x] iOS 27 부터는 `.sceneAccessory`, iOS 26 까지는 `TVSceneDelegate`. 옛 방식은 iOS 27 에서 장면이 오지 않는다
- [ ] 실제 TV 확인: 연결 · 지연, 스위치를 끄면 폰 화면이 그대로 비치는지 (시뮬레이터는 미러링을 흉내 내지 않는다)
- [ ] iOS 26 이하 실기기 확인 (이 Mac 에는 iOS 27 시뮬레이터만 있다)
- [ ] 정식으로 낼 때: 스위치 대신 방장 Pro, 로드맵 `.shipped`, 그다음 다른 게임으로
- 확인: 시뮬레이터에서 `xcrun simctl io <기기> screenConfig --display=external power on` 뒤 `-screenshotScene draw -leeo.preview.tv.board YES`, 찍기는 `screenshot --display=external`


### 아이폰 듀오 대응 (2026-10-30, Xcode 27.1 · 듀오 시뮬레이터 빌드 성공 · 첫 화면 `-FoldPretend` 로 게임 고르기 | 소개 확인 · 방 화면은 못 봄 · 실기기 확인 안 함)
- [x] 앱 루트에 `.foldAware()` (LeeoKit Fold): 시트 · 알림창이 접힌 선을 비킨다
- [x] 첫 화면: 왼쪽(세로면 아래) 게임 고르기 | 오른쪽(위) 고른 게임의 소개와 방 만들기 · 참가 · 연습. 접혀 있을 때 시트로 뜨던 `GameMenuView` 를 그대로 쓴다 (`Views/FoldPanes.swift`)
- [x] 방에 들어가면 오른쪽(위)은 방의 현황: 참가자 · 연결 상태, 달빛 결사면 원정 트랙(왼쪽에서는 빠진다)과 리더, 달빛 화실이면 점수. 역할 · 제시어는 두지 않는다
- [x] 첫 안내는 `.foldConfined()`. 글자만 있는 툴바 버튼 없음. 새 문자열 없음
- [ ] 대기실에서는 참가자가 양쪽에 함께 보인다. 대기실 전용 오른쪽 판을 둘지 정하기
- [ ] 가로로 편 화면 · 실제 여러 기기로 한 판 · 실기기 확인
- 확인: 듀오 시뮬레이터에서 `-FoldPretend` 로 실행(방 화면은 `-demo` 를 함께). 그 인자 없이면 지금 화면 그대로

## 유료 순간 고치기 (2026-12-28)

- [x] 페이월이 어디서 열렸는지 통계에 남김 (host.moonlit · host.wolf · practiceDone · hostedFreeGames · settings · sale). 이미 Pro 인 사람이 요금제를 다시 본 것은 세지 않는다
- [ ] 사람이 정할 것: 무료 체험을 둘지 (지금은 연 구독 첫 해 할인만)

