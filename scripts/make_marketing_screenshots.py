#!/usr/bin/env python3
"""App Store 스크린샷: 원본 캡처 + 헤드라인 → 헤드리스 Chrome.

사용법: python3 scripts/make_marketing_screenshots.py [ko en ...]   (없으면 전부)

첫 장   달토끼 그림(moon_rabbits.py) — 원본 화면이 없다. 아이폰 1242×2688 · 아이패드 2064×2752
원본    docs/screenshots/raw/<언어>/0N-….png         아이폰 6.9" 캡처(1320×2868)
          02 · 03 라이어 게임(-screenshotScene liarVote · liarResult), 04 draw, 05 role, 06 home
          03-vote 는 소개 페이지(docs/site)만 쓴다
        아이패드 13" 는 같은 이름 앞에 ipad- (2064×2752). 둘 다 capture_screens.sh 가 찍는다
제출본  docs/screenshots/marketing/<스토어 로케일>/0N-….png · ipad-0N-….png
"""
import pathlib, sys
import concurrent.futures as cf
from moon_rabbits import *

RAW = ROOT / "docs" / "screenshots" / "raw"
OUT = ROOT / "docs" / "screenshots" / "marketing"
WORK = pathlib.Path("/tmp/moonlit-marketing")
STORE = {"ko": "ko", "en": "en-US", "en-GB": "en-GB", "ja": "ja", "zh-Hans": "zh-Hans", "zh-Hant": "zh-Hant", "ru": "ru", "es": "es-ES", "de": "de-DE", "fr": "fr-FR", "it": "it", "pt-BR": "pt-BR", "th": "th", "vi": "vi", "cs": "cs", "da": "da", "el": "el", "fi": "fi", "id": "id", "nb": "nb", "nl": "nl-NL", "pl": "pl", "sv": "sv", "tr": "tr", "ar": "ar"}

