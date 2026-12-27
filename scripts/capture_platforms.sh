#!/bin/zsh
# Apple TV · Vision Pro · Mac 의 스토어 스크린샷을 언어마다 찍는다. 글을 얹지 않고 화면 그대로 올린다.
#   tv     → docs/screenshots/marketing/<스토어 언어>/tv-0N-….png      1920×1080 ("at 1080p" 기기로)
#   vision → docs/screenshots/marketing/<스토어 언어>/vision-0N-….jpg  3840×2160
#   mac    → docs/screenshots/marketing/<스토어 언어>/mac-0N-….jpg     2880×1800 (레티나 화면에서. 창을 뒤에 띄워 창만 찍고 바탕에 얹는다)
#            서명된 Debug 빌드여야 한다 — 임시 서명이면 iCloud 권한이 없어 앱이 꺼진다
# DeployBar 가 크기로 갈라 플랫폼마다 제 그림만 올린다. 확인: DeployBar --shotplan "달빛 오락실" --platform tvos
#
# 사용법: APP=<Debug 시뮬레이터 빌드 .app> zsh scripts/capture_platforms.sh tv|vision|mac <시뮬레이터 UDID, mac 은 -> [앱 언어 ...]
source "${0:A:h}/alone.sh"
set -u
cd "$(dirname "$0")/.."
KIND=$1; DEV=$2; shift 2
BUNDLE=com.example.MoonlitOrder
LANGS=(ko en en-GB ja zh-Hans zh-Hant ru es de fr it pt-BR th vi cs da el fi id nb nl pl sv tr ar)
(( $# )) && LANGS=($@)
typeset -A STORE=(en en-US es es-ES de de-DE fr fr-FR nl nl-NL)   # 스토어 폴더 이름이 앱 언어와 다른 것
typeset -A SCENE
if [[ $KIND = tv ]]; then SCENE=(01-draw draw 02-result result 03-lobby lobby 04-over over); SIZE=1920x1080; WAIT=${WAIT:-2.5}
else SCENE=(01-liar-vote liarVote 02-liar-result liarResult 03-draw draw 04-role role 05-home home); SIZE=3840x2160; WAIT=${WAIT:-10}; fi
[[ $KIND = mac ]] && SIZE=2880x1800
missing=()
RAW=$(mktemp -d)/raw.png; EXT=jpg; [[ $KIND = tv ]] && EXT=png   # 큰 그림은 jpg 로 (png 면 440MB)

# 마지막 방 기록은 글자가 아닌 값으로 덮어 "이어 하기" 칸이 안 뜨게 한다 (저장된 기록은 그대로다)
ARGS=(-moonorder.lastRoom.id "(x)" -hasSeenOnboarding YES -LeeoSaleOff YES -leeo.celebration.done "(welcome,tier.pro)")
if [[ $KIND = mac ]]; then
  BIN=$(mktemp -d)/win   # 앱 창의 번호를 알아낸다
  swiftc -o $BIN - <<'W'
import CoreGraphics
let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]]
func area(_ w: [String: Any]) -> Double { let b = w["kCGWindowBounds"] as! [String: Double]; return b["Width"]! * b["Height"]! }
let mine = list.filter { "\($0["kCGWindowOwnerPID"]!)" == CommandLine.arguments[1] && $0["kCGWindowLayer"] as? Int == 0 }
if let w = mine.max(by: { area($0) < area($1) }) { print(w["kCGWindowNumber"]!) }
W
  shoot() {   # 장면 · 언어 · 파일
    open -n -g ${=OPENENV:-} $APP --args -screenshotScene $1 -ApplePersistenceIgnoreState YES $ARGS -AppleLanguages "($2)" || return 1
    sleep $WAIT
    local pid=$(pgrep -nf "$APP/Contents/MacOS/MoonlitOrder")
    [[ -n $pid ]] || return 1
    screencapture -x -o -l$($BIN $pid) $3; local r=$?
    kill $pid; return $r
  }
else
  xcrun simctl boot $DEV 2>/dev/null; xcrun simctl bootstatus $DEV -b >/dev/null
  xcrun simctl install $DEV $APP || exit 1
  xcrun simctl ui $DEV appearance dark 2>/dev/null
  shoot() {
    # 끄자마자 켜면 홈으로 돌아가던 시뮬레이터가 새 앱을 뒤로 밀어낸다 → 한 박자 쉰다
    xcrun simctl terminate $DEV $BUNDLE 2>/dev/null; sleep 1
    xcrun simctl launch $DEV $BUNDLE -screenshotScene $1 $ARGS -AppleLanguages "($2)" >/dev/null 2>&1 || return 1
    sleep $WAIT
    xcrun simctl io $DEV screenshot $3 >/dev/null 2>&1
  }
fi

for lang in $LANGS; do
  out=docs/screenshots/marketing/${STORE[$lang]:-$lang}; mkdir -p $out
  for name in ${(ok)SCENE}; do
    file=$out/$KIND-$name.$EXT; ok=
    for try in 1 2 3; do
      shoot $SCENE[$name] $lang $RAW || continue
      # 투명 채널이 있으면 스토어가 거절한다. 홈 화면이 찍혔으면(앱의 짙은 남색이 아니면) 다시
      python3 - $RAW $SIZE $KIND $file <<'P' && { ok=1; break; }
import sys
from PIL import Image
raw, size, kind, f = sys.argv[1:]
im = Image.open(raw).convert("RGBA")
if kind == "vision":   # 창이 방 한가운데 작게 찍힌다 → 창 둘레만 남겨 글이 읽히게 키운다
    im = im.crop((800, 540, 3040, 1800)).resize((3840, 2160), Image.LANCZOS)
if kind == "mac":      # 처음 여는 크기의 창을 달빛 바탕 가운데에 얹는다
    if im.width < 1200: sys.exit("창이 아님 %s" % (im.size,))
    im = im.resize((round(im.width * 1600 / im.height), 1600), Image.LANCZOS)
    back = Image.linear_gradient("L").resize((2880, 1800))
    back = Image.composite(Image.new("RGBA", back.size, (122, 104, 190, 255)), Image.new("RGBA", back.size, (52, 60, 120, 255)), back)
    back.alpha_composite(im, ((2880 - im.width) // 2, 100))
    im = back
im = im.convert("RGB")
if "%dx%d" % im.size != size: sys.exit("크기 %s" % (im.size,))
r, g, b = im.getpixel((8, 8))
if kind == "tv" and not (r < 40 and g < 45 and b < 80): sys.exit("앱 화면이 아님")
im.save(f, optimize=True) if kind == "tv" else im.save(f, quality=93, subsampling=0, optimize=True)
P
    done
    [[ -n $ok ]] || missing+=("$lang/$name")
  done
  echo "▸ $lang"
done
[[ $KIND = mac ]] || xcrun simctl shutdown $DEV
(( $#missing )) && { echo "못 찍음: $missing"; exit 1; }
echo "✅ $KIND ${#LANGS}개 언어"
