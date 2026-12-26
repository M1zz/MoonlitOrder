"""스토어 첫 화면의 달토끼 그림과 언어별 문구. 스크린샷(make_marketing_screenshots.py)과
헤더 · 검색 결과(make_creative_assets.py)가 함께 쓴다.

이야기: 모두 같은 제시어를 들고 있는데 한 명만 모른다 — 라이어는 누구?
제시어(펭귄)는 앱 번역 파일에서 읽는다. 촬영 장면(-screenshotScene liarVote …)도 같은 낱말을 쓴다.
"""
import json, pathlib, random, subprocess
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
INK, GOLD, RED = "#1A1533", "#F2C759", "#F25A6B"
SKY = "body{background:linear-gradient(180deg,#F7CF5E 0%,#F2B545 62%,#E88F3C 100%);color:#1A1533}"

# eye: 그 나라 사람이 검색창에 칠 말 · who: 두 줄 제목 · liar: 빨간 이름표 · foot: 맨 아래 한 줄
# vote · result: 둘째 · 셋째 스크린샷의 (제목, 한 줄)
COPY = {
    "ko": dict(eye="라이어 게임", who="라이어는<br>누구?", liar="라이어!", foot="각자 아이폰으로 · 인터넷 없이 · 3~15명",
               vote=("말이 어색한<br>한 명을 찾아요", "한마디씩 설명하고, 의심되면 투표"),
               result=("잡았다,<br>라이어!", "마지막에 제시어를 맞히면 라이어의 역전승")),
    "en": dict(eye="Imposter word game", who="Who’s<br>the liar?", liar="Liar!", foot="Own iPhones · No internet · 3–15 players",
               vote=("Spot who’s<br>faking it", "One clue each, then vote"),
               result=("Caught<br>the liar!", "But guessing the word steals the win")),
    "ja": dict(eye="正体を見抜くパーティーゲーム", who="ライアーは<br>誰？", liar="ライアー！", foot="各自のiPhoneで · ネット不要 · 3〜15人",
               vote=("話が怪しい<br>1人を探そう", "ひと言ずつ説明して、怪しい人に投票"),
               result=("ライアーを<br>見つけた！", "最後にお題を当てれば、ライアーの逆転勝ち")),
    "zh-Hans": dict(eye="聚会推理游戏", who="谁是<br>说谎者？", liar="说谎者！", foot="各用各的 iPhone · 无需联网 · 3–15 人",
                    vote=("找出说话<br>可疑的那个人", "每人描述一句，然后投票"),
                    result=("抓到<br>说谎者了！", "最后猜中词语，说谎者就能翻盘")),
    "zh-Hant": dict(eye="派對推理遊戲", who="誰是<br>說謊者？", liar="說謊者！", foot="各用各的 iPhone · 免連網 · 3–15 人",
                    vote=("找出說話<br>可疑的那個人", "每人描述一句，然後投票"),
                    result=("抓到<br>說謊者了！", "最後猜中詞語，說謊者就能逆轉")),
    "ru": dict(eye="Игра для компании", who="Кто здесь<br>лжец?", liar="Лжец!", foot="Каждый со своим iPhone · Без интернета · 3–15 игроков",
               vote=("Найдите того,<br>кто притворяется", "Каждый даёт подсказку, потом голосуют"),
               result=("Лжец<br>пойман!", "Но если он угадает слово, победа за ним")),
    "es": dict(eye="Juego del impostor", who="¿Quién es el<br>mentiroso?", liar="¡Mentiroso!", foot="Cada uno con su iPhone · Sin internet · 3–15 jugadores",
               vote=("Descubre<br>quién disimula", "Una pista por persona y a votar"),
               result=("¡Pillado,<br>mentiroso!", "Pero si adivina la palabra, gana él")),
    "de": dict(eye="Imposter-Wortspiel", who="Wer ist<br>der Lügner?", liar="Lügner!", foot="Jeder am eigenen iPhone · Ohne Internet · 3–15 Spieler",
               vote=("Wer tut<br>nur so?", "Jeder gibt einen Hinweis, dann wird abgestimmt"),
               result=("Lügner<br>erwischt!", "Errät er das Wort, gewinnt er trotzdem")),
    "fr": dict(eye="Jeu de l’imposteur", who="Qui est<br>le menteur ?", liar="Menteur !", foot="Chacun son iPhone · Sans Internet · 3 à 15 joueurs",
               vote=("Trouvez qui<br>fait semblant", "Un indice chacun, puis on vote"),
               result=("Menteur<br>démasqué !", "Mais s’il devine le mot, il gagne")),
    "it": dict(eye="Gioco dell’impostore", who="Chi è<br>il bugiardo?", liar="Bugiardo!", foot="Ognuno col suo iPhone · Senza Internet · 3–15 giocatori",
               vote=("Scopri chi<br>fa finta", "Un indizio a testa, poi si vota"),
               result=("Bugiardo<br>beccato!", "Ma se indovina la parola, vince lui")),
    "pt-BR": dict(eye="Jogo do impostor", who="Quem é o<br>mentiroso?", liar="Mentiroso!", foot="Cada um no seu iPhone · Sem internet · 3 a 15 jogadores",
                  vote=("Descubra quem<br>está fingindo", "Uma dica de cada um e depois votação"),
                  result=("Mentiroso<br>descoberto!", "Mas, se ele acertar a palavra, vira o jogo")),
    "th": dict(eye="เกมปาร์ตี้จับคนโกหก", who="ใครคือ<br>ไลเออร์?", liar="ไลเออร์!", foot="เล่นบน iPhone ของแต่ละคน · ไม่ใช้เน็ต · 3–15 คน",
               vote=("หาคนที่<br>พูดมีพิรุธ", "ใบ้คนละคำ แล้วโหวต"),
               result=("จับไลเออร์<br>ได้แล้ว!", "แต่ถ้าทายคำถูก ไลเออร์พลิกกลับมาชนะ")),
    "vi": dict(eye="Trò chơi nhóm tìm kẻ nói dối", who="Ai là<br>kẻ nói dối?", liar="Nói dối!", foot="Mỗi người một iPhone · Không cần mạng · 3–15 người",
               vote=("Tìm người<br>đang giả vờ", "Mỗi người gợi ý một câu rồi bỏ phiếu"),
               result=("Bắt được<br>kẻ nói dối!", "Nhưng đoán trúng từ thì kẻ nói dối lật ngược ván")),
    "cs": dict(eye="Slovní párty hra", who="Kdo je<br>lhář?", liar="Lhář!", foot="Každý na svém iPhonu · Bez internetu · 3–15 hráčů",
               vote=("Najděte toho,<br>kdo to hraje", "Každý dá jednu nápovědu, pak se hlasuje"),
               result=("Lhář<br>dopaden!", "Když ale uhodne slovo, vyhraje on")),
    "da": dict(eye="Ordspil til festen", who="Hvem er<br>løgneren?", liar="Løgner!", foot="Hver sin iPhone · Uden internet · 3–15 spillere",
               vote=("Find den,<br>der lader som om", "Ét hint hver, og så stemmer I"),
               result=("Løgneren<br>er fanget!", "Men gætter løgneren ordet, vinder løgneren")),
    "el": dict(eye="Παιχνίδι παρέας με λέξεις", who="Ποιος είναι<br>ο ψεύτης;", liar="Ψεύτης!", foot="Ο καθένας στο iPhone του · Χωρίς ίντερνετ · 3–15 παίκτες",
               vote=("Βρείτε ποιος<br>προσποιείται", "Ένα στοιχείο ο καθένας, μετά ψηφοφορία"),
               result=("Ο ψεύτης<br>πιάστηκε!", "Αν όμως μαντέψει τη λέξη, κερδίζει")),
    "fi": dict(eye="Sanapeli porukalle", who="Kuka on<br>valehtelija?", liar="Valehtelija!", foot="Jokaisella oma iPhone · Ilman nettiä · 3–15 pelaajaa",
               vote=("Kuka vain<br>esittää?", "Yksi vihje kultakin, sitten äänestetään"),
               result=("Valehtelija<br>jäi kiinni!", "Mutta jos hän arvaa sanan, hän voittaa")),
    "id": dict(eye="Game kata impostor", who="Siapa si<br>pembohong?", liar="Pembohong!", foot="Pakai iPhone masing-masing · Tanpa internet · 3–15 pemain",
               vote=("Cari yang<br>pura-pura tahu", "Satu petunjuk per orang, lalu voting"),
               result=("Pembohong<br>tertangkap!", "Tapi kalau tebakannya benar, dia yang menang")),
    "nb": dict(eye="Ordspill til festen", who="Hvem er<br>løgneren?", liar="Løgner!", foot="Hver sin iPhone · Uten internett · 3–15 spillere",
               vote=("Finn den<br>som later som", "Ett hint hver, så stemmer dere"),
               result=("Løgneren<br>er tatt!", "Men gjetter løgneren ordet, vinner løgneren")),
    "nl": dict(eye="Imposter-woordspel", who="Wie is de<br>leugenaar?", liar="Leugenaar!", foot="Ieder op de eigen iPhone · Zonder internet · 3–15 spelers",
               vote=("Wie doet er<br>alsof?", "Ieder één hint, daarna stemmen"),
               result=("Leugenaar<br>betrapt!", "Maar wie het woord raadt, wint alsnog")),
    "pl": dict(eye="Słowna gra imprezowa", who="Kto jest<br>kłamcą?", liar="Kłamca!", foot="Każdy na swoim iPhonie · Bez internetu · 3–15 graczy",
               vote=("Znajdź tego,<br>kto udaje", "Każdy daje jedną wskazówkę, potem głosowanie"),
               result=("Kłamca<br>złapany!", "Ale jeśli odgadnie słowo, to on wygrywa")),
    "sv": dict(eye="Ordspel till festen", who="Vem är<br>lögnaren?", liar="Lögnare!", foot="Var sin iPhone · Utan internet · 3–15 spelare",
               vote=("Hitta den<br>som låtsas", "En ledtråd var, sedan röstar ni"),
               result=("Lögnaren<br>är fast!", "Men gissar lögnaren ordet vinner lögnaren")),
    "tr": dict(eye="Kelimeli parti oyunu", who="Yalancı<br>kim?", liar="Yalancı!", foot="Herkes kendi iPhone’unda · İnternetsiz · 3–15 oyuncu",
               vote=("Rol yapanı<br>bulun", "Herkes bir ipucu verir, sonra oylanır"),
               result=("Yalancı<br>yakalandı!", "Ama kelimeyi bilirse oyunu o kazanır")),
    "ar": dict(eye="لعبة كلمات جماعية", who="من هو<br>الكذّاب؟", liar="كذّاب!", foot="كلٌّ على جهاز iPhone الخاص به · دون إنترنت · 3–15 لاعبًا",
               vote=("اكتشفوا<br>من يتظاهر", "تلميح واحد من كل لاعب ثم التصويت"),
               result=("انكشف<br>الكذّاب!", "لكن إن خمّن الكلمة فالفوز له")),
}
COPY["en-GB"] = COPY["en"]