# (원본 파일, 헤드라인, 서브카피) — 언어마다 따로 쓴다. 라이어 게임 두 장의 글은 moon_rabbits.py 의 COPY.
SHOTS = {
    "ko": [
        ("04-draw.png",   "그리고<br>맞히고", "한 명이 그리면 나머지가 맞히는 달빛 화실"),
        ("05-role.png",   "내 역할은<br>나만 알아요", "숨어든 그림자를 찾는 정체 추리, 달빛 결사"),
        ("06-home.png",   "모이면 바로<br>파티게임 시작", "인터넷 없이 가까운 아이폰끼리 연결돼요"),
    ],
    "en": [
        ("04-draw.png",   "Draw it,<br>guess it", "One draws, the rest guess, in Moonlit Studio"),
        ("05-role.png",   "Only you<br>know your role", "Find the hidden Shadows in Moonlit Order"),
        ("06-home.png",   "Gather round,<br>start a party game", "Nearby iPhones connect with no internet"),
    ],
    "en-GB": [
        ("04-draw.png", "Draw it,<br>guess it", "One draws, the rest guess, in Moonlit Studio"),
        ("05-role.png", "Only you<br>know your role", "Find the hidden Shadows in Moonlit Order"),
        ("06-home.png", "Gather round,<br>start a party game", "Nearby iPhones connect with no internet"),
    ],
    "ja": [
        ("04-draw.png", "描いて、<br>当てて", "1人が描いて、残りが当てる「月光アトリエ」"),
        ("05-role.png", "自分の役職は<br>自分だけが知っている", "潜んだ影を探す正体推理「月光結社」"),
        ("06-home.png", "集まったらすぐ<br>パーティゲーム", "インターネットなしで近くのiPhone同士がつながります"),
    ],
    "zh-Hans": [
        ("04-draw.png", "画一画,<br>猜一猜", "在“月光画室”,一人画,其他人猜"),
        ("05-role.png", "你的身份<br>只有你知道", "在“月光结社”中找出潜伏的暗影"),
        ("06-home.png", "聚在一起<br>马上玩派对游戏", "不用网络,附近的iPhone就能相互连接"),
    ],
    "zh-Hant": [
        ("04-draw.png", "畫一畫,<br>猜一猜", "在“月光畫室”,一人畫,其他人猜"),
        ("05-role.png", "你的身分<br>只有你知道", "在“月光結社”中找出潛伏的暗影"),
        ("06-home.png", "聚在一起<br>馬上玩派對遊戲", "不用網路,附近的iPhone就能相互連線"),
    ],
    "ru": [
        ("04-draw.png", "Рисуй<br>и угадывай", "Один рисует, остальные угадывают в «Лунной студии»"),
        ("05-role.png", "Свою роль<br>знаете только вы", "Найдите затаившихся Теней в «Лунном ордене»"),
        ("06-home.png", "Собрались —<br>играем сразу", "iPhone рядом соединяются без интернета"),
    ],
    "es": [
        ("04-draw.png", "Dibuja<br>y adivina", "Uno dibuja y los demás adivinan en Estudio Lunar"),
        ("05-role.png", "Tu rol<br>solo lo sabes tú", "Encuentra a las Sombras escondidas en la Orden Lunar"),
        ("06-home.png", "Se juntan y<br>juegan al instante", "Los iPhone cercanos se conectan sin internet"),
    ],
    "de": [
        ("04-draw.png", "Zeichnen<br>und Raten", "Einer zeichnet, die anderen raten – im Mondlicht-Atelier"),
        ("05-role.png", "Deine Rolle<br>kennst nur du", "Finde die versteckten Schatten im Mondorden"),
        ("06-home.png", "Zusammenkommen,<br>sofort Partyspiel", "iPhones in der Nähe verbinden sich ohne Internet"),
    ],
    "fr": [
        ("04-draw.png", "Dessinez,<br>devinez", "Un dessine, les autres devinent dans Atelier Lunaire"),
        ("05-role.png", "Votre rôle,<br>vous seul le savez", "Trouvez les Ombres cachées dans l’Ordre Lunaire"),
        ("06-home.png", "On se retrouve,<br>on joue tout de suite", "Les iPhone à proximité se connectent sans Internet"),
    ],
    "it": [
        ("04-draw.png", "Disegna<br>e indovina", "Uno disegna, gli altri indovinano in Studio Lunare"),
        ("05-role.png", "Il tuo ruolo<br>lo sai solo tu", "Trova le Ombre nascoste nell’Ordine Lunare"),
        ("06-home.png", "Ci si ritrova,<br>si gioca subito", "Gli iPhone vicini si collegano senza Internet"),
    ],
    "pt-BR": [
        ("04-draw.png", "Desenhe<br>e adivinhe", "Um desenha, os outros adivinham no Ateliê Lunar"),
        ("05-role.png", "Seu papel<br>só você sabe", "Encontre as Sombras escondidas na Ordem Lunar"),
        ("06-home.png", "Reuniu o pessoal,<br>já joga na hora", "iPhones por perto se conectam sem internet"),
    ],
    "th": [
        ("04-draw.png", "วาดแล้ว<br>ทาย", "คนหนึ่งวาด คนอื่นทายใน สตูดิโอแสงจันทร์"),
        ("05-role.png", "บทบาทของคุณ<br>มีแต่คุณที่รู้", "หาเงามืดที่ซ่อนตัวในภาคีแสงจันทร์"),
        ("06-home.png", "มารวมกันแล้ว<br>เล่นเกมปาร์ตี้ทันที", "iPhone ใกล้กันเชื่อมต่อกันได้โดยไม่ต้องมีอินเทอร์เน็ต"),
    ],
    "vi": [
        ("04-draw.png", "Vẽ đi,<br>đoán đi", "Một người vẽ, những người còn lại đoán trong Xưởng Vẽ Ánh Trăng"),
        ("05-role.png", "Vai của bạn<br>chỉ mình bạn biết", "Tìm Bóng Tối ẩn nấp trong Hội Ánh Trăng"),
        ("06-home.png", "Tụ họp là<br>chơi tiệc tùng ngay", "iPhone ở gần kết nối với nhau không cần Internet"),
    ],
    "cs": [
        ("04-draw.png", "Kresli<br>a hádej", "Jeden kreslí, ostatní hádají v Měsíčním ateliéru"),
        ("05-role.png", "Svou roli<br>znáš jen ty", "Najdi ukryté Stíny v Měsíčním řádu"),
        ("06-home.png", "Sejdete se<br>a hned hrajete", "iPhony poblíž se propojí bez internetu"),
    ],
    "da": [
        ("04-draw.png", "Tegn<br>og gæt", "Én tegner, de andre gætter i Måneatelieret"),
        ("05-role.png", "Din rolle<br>kender kun du", "Find de skjulte Skygger i Måneordenen"),
        ("06-home.png", "Mød op,<br>og spil med det samme", "iPhones i nærheden forbindes uden internet"),
    ],
    "el": [
        ("04-draw.png", "Ζωγράφισε<br>και μάντεψε", "Ένας ζωγραφίζει, οι άλλοι μαντεύουν στο Εργαστήρι του Φεγγαριού"),
        ("05-role.png", "Τον ρόλο σου<br>τον ξέρεις μόνο εσύ", "Βρες τις κρυμμένες Σκιές στο Τάγμα της Σελήνης"),
        ("06-home.png", "Μαζευτείτε<br>και παίξτε πάρτι αμέσως", "Τα iPhone κοντά συνδέονται χωρίς ίντερνετ"),
    ],
    "fi": [
        ("04-draw.png", "Piirrä<br>ja arvaa", "Yksi piirtää, muut arvaavat Kuuateljeessa"),
        ("05-role.png", "Roolisi tiedät<br>vain sinä", "Etsi piileskelevät Varjot Kuuordosta"),
        ("06-home.png", "Kokoonnutte,<br>pelaatte heti", "Lähellä olevat iPhonet yhdistyvät ilman internetiä"),
    ],
    "id": [
        ("04-draw.png", "Gambar<br>dan tebak", "Satu menggambar, yang lain menebak di Studio Cahaya Bulan"),
        ("05-role.png", "Perannya<br>cuma kamu yang tahu", "Temukan Bayangan yang bersembunyi di Ordo Cahaya Bulan"),
        ("06-home.png", "Berkumpul,<br>langsung main game pesta", "iPhone terdekat tersambung tanpa internet"),
    ],
    "nb": [
        ("04-draw.png", "Tegn<br>og gjett", "Én tegner, de andre gjetter i Månestudioet"),
        ("05-role.png", "Rollen din<br>vet bare du", "Finn de skjulte Skyggene i Månordenen"),
        ("06-home.png", "Møt opp,<br>og spill med en gang", "iPhoner i nærheten kobles sammen uten internett"),
    ],
    "nl": [
        ("04-draw.png", "Teken<br>en raad", "Eén tekent, de rest raadt in het Maanatelier"),
        ("05-role.png", "Jouw rol<br>weet alleen jij", "Vind de verborgen Schaduwen in de Maanorde"),
        ("06-home.png", "Samenkomen,<br>meteen een feestspel", "iPhones in de buurt verbinden zonder internet"),
    ],
    "pl": [
        ("04-draw.png", "Rysuj<br>i zgaduj", "Jeden rysuje, reszta zgaduje w Księżycowej Pracowni"),
        ("05-role.png", "Swoją rolę<br>znasz tylko ty", "Znajdź ukryte Cienie w Zakonie Księżyca"),
        ("06-home.png", "Spotykacie się —<br>od razu gra imprezowa", "iPhone’y w pobliżu łączą się bez internetu"),
    ],
    "sv": [
        ("04-draw.png", "Rita<br>och gissa", "En ritar, de andra gissar i Månateljén"),
        ("05-role.png", "Din roll<br>vet bara du", "Hitta de gömda Skuggorna i Månorden"),
        ("06-home.png", "Samlas,<br>spela festspel direkt", "iPhones i närheten ansluter utan internet"),
    ],
    "tr": [
        ("04-draw.png", "Çiz,<br>tahmin et", "Ay Atölyesi’nde biri çizer, diğerleri tahmin eder"),
        ("05-role.png", "Rolünü<br>yalnızca sen bilirsin", "Ay Tarikatı’nda gizlenen Gölgeleri bul"),
        ("06-home.png", "Toplanın,<br>hemen parti oyunu", "Yakındaki iPhone’lar internetsiz bağlanır"),
    ],
    "ar": [
        ("04-draw.png", "ارسم<br>وخمّن", "واحد يرسم والباقون يخمّنون في مرسم القمر"),
        ("05-role.png", "دورك<br>لا يعرفه غيرك", "اكشف الظلال المختبئة في رابطة ضوء القمر"),
        ("06-home.png", "اجتمعوا<br>والعبوا فورًا", "أجهزة iPhone القريبة تتصل دون إنترنت"),
    ],
}

