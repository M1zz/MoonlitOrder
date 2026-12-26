#!/usr/bin/env python3
"""제품 페이지 헤더 · 검색 결과(그림과 영상): 달토끼 넷 중 누가 라이어일까. HTML → 헤드리스 Chrome → ffmpeg.

사용법: python3 scripts/make_creative_assets.py [--video] [언어 ...]     (언어가 없으면 전부, --video 는 영상만)

자리
  docs/screenshots/creative/<스토어 로케일>/header.png   3840x1646  제품 페이지 맨 위
  docs/screenshots/creative/<스토어 로케일>/search.png   3840x2560  검색 결과
  docs/screenshots/creative/<영상 로케일>/search.mp4     3840x2560  검색 결과 영상 8초 (토끼가 살랑이고 라이어 이름표가 떨어진다)

글은 **반드시** 안전 영역 안에 둔다(그림은 넘쳐도 된다). Apple 공식 PSD 템플릿에서 잰 값이다:
  헤더 (1097, 493)-(2743, 1154) · 검색 결과 (836, 765)-(3004, 1795)
가격 · 할인 · 주소 · 수상 · 다른 플랫폼 이름은 넣지 않는다(Apple 가이드).
"""
import pathlib, shutil, subprocess, sys
from moon_rabbits import *

OUT = ROOT / "docs" / "screenshots" / "creative"
WORK = pathlib.Path("/tmp/moonlit-creative")
STORE = {"en": "en-US", "en-GB": "en-GB", "ja": "ja", "zh-Hans": "zh-Hans", "zh-Hant": "zh-Hant", "ru": "ru", "es": "es-ES", "de": "de-DE", "fr": "fr-FR", "it": "it", "pt-BR": "pt-BR", "th": "th", "vi": "vi", "cs": "cs", "da": "da", "el": "el", "fi": "fi", "id": "id", "nb": "nb", "nl": "nl-NL", "pl": "pl", "sv": "sv", "tr": "tr", "ar": "ar"}
# 영상은 다른 앱들과 같은 폴더 이름을 쓴다(de-DE 가 아니라 de). DeployBar 가 같은 언어 폴더를 찾아 준다.
VIDEO = {"es-ES": "es", "de-DE": "de", "fr-FR": "fr", "nl-NL": "nl"}

W, H = 3840, 2560
SECONDS = 8
# (가운데 x, 폭, y, 색, 라이어, 눈길)
CAST = [(1090, 520, 1350, BLUE, False, 8), (1630, 520, 1350, TEAL, False, 8), (2200, 620, 1290, PINK, True, 0), (2760, 520, 1350, PURPLE, False, -8)]


def one_line(lang):
    return COPY[lang]["who"].replace("<br>", "" if lang in ("ja", "zh-Hans", "zh-Hant") else " ")


def title(lang):
    return moon(2900, -260, 1000) + text("h", one_line(lang), 850, 775, 2140, 300, 1)


def member(lang, i):
    """토끼 한 마리와 그 이름표"""
    x, w, y, colors, liar, look = CAST[i]
    body = rabbit(x - w // 2, y, w, colors, liar, look, 4 if liar else 3)
    if liar: return body, tag(COPY[lang]["liar"], x - 10, 1235, 132, 620, -3, True)
    return body + tag(word(lang), x, 1300, 112, 500, -3 if x < 2000 else 4), ""


def header(lang):
    side = lambda x, w, y, c, look: rabbit(x - w // 2, y, w, c, look=look) + tag(word(lang), x, y - 60, 104, 480, -4 if x < 1900 else 4)
    body = (moon(2950, -240, 760) + side(340, 640, 690, BLUE, 10) + side(840, 540, 840, TEAL, 10)
            + side(3500, 640, 690, PURPLE, -10) + rabbit(2700, 800, 560, PINK, True, z=4)
            + tag(COPY[lang]["liar"], 2975, 790, 120, 560, -3, True)
            + text("eye", COPY[lang]["eye"], 1097, 500, 1560, 84, 1) + text("h", COPY[lang]["who"], 1097, 615, 1560, 230, 2))
    return 3840, 1646, body, SKY


def video(lang, out, work):
    """토끼들은 저마다 다른 박자로 살랑이고, 1.2초 뒤 라이어 이름표가 떨어진다. 처음과 끝이 이어진다."""
    layers = [("bg", title(lang), SKY)] + [(f"m{i}", member(lang, i)[0], "") for i in range(4)] + [("liar", member(lang, 2)[1], "")]
    for name, body, css in layers: draw(lang, W, H, body, css, work / f"{name}.png", work, clear=name != "bg")
    inputs, chain, last = [], [], "0:v"
    for name, *_ in layers: inputs += ["-loop", "1", "-framerate", "30", "-i", str(work / f"{name}.png")]
    turn = f"2*PI*t/{SECONDS}"
    moves = [f"14+14*sin({turn}*{k}+{p})" for k, p in ((4, 0), (5, 1.6), (6, .8), (4, 3))]
    drop = f"if(lt(t,1.2),-{H},if(lt(t,1.5),-900*(1.5-t)/.3,-60*abs(sin((t-1.5)*9))*exp(-(t-1.5)*4)+{moves[2]}))"
    for i, y in enumerate([moves[0], moves[1], moves[2], moves[3], drop], 1):
        chain.append(f"[{last}][{i}:v]overlay=0:'{y}':format=gbrp[v{i}]"); last = f"v{i}"
    out.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", *inputs, "-f", "lavfi", "-i", "anullsrc=r=44100:cl=stereo", "-filter_complex",
                    ";".join(chain) + f";[{last}]scale=out_color_matrix=bt709:out_range=tv,format=yuv420p,setparams=color_primaries=bt709:color_trc=bt709:colorspace=bt709[o]",
                    "-map", "[o]", "-map", f"{len(layers)}:a", "-t", str(SECONDS), "-r", "30", "-c:v", "libx264", "-preset", "veryfast", "-crf", "18",
                    "-profile:v", "high", "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709",
                    "-c:a", "aac", "-b:a", "64k", "-movflags", "+faststart", str(out)], check=True)
    print("영상", out)


if __name__ == "__main__":
    only_video, langs = "--video" in sys.argv, [a for a in sys.argv[1:] if a != "--video"]
    for lang in langs or list(COPY):
        store, work = STORE.get(lang, lang), WORK / lang
        if not only_video:
            draw(lang, *header(lang), OUT / store / "header.png", work)
            draw(lang, W, H, title(lang) + "".join("".join(member(lang, i)) for i in range(4)), SKY, OUT / store / "search.png", work)
        video(lang, OUT / VIDEO.get(store, store) / "search.mp4", work)
        shutil.rmtree(work, ignore_errors=True)