_strings = json.loads((ROOT / "MoonlitOrder/Localizable.xcstrings").read_text())["strings"]


def word(lang):
    """모두가 받은 제시어. 앱 화면과 같은 낱말이어야 한다."""
    return "펭귄" if lang == "ko" else _strings["펭귄"]["localizations"][lang]["stringUnit"]["value"]


BASE = """*{margin:0;padding:0;box-sizing:border-box}html,body{width:%dpx;height:%dpx;overflow:hidden}
body{position:relative;font-family:-apple-system,"SF Pro Display","Apple SD Gothic Neo",sans-serif}
:lang(ko){word-break:keep-all}.abs{position:absolute}.c{text-align:center}
.h{font-weight:900;letter-spacing:-.035em;line-height:1.1}.eye{font-weight:800;letter-spacing:-.01em;line-height:1.2}
.tag{position:absolute;font-weight:900;letter-spacing:-.02em;border-radius:999px;white-space:nowrap;translate:-50%% -50%%;line-height:1.2;
  padding:.24em .55em;box-shadow:0 16px 40px rgba(0,0,0,.35);background:#1A1533;color:#F2C759}
.liar{background:#F25A6B;color:#fff;outline:12px solid #fff}
:lang(ar) *,:lang(th) *{letter-spacing:0!important}:lang(th) .h,:lang(vi) .h{line-height:1.25}"""