NIGHT = "body{background:linear-gradient(180deg,#0F1226,#2B1C52);color:#F5F3FB}.sub{font-weight:600;color:#B7B2D3;line-height:1.3}"
WIN = "body{background:linear-gradient(180deg,#8E2440,#2B1230);color:#fff}.sub{font-weight:600;color:#FFC9D0;line-height:1.3}"
DEVICE = """.dev{position:absolute;background:#0c0b10;border:5px solid #4a4768;box-shadow:0 50px 120px rgba(0,0,0,.55)}.dev img{width:100%;display:block}
.h,.sub{text-wrap:balance}"""
# 캔버스 가로 · 세로, 글 여백, 제목 (자리, 크기), 설명 (자리, 크기), 기기 (왼쪽, 위, 폭, 테두리, 모서리), 파일 앞말
IPHONE = (1242, 2688, 60, (190, 146), (570, 58), (111, 770, 1020, 27, 138), "")
IPAD = (2064, 2752, 120, (160, 176), (610, 72), (212, 850, 1640, 34, 84), "ipad-")


def first(lang):
    """첫 장(아이폰): 네 마리 중 한 마리만 제시어를 모른다."""
    t, w = COPY[lang], word(lang)
    body = (moon(820, -120, 620) + text("eye", t["eye"], 60, 160, 1122, 66, 1) + text("h", t["who"], 60, 265, 1122, 240, 2)
            + rabbit(110, 1010, 430, BLUE, look=8) + rabbit(702, 1010, 430, TEAL, look=-8)
            + rabbit(40, 1740, 540, PURPLE, look=10, z=3) + rabbit(640, 1660, 590, PINK, True, z=4)
            + tag(w, 325, 955, 100, 540, -4) + tag(w, 917, 955, 100, 540, 4) + tag(w, 310, 1700, 100, 540, -4)
            + tag(t["liar"], 925, 1640, 130, 560, 0, True) + foot(t, 1242, 54))
    return 1242, 2688, body, SKY


