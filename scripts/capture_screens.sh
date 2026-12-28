#!/bin/zsh
# 스토어 스크린샷의 원본 화면을 언어마다 찍는다. 못 찍은 것이 있으면 끝에 알리고 끝 코드 1.
#   아이폰 → docs/screenshots/raw/<언어>/0N-….png · 둘 다 make_marketing_screenshots.py 가 꾸민다
#   아이패드 13" → docs/screenshots/raw/<언어>/ipad-0N-….png
#
# 사용법: zsh scripts/capture_screens.sh iphone|ipad <시뮬레이터 UDID> [앱 언어 ...]   (언어를 안 주면 모두)
#   - APP=<Debug 시뮬레이터 빌드 .app>  -screenshotScene 은 DEBUG 전용이다.
#   - 일부만: ONLY="02-liar-vote 04-draw" zsh scripts/capture_screens.sh ipad <UDID> de
# 첫 장(01-liar)은 화면이 아니라 그림이라 여기서 찍지 않는다.
source "${0:A:h}/alone.sh"
set -u
cd "$(dirname "$0")/.."

KIND=$1; DEV=$2; shift 2
APP=${APP:-build/dd/Build/Products/Debug-iphonesimulator/MoonlitOrder.app}
BUNDLE=com.example.MoonlitOrder
ALL=(ko en en-GB ja zh-Hans zh-Hant ru es de fr it pt-BR th vi cs da el fi id nb nl pl sv tr ar)
if (( $# )); then LANGS=($@); else LANGS=($ALL); fi
typeset -A SCENE=(02-liar-vote liarVote 03-liar-result liarResult 04-draw draw 05-role role 06-home home)
missing=()

t() { perl -e 'alarm shift; exec @ARGV' "$@"; }   # 시뮬레이터가 멈추면 기다리지 않는다
bar() { t 60 xcrun simctl status_bar $DEV override --time 9:41 --dataNetwork wifi --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100 >/dev/null 2>&1; }

# 아이패드 상태 막대(시각 · 날짜)가 그려졌는가 — 앱을 띄운 직후엔 가끔 통째로 비어 찍힌다
has_bar() { [[ $KIND = iphone ]] || python3 -c "import sys;from PIL import Image;a,b=Image.open(sys.argv[1]).convert('L').crop((40,12,420,52)).getextrema();sys.exit(b-a<40)" $1; }

locale_of() {
  case $1 in
    ko) echo ko_KR ;; en) echo en_US ;; en-GB) echo en_GB ;; zh-Hans) echo zh_CN ;; zh-Hant) echo zh_TW ;;
    ja) echo ja_JP ;; ru) echo ru_RU ;; es) echo es_ES ;; de) echo de_DE ;; fr) echo fr_FR ;; it) echo it_IT ;;
    pt-BR) echo pt_BR ;; th) echo th_TH ;; vi) echo vi_VN ;; cs) echo cs_CZ ;; da) echo da_DK ;; el) echo el_GR ;;
    fi) echo fi_FI ;; id) echo id_ID ;; nb) echo nb_NO ;; nl) echo nl_NL ;; pl) echo pl_PL ;; sv) echo sv_SE ;;
    tr) echo tr_TR ;; ar) echo "ar_SA@calendar=gregorian;numbers=latn" ;; *) echo en_US ;;
  esac
}

t 120 xcrun simctl boot $DEV 2>/dev/null
t 300 xcrun simctl bootstatus $DEV -b >/dev/null
bar
t 300 xcrun simctl install $DEV $APP || { echo "설치 실패"; exit 1; }

for lang in $LANGS; do
  echo "▸ $lang"
  if [[ $KIND = ipad ]]; then
    out=docs/screenshots/raw/$lang/ipad-
    # 아이패드 상태 막대의 날짜와 창 이름은 앱이 아니라 시스템 언어를 따른다 → 언어마다 바꾸고 홈을 다시 띄운다
    t 30 xcrun simctl spawn $DEV defaults write .GlobalPreferences AppleLanguages -array $lang
    t 30 xcrun simctl spawn $DEV defaults write .GlobalPreferences AppleLocale $(locale_of $lang)
    t 30 xcrun simctl spawn $DEV launchctl stop com.apple.SpringBoard
    sleep 30; bar   # 짧으면 첫 그림에 상태 막대가 비어 나온다
  else out=docs/screenshots/raw/$lang/; fi
  mkdir -p ${out:h}
  for name in ${(ok)SCENE}; do
    [[ -n ${ONLY:-} && " $ONLY " != *" $name "* ]] && continue
    file=$out$name.png; ok=
    for try in 1 2 3 4; do
      t 180 xcrun simctl launch --terminate-running-process $DEV $BUNDLE -screenshotScene $SCENE[$name] -LeeoSaleOff YES \
        -leeo.celebration.done "(welcome,tier.pro)" -AppleLanguages "($lang)" -AppleLocale $(locale_of $lang) >/dev/null 2>&1 || continue
      sleep ${WAIT:-10}   # 데모 봇이 다 들어오고 판이 설 때까지
      [[ $(xcrun simctl spawn $DEV launchctl list) = *$BUNDLE* ]] || { echo "  앱이 꺼짐 $name"; continue; }
      # 시뮬레이터는 Documents 아래에 직접 못 쓸 때가 있다 → 임시 파일로 찍고 옮긴다
      tmp=${TMPDIR:-/tmp}/moonlit-shot-$$.png
      t 90 xcrun simctl io $DEV screenshot $tmp >/dev/null 2>&1 && has_bar $tmp && mv -f $tmp $file && ok=1 && break
    done
    [[ -n $ok ]] && echo "  $file" || { echo "  ✗ $file"; missing+=($file); }
  done
done
t 60 xcrun simctl shutdown $DEV
(( $#missing )) && { print -l "못 찍음:" $missing; exit 1; }
exit 0