# data-w(폭) · data-l(줄 수)를 지킬 때까지 글을 줄인다. 너무 작아지면 표시를 남겨 그림을 만들지 않는다.
FIT = """<script>document.fonts.ready.then(()=>{for(const e of document.querySelectorAll('[data-w]')){
let s=parseFloat(getComputedStyle(e).fontSize),m=s*.42;const r=document.createRange();r.selectNodeContents(e);
const bad=()=>{const b=r.getBoundingClientRect(),k=parseFloat(getComputedStyle(e).lineHeight);
return e.scrollWidth>+e.dataset.w+1||(e.dataset.l&&Math.round(e.clientHeight/k)>+e.dataset.l)};
while(bad()&&s>m){s-=2;e.style.fontSize=s+'px'}if(bad())document.body.dataset.overflow=1}document.body.dataset.done=1})</script>"""


def text(cls, html, x, y, w, size, lines, style=""):
    return (f'<div class="abs c {cls}" data-w="{w}" data-l="{lines}" '
            f'style="left:{x}px;top:{y}px;width:{w}px;font-size:{size}px;{style}">{html}</div>')


def tag(html, x, y, size, w, rot=0, liar=False):
    return (f'<div class="tag{" liar" if liar else ""}" data-w="{w}" '
            f'style="left:{x}px;top:{y}px;font-size:{size}px;rotate:{rot}deg;z-index:{7 if liar else 6}">{html}</div>')