def first_ipad(lang):
    t, w = COPY[lang], word(lang)
    body = (moon(1450, -160, 820) + text("eye", t["eye"], 100, 170, 1864, 80, 1) + text("h", t["who"], 100, 285, 1864, 236, 2)
            + "".join(rabbit(x, 1030, 450, c, look=k) for x, c, k in ((155, BLUE, 8), (807, TEAL, 0), (1459, PURPLE, -8)))
            + "".join(tag(w, x, 985, 100, 600, r) for x, r in ((380, -4), (1032, 3), (1684, 4)))
            + rabbit(370, 1830, 520, GREEN, look=10, z=3) + rabbit(1110, 1760, 600, PINK, True, z=4)
            + tag(w, 630, 1785, 108, 640, -4) + tag(t["liar"], 1400, 1735, 145, 760, 0, True) + foot(t, 2064, 66))
    return 2064, 2752, body, SKY


def foot(t, w, size):
    return (f'<div class="abs" style="left:0;bottom:0;width:{w}px;height:{size * 3}px;background:{INK};z-index:8"></div>'
            + text("", t["foot"], 40, 0, w - 80, size, 1, f"top:auto;bottom:{size}px;color:#F5F3FB;font-weight:700;line-height:1.2;z-index:9"))


def shot(lang, device, name, title, sub):
    w, h, side, (hy, hs), (sy, ss), (x, y, dw, pad, r), prefix = device
    win = "liar-result" in name
    if lang in ("th", "vi"): hy, sy = hy - 30, sy + 10      # 글자 위아래 표시가 있어 줄이 높다
    body = (("" if win else stars(w, y)) + text("h", title, side, hy, w - 2 * side, hs, 2) + text("sub", sub, side, sy, w - 2 * side, ss, 2)
            + f'<div class="dev" style="left:{x}px;top:{y}px;width:{dw}px;padding:{pad}px;border-radius:{r}px">'
            + f'<img style="border-radius:{r - pad}px" src="{(RAW / lang / (prefix + name)).as_uri()}"></div>')
    return w, h, body, (WIN if win else NIGHT) + DEVICE


def render(lang):
    out, work = OUT / STORE[lang], WORK / lang
    pages = {"01-liar.png": first(lang), "ipad-01-liar.png": first_ipad(lang)}
    liar = [("02-liar-vote.png", *COPY[lang]["vote"]), ("03-liar-result.png", *COPY[lang]["result"])]
    for device in (IPHONE, IPAD):
        for name, title, sub in liar + SHOTS[lang]:
            if not (RAW / lang / (device[-1] + name)).exists(): raise SystemExit(f"원본 없음: {lang} {device[-1]}{name}")
            pages[device[-1] + name] = shot(lang, device, name, title, sub)
    for name, page in pages.items(): draw(lang, *page, out / name, work)


if __name__ == "__main__":
    with cf.ThreadPoolExecutor(2) as pool: list(pool.map(render, sys.argv[1:] or list(SHOTS)))
