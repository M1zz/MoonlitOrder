#!/bin/sh
# 배포 전 게이트 — 여기서 실패하면 DeployBar 가 아카이브를 만들지 않는다.
#
# 네 플랫폼(iOS · Mac · Vision Pro · Apple TV)의 Release 빌드가 모두 서는지 본다 — 하나라도 안 서면 아무 데도 내지 않는다.
# 핵심 기능 테스트는 docs/core-features.json 을 보고 DeployBar 가 돌린다.
# (시뮬레이터 빌드에는 CODE_SIGNING_ALLOWED=NO 를 쓰지 않는다 — 실제 배포 경로와 같게 빌드한다.)
set -e
ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT"

build() {   # 스킴 · 목적지
  echo "▶︎ Release 빌드 ($1 · $2)"
  xcodebuild -project MoonlitOrder.xcodeproj -scheme "$1" -configuration Release \
    -destination "generic/platform=$2" -quiet build $3
}
build MoonlitOrder "iOS Simulator"
build MoonlitOrder "visionOS Simulator"
# TV 의 스토어용 빌드는 서명 없이 만들고 내보낼 때 스토어 서명을 붙인다 (Release 의 CODE_SIGNING_ALLOWED).
# 계정에 등록된 Apple TV 가 없으면 Xcode 가 개발용 서명을 만들지 못해 아카이브가 막힌다.
build MoonlitOrderTV "tvOS Simulator"
# Mac 은 시뮬레이터가 없어 서명을 묻는다. 서명은 바로 뒤의 아카이브가 확인한다.
build MoonlitOrder "macOS,variant=Mac Catalyst" CODE_SIGNING_ALLOWED=NO

echo "✅ 게이트 통과 — 배포 가능"