BLUE, TEAL, PURPLE, GREEN, PINK = ("#5B6BE8", "#2B338F"), ("#2FA98F", "#14594C"), ("#8C5BD6", "#4B2A86"), ("#7FB23A", "#3E5F12"), (RED, "#9A2437")


def rabbit(x, y, w, colors, liar=False, look=0, z=2):
    """귀가 솟은 달토끼(직접 그린 도형, 200x300). 몸은 바닥까지 이어진다. 라이어는 한쪽 귀가 접히고 땀을 흘리며 카드에 ? 가 있다."""
    col, dark = colors
    ear = lambda x0, y0, h: (f'<rect x="{x0}" y="{y0}" width="42" height="{h}" rx="21" fill="{col}"/>'
                             f'<rect x="{x0 + 11}" y="{y0 + 14}" width="20" height="{h - 34}" rx="10" fill="{dark}" opacity=".45"/>')
    eyes = "".join(f'<ellipse cx="{c + look}" cy="162" rx="11" ry="16" fill="{INK}"/><circle cx="{c + 3 + look}" cy="155" r="4.5" fill="#fff"/>' for c in (70, 130))
    if liar:
        right = (f'<g transform="rotate(16 134 100)"><rect x="114" y="34" width="42" height="80" rx="21" fill="{col}"/>'
                 f'<g transform="rotate(62 135 48)">{ear(114, -22, 84)}</g></g>')
        mouth = f'<path d="M78 192 q7 -10 14 0 t14 0 t14 0" stroke="{INK}" stroke-width="6" fill="none" stroke-linecap="round"/>'
        extra = (f'<path d="M176 108 q-14 22 0 29 q14 -7 0 -29z M22 128 q-10 16 0 21 q10 -5 0 -21z" fill="#9BD8FF"/>'
                 f'<path d="M54 140 l26 -10 M146 140 l-26 -10" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>')
        card = f'<text x="100" y="272" font-size="44" font-weight="900" text-anchor="middle" fill="{RED}">?</text>'
    else:
        right = f'<g transform="rotate(12 134 96)">{ear(114, 0, 112)}</g>'
        mouth = f'<path d="M{88 + look} 184 q6 9 12 0 q6 9 12 0" stroke="{INK}" stroke-width="5.5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
        extra = ""
        card = f'<path d="M88 256 l9 10 l17 -20" stroke="{GOLD}" stroke-width="8" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
    cheeks = "".join(f'<ellipse cx="{c + look / 2}" cy="188" rx="12" ry="8" fill="#fff" opacity=".28"/>' for c in (46, 154))
    paws = "".join(f'<ellipse cx="{c}" cy="262" rx="15" ry="12" fill="{col}" stroke="{dark}" stroke-width="3"/>' for c in (62, 138))
    return (f'<svg class="abs" style="left:{x}px;top:{y}px;width:{w}px;z-index:{z};overflow:visible" viewBox="0 0 200 300">'
            f'<g transform="rotate(-12 66 96)">{ear(44, 0, 112)}</g>{right}'
            f'<path d="M100 78 C46 78 12 116 12 168 L6 302 V1200 H194 V302 L188 168 C188 116 154 78 100 78Z" fill="{col}"/>'
            f'{eyes}{mouth}{extra}{cheeks}<rect x="68" y="216" width="64" height="84" rx="12" fill="#15122b" stroke="#fff" '
            f'stroke-opacity=".35" stroke-width="3"/>{card}{paws}</svg>')


def moon(x, y, w):
    return (f'<svg class="abs" style="left:{x}px;top:{y}px;width:{w}px" viewBox="0 0 100 100">'
            f'<path d="M62 6A46 46 0 1 0 95 64 38 38 0 0 1 62 6Z" fill="#FFE59A"/></svg>')


def stars(w, h, n=60, seed=3):
    r = random.Random(seed)
    return "".join(f'<i class="abs" style="left:{r.randrange(w)}px;top:{r.randrange(h)}px;width:{(k := r.choice([4, 5, 7, 10]))}px;'
                   f'height:{k}px;border-radius:50%;background:#fff;opacity:{r.uniform(.2, .75):.2f}"></i>' for _ in range(n))


def draw(lang, w, h, body, css, png, work, clear=False):
    """HTML 을 그림으로. 글이 자리를 넘으면 그림을 만들지 않고 멈춘다(잘린 글이 스토어에 올라가는 것보다 낫다)."""
    work = pathlib.Path(work); work.mkdir(parents=True, exist_ok=True)
    png = pathlib.Path(png); png.parent.mkdir(parents=True, exist_ok=True)
    name = "-".join(png.with_suffix("").parts[-2:])
    page = work / f"{name}.html"
    page.write_text(f'<!doctype html><html lang="{lang}" dir="{"rtl" if lang == "ar" else "ltr"}"><meta charset="utf-8">'
                    f'<style>{BASE % (w, h)}{css}</style><body>{body}{FIT}</body></html>', encoding="utf-8")
    flags = ["--headless=new", f"--window-size={w},{h}", "--force-device-scale-factor=1", "--hide-scrollbars", "--disable-gpu",
             "--no-first-run", "--allow-file-access-from-files", "--virtual-time-budget=3000"] + (["--default-background-color=00000000"] if clear else [])
    # Chrome 은 가끔 아무것도 안 그리고 끝나거나 멈춘다 — 새 프로필로 다시 한다.
    for n in range(4):
        profile = f"--user-data-dir={work / f'chrome-{name}-{n}'}"
        try:
            dom = subprocess.run([CHROME, *flags, profile, "--dump-dom", page.as_uri()], capture_output=True, text=True, timeout=60).stdout
            if 'data-done="1"' not in dom: continue
            if 'data-overflow="1"' in dom: raise SystemExit(f"글이 자리를 넘는다: {png} — 문구를 줄일 것")
            png.unlink(missing_ok=True)
            subprocess.run([CHROME, *flags, profile, f"--screenshot={png}", page.as_uri()], capture_output=True, timeout=60)
        except subprocess.TimeoutExpired: pass
        if png.exists() and png.stat().st_size:
            with Image.open(png) as im: corner = im.convert("RGB").getpixel((5, h - 2))
            if clear or min(corner) < 235: return print("그림", png)      # 아래를 덜 그리면 흰 줄이 남는다 — 다시
    raise SystemExit(f"그리지 못했다: {png}")
