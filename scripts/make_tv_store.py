#!/usr/bin/env python3
"""Apple TV 스토어 글을 만든다: python3 scripts/make_tv_store.py

- APPSTORE-tvOS.md: APPSTORE.md 에서 설명만 TV 앱에 맞는 글로 바꾼 것 (deploy.env 의 STORE_META_TVOS 가 읽는다)
- APPSTORE.md 의 `### 개인정보처리방침 본문`: docs/<언어>/privacy.html 의 글. TV 에는 브라우저가 없어 애플이 본문을 요구한다

APPSTORE.md 나 방침 페이지를 고쳤으면 다시 돌린다.
"""
import html, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FIELD = "### 개인정보처리방침 본문"

# 언어마다: 한 줄 소개 / 무엇이 보이나 / 쓰는 법 / 알아 둘 것
TV = {
"ko": ["거실 TV가 달빛 화실의 게임판이 됩니다.",
 "그리는 그림, 점수, 남은 시간이 큰 화면에 바로 나옵니다. 각자의 아이폰으로 그리고 맞히면서 TV를 함께 보세요.",
 "아이폰이나 아이패드의 달빛 오락실에서 달빛 화실 방을 만드세요. Apple TV에서 이 앱을 열고 방을 고르면 됩니다. 게임을 시작하기 전에 들어와 주세요.",
 "TV는 보여 주기만 합니다. 고른 제시어는 화가의 화면에만 보입니다. 게임을 하려면 아이폰이나 아이패드의 달빛 오락실이 필요하고, 모두 같은 Wi-Fi나 가까운 곳에 있어야 합니다. 계정은 필요 없습니다."],
"en": ["Turn your TV into the game board for Moonlit Studio.",
 "Drawings, scores and the time left appear on the big screen as you play. Everyone draws and guesses on their own iPhone while the whole room watches the TV.",
 "Open Moonlit Arcade on an iPhone or iPad and host a Moonlit Studio room. Then open this app on Apple TV and choose the room. Join before the game starts.",
 "The TV only shows the game. The chosen word stays on the artist’s own screen. To play, you need Moonlit Arcade on iPhone or iPad, with everyone nearby or on the same Wi-Fi. No account needed."],
"ja": ["テレビが月光アトリエのゲーム盤になります。",
 "描いている絵、得点、残り時間がそのまま大画面に映ります。それぞれのiPhoneで描いたり当てたりしながら、みんなでテレビを囲みましょう。",
 "iPhoneまたはiPadの月明かりアーケードで月光アトリエの部屋を作ります。次にApple TVでこのアプリを開き、部屋を選びます。ゲームが始まる前に入ってください。",
 "テレビは映すだけです。選んだお題は絵描きの画面にだけ表示されます。遊ぶにはiPhoneまたはiPad版のアプリが必要で、全員が近くにいるか同じWi-Fiにつながっている必要があります。アカウントは不要です。"],
"zh-Hans": ["让电视变成月光画室的游戏画板。",
 "正在画的画、分数和剩余时间会实时显示在大屏幕上。大家用自己的 iPhone 画画、猜词，一起看电视。",
 "先在 iPhone 或 iPad 上打开本应用，创建月光画室房间，再在 Apple TV 上打开本应用并选择房间。请在游戏开始前加入。",
 "电视只负责显示。选好的词只有画画的人能在自己的屏幕上看到。玩游戏需要 iPhone 或 iPad 版应用，并且大家要在附近或连接同一 Wi-Fi。无需账号。"],
"zh-Hant": ["讓電視變成月光畫室的遊戲畫板。",
 "正在畫的畫、分數和剩餘時間會即時顯示在大螢幕上。大家用自己的 iPhone 畫畫、猜詞，一起看電視。",
 "先在 iPhone 或 iPad 上打開本 App，建立月光畫室房間，再在 Apple TV 上打開本 App 並選擇房間。請在遊戲開始前加入。",
 "電視只負責顯示。選好的詞只有畫畫的人能在自己的螢幕上看到。玩遊戲需要 iPhone 或 iPad 版 App，而且大家要在附近或連接同一個 Wi-Fi。不需要帳號。"],
"ru": ["Телевизор становится игровым полем «Лунной студии».",
 "Рисунки, очки и оставшееся время сразу видны на большом экране. Все рисуют и угадывают на своих iPhone и вместе смотрят на телевизор.",
 "Откройте приложение на iPhone или iPad и создайте комнату «Лунной студии». Затем откройте это приложение на Apple TV и выберите комнату. Подключайтесь до начала игры.",
 "Телевизор только показывает игру. Выбранное слово остаётся на экране художника. Для игры нужно приложение на iPhone или iPad, а все игроки должны быть рядом или в одной сети Wi-Fi. Аккаунт не нужен."],
"es": ["Convierte la tele en el tablero de Estudio Lunar.",
 "Los dibujos, los puntos y el tiempo que queda aparecen al momento en la pantalla grande. Cada persona dibuja y adivina en su iPhone mientras todo el grupo mira la tele.",
 "Abre la app en un iPhone o iPad y crea una sala de Estudio Lunar. Después, abre esta app en el Apple TV y elige la sala. Entra antes de que empiece la partida.",
 "La tele solo muestra el juego. La palabra elegida aparece únicamente en la pantalla de quien dibuja. Para jugar hace falta la app en un iPhone o iPad, y estar cerca o en la misma red Wi-Fi. No se necesita cuenta."],
"de": ["Der Fernseher wird zum Spielbrett für das Mondlicht-Atelier.",
 "Zeichnungen, Punkte und Restzeit erscheinen sofort auf dem großen Bildschirm. Alle zeichnen und raten auf dem eigenen iPhone und schauen gemeinsam auf den Fernseher.",
 "Öffne die App auf einem iPhone oder iPad und erstelle einen Raum für das Mondlicht-Atelier. Öffne dann diese App auf dem Apple TV und wähle den Raum aus. Tritt bei, bevor das Spiel beginnt.",
 "Der Fernseher zeigt das Spiel nur an. Das gewählte Wort sieht nur, wer gerade zeichnet. Zum Spielen braucht ihr die App auf iPhone oder iPad und müsst in der Nähe oder im selben WLAN sein. Ein Konto ist nicht nötig."],
"fr": ["Votre télé devient le plateau de jeu de l’Atelier Lunaire.",
 "Les dessins, les scores et le temps restant s’affichent en direct sur le grand écran. Chacun dessine et devine sur son iPhone pendant que tout le monde regarde la télé.",
 "Ouvrez l’app sur un iPhone ou un iPad et créez un salon Atelier Lunaire. Ouvrez ensuite cette app sur l’Apple TV et choisissez le salon. Rejoignez-le avant le début de la partie.",
 "La télé ne fait qu’afficher le jeu. Le mot choisi reste sur l’écran de la personne qui dessine. Pour jouer, il faut l’app sur iPhone ou iPad, et être à proximité ou sur le même réseau Wi-Fi. Aucun compte n’est nécessaire."],
"it": ["La TV diventa il tabellone di Studio Lunare.",
 "Disegni, punti e tempo rimasto appaiono subito sul grande schermo. Ognuno disegna e indovina sul proprio iPhone mentre tutti guardano la TV.",
 "Apri l’app su un iPhone o iPad e crea una stanza di Studio Lunare. Poi apri questa app su Apple TV e scegli la stanza. Entra prima che inizi la partita.",
 "La TV mostra soltanto il gioco. La parola scelta resta sullo schermo di chi disegna. Per giocare serve l’app su iPhone o iPad e bisogna essere vicini o sulla stessa rete Wi-Fi. Non serve un account."],
"pt-BR": ["A TV vira o tabuleiro do Ateliê Lunar.",
 "Os desenhos, os pontos e o tempo restante aparecem na hora na tela grande. Cada um desenha e adivinha no próprio iPhone enquanto todo mundo olha para a TV.",
 "Abra o app em um iPhone ou iPad e crie uma sala do Ateliê Lunar. Depois, abra este app na Apple TV e escolha a sala. Entre antes de a partida começar.",
 "A TV só mostra o jogo. A palavra escolhida fica apenas na tela de quem desenha. Para jogar, é preciso ter o app no iPhone ou iPad, e todos devem estar por perto ou na mesma rede Wi-Fi. Não precisa de conta."],
"th": ["เปลี่ยนทีวีให้เป็นกระดานเกมของสตูดิโอแสงจันทร์",
 "ภาพวาด คะแนน และเวลาที่เหลือจะขึ้นจอใหญ่ทันที ทุกคนวาดและทายบน iPhone ของตัวเอง แล้วดูทีวีไปด้วยกัน",
 "เปิดแอปบน iPhone หรือ iPad แล้วสร้างห้องสตูดิโอแสงจันทร์ จากนั้นเปิดแอปนี้บน Apple TV แล้วเลือกห้อง โปรดเข้าห้องก่อนเกมเริ่ม",
 "ทีวีมีหน้าที่แสดงผลเท่านั้น คำที่เลือกจะเห็นเฉพาะบนหน้าจอของผู้วาด การเล่นต้องใช้แอปบน iPhone หรือ iPad และทุกคนต้องอยู่ใกล้กันหรือใช้ Wi-Fi เดียวกัน ไม่ต้องมีบัญชี"],
"vi": ["Biến TV thành bảng chơi của Xưởng Vẽ Ánh Trăng.",
 "Tranh vẽ, điểm số và thời gian còn lại hiện ngay trên màn hình lớn. Mỗi người vẽ và đoán trên iPhone của mình, còn cả nhóm cùng xem TV.",
 "Mở ứng dụng trên iPhone hoặc iPad rồi tạo phòng Xưởng Vẽ Ánh Trăng. Sau đó mở ứng dụng này trên Apple TV và chọn phòng. Hãy vào phòng trước khi ván chơi bắt đầu.",
 "TV chỉ hiển thị trò chơi. Từ khóa đã chọn chỉ hiện trên màn hình của người vẽ. Để chơi, bạn cần ứng dụng trên iPhone hoặc iPad, và mọi người phải ở gần nhau hoặc dùng chung Wi-Fi. Không cần tài khoản."],
"cs": ["Z televize se stane herní plocha Měsíčního ateliéru.",
 "Kresby, body a zbývající čas se hned ukazují na velké obrazovce. Každý kreslí a hádá na svém iPhonu a všichni společně sledují televizi.",
 "Otevřete aplikaci na iPhonu nebo iPadu a vytvořte místnost Měsíčního ateliéru. Potom otevřete tuto aplikaci na Apple TV a vyberte místnost. Připojte se ještě před začátkem hry.",
 "Televize hru jen zobrazuje. Vybrané slovo vidí jen ten, kdo kreslí. Ke hraní potřebujete aplikaci na iPhonu nebo iPadu a všichni musí být poblízku nebo na stejné Wi-Fi. Účet není potřeba."],
"da": ["Gør tv’et til spillebræt for Måneatelieret.",
 "Tegninger, point og resterende tid vises med det samme på den store skærm. Alle tegner og gætter på deres egen iPhone, mens hele selskabet følger med på tv’et.",
 "Åbn appen på en iPhone eller iPad, og opret et rum i Måneatelieret. Åbn derefter denne app på Apple TV, og vælg rummet. Gå ind, før spillet starter.",
 "Tv’et viser kun spillet. Det valgte ord ses kun på tegnerens skærm. For at spille skal I have appen på iPhone eller iPad og være i nærheden af hinanden eller på samme wi-fi. Der kræves ingen konto."],
"el": ["Η τηλεόραση γίνεται το ταμπλό για το Εργαστήρι του Φεγγαριού.",
 "Οι ζωγραφιές, οι πόντοι και ο χρόνος που απομένει εμφανίζονται αμέσως στη μεγάλη οθόνη. Όλοι ζωγραφίζουν και μαντεύουν στο δικό τους iPhone, ενώ η παρέα βλέπει την τηλεόραση.",
 "Ανοίξτε την εφαρμογή σε iPhone ή iPad και δημιουργήστε ένα δωμάτιο για το Εργαστήρι του Φεγγαριού. Μετά ανοίξτε αυτή την εφαρμογή στο Apple TV και επιλέξτε το δωμάτιο. Μπείτε πριν αρχίσει το παιχνίδι.",
 "Η τηλεόραση μόνο δείχνει το παιχνίδι. Η λέξη που επιλέχθηκε μένει στην οθόνη όποιου ζωγραφίζει. Για να παίξετε χρειάζεστε την εφαρμογή σε iPhone ή iPad και πρέπει να είστε κοντά ή στο ίδιο Wi-Fi. Δεν χρειάζεται λογαριασμός."],
"fi": ["Televisiosta tulee Kuuateljeen pelilauta.",
 "Piirrokset, pisteet ja jäljellä oleva aika näkyvät heti isolla ruudulla. Jokainen piirtää ja arvaa omalla iPhonellaan, ja koko porukka katsoo televisiota.",
 "Avaa appi iPhonessa tai iPadissa ja luo Kuuateljeen huone. Avaa sitten tämä appi Apple TV:ssä ja valitse huone. Liity ennen pelin alkua.",
 "Televisio vain näyttää pelin. Valittu sana näkyy ainoastaan piirtäjän näytöllä. Pelaamiseen tarvitaan appi iPhonessa tai iPadissa, ja kaikkien on oltava lähellä tai samassa Wi-Fi-verkossa. Tiliä ei tarvita."],
"id": ["Jadikan TV sebagai papan permainan Studio Cahaya Bulan.",
 "Gambar, skor, dan sisa waktu langsung tampil di layar besar. Semua orang menggambar dan menebak di iPhone masing-masing sambil menonton TV bersama.",
 "Buka aplikasi di iPhone atau iPad, lalu buat ruang Studio Cahaya Bulan. Setelah itu, buka aplikasi ini di Apple TV dan pilih ruangnya. Masuklah sebelum permainan dimulai.",
 "TV hanya menampilkan permainan. Kata yang dipilih hanya terlihat di layar si pelukis. Untuk bermain, diperlukan aplikasi di iPhone atau iPad, dan semua orang harus berdekatan atau memakai Wi-Fi yang sama. Tidak perlu akun."],
"nb": ["Gjør TV-en til spillebrett for Månestudioet.",
 "Tegninger, poeng og gjenstående tid vises med en gang på den store skjermen. Alle tegner og gjetter på sin egen iPhone mens hele gjengen følger med på TV-en.",
 "Åpne appen på en iPhone eller iPad og lag et rom i Månestudioet. Åpne deretter denne appen på Apple TV og velg rommet. Bli med før spillet starter.",
 "TV-en viser bare spillet. Det valgte ordet vises kun på skjermen til den som tegner. For å spille trenger dere appen på iPhone eller iPad, og alle må være i nærheten eller på samme Wi-Fi. Du trenger ingen konto."],
"nl": ["Maak van de tv het speelbord van Maanatelier.",
 "Tekeningen, punten en de resterende tijd verschijnen direct op het grote scherm. Iedereen tekent en raadt op de eigen iPhone, terwijl de hele groep naar de tv kijkt.",
 "Open de app op een iPhone of iPad en maak een kamer voor Maanatelier. Open daarna deze app op de Apple TV en kies de kamer. Doe mee voordat het spel begint.",
 "De tv laat het spel alleen zien. Het gekozen woord staat alleen op het scherm van de tekenaar. Om te spelen heb je de app op een iPhone of iPad nodig en moet iedereen in de buurt zijn of hetzelfde wifi-netwerk gebruiken. Een account is niet nodig."],
"pl": ["Telewizor staje się planszą Księżycowej Pracowni.",
 "Rysunki, punkty i pozostały czas od razu widać na dużym ekranie. Każdy rysuje i zgaduje na swoim iPhonie, a cała grupa patrzy na telewizor.",
 "Otwórz aplikację na iPhonie lub iPadzie i utwórz pokój Księżycowej Pracowni. Następnie otwórz tę aplikację na Apple TV i wybierz pokój. Dołącz, zanim gra się zacznie.",
 "Telewizor tylko pokazuje grę. Wybrane hasło widać wyłącznie na ekranie osoby, która rysuje. Do gry potrzebna jest aplikacja na iPhonie lub iPadzie, a wszyscy muszą być w pobliżu albo w tej samej sieci Wi-Fi. Konto nie jest potrzebne."],
"sv": ["Gör tv:n till spelbräde för Månateljén.",
 "Teckningar, poäng och återstående tid visas direkt på den stora skärmen. Alla ritar och gissar på sin egen iPhone medan hela gänget tittar på tv:n.",
 "Öppna appen på en iPhone eller iPad och skapa ett rum för Månateljén. Öppna sedan den här appen på Apple TV och välj rummet. Gå med innan spelet börjar.",
 "Tv:n visar bara spelet. Det valda ordet syns endast på tecknarens skärm. För att spela behöver ni appen på iPhone eller iPad, och alla måste vara i närheten eller på samma wifi. Inget konto behövs."],
"tr": ["Televizyonunuz Ay Atölyesi’nin oyun tahtasına dönüşür.",
 "Çizimler, puanlar ve kalan süre anında büyük ekranda görünür. Herkes kendi iPhone’unda çizer ve tahmin eder, tüm grup televizyonu izler.",
 "Uygulamayı bir iPhone veya iPad’de açıp Ay Atölyesi odası kurun. Ardından bu uygulamayı Apple TV’de açıp odayı seçin. Oyun başlamadan önce katılın.",
 "Televizyon yalnızca oyunu gösterir. Seçilen kelime sadece çizen kişinin ekranında kalır. Oynamak için iPhone veya iPad’de uygulama gerekir ve herkesin yakında ya da aynı Wi-Fi ağında olması gerekir. Hesap gerekmez."],
"ar": ["حوّلوا التلفاز إلى لوحة لعب لمرسم القمر.",
 "تظهر الرسومات والنقاط والوقت المتبقي مباشرة على الشاشة الكبيرة. يرسم كل شخص ويخمّن على جهاز iPhone الخاص به، بينما يتابع الجميع التلفاز.",
 "افتحوا التطبيق على iPhone أو iPad وأنشئوا غرفة لمرسم القمر، ثم افتحوا هذا التطبيق على Apple TV واختاروا الغرفة. انضموا قبل بدء اللعبة.",
 "يعرض التلفاز اللعبة فقط. أما الكلمة المختارة فلا تظهر إلا على شاشة من يرسم. يتطلب اللعب التطبيق على iPhone أو iPad، وأن يكون الجميع بالقرب من بعضهم أو على شبكة Wi-Fi نفسها. لا حاجة إلى حساب."],
}
TV["en-GB"] = TV["en"]


def policy(lang):
    """방침 페이지의 글만 — 제목 아래부터, 언어 고르기와 바닥글은 뺀다."""
    page = ROOT / "docs" / ("" if lang == "ko" else lang) / "privacy.html"
    s = page.read_text(encoding="utf-8")
    s = s[s.index("<h1"):]
    s = re.sub(r"<!--LANGNAV-->.*?<!--/LANGNAV-->|<footer.*", "", s, flags=re.S)
    s = re.sub(r"<!--.*?-->", "", s, flags=re.S)
    s = re.sub(r"\s+", " ", s)
    s = re.sub(r"</t[hd]>\s*<t[hd][^>]*>", ": ", s)
    s = re.sub(r"<h2[^>]*>", "\n\n", s)
    s = re.sub(r"<br\s*/?>|</(h1|h2|p|li|tr|div|section|ul|table)>", "\n", s)
    s = html.unescape(re.sub(r"<[^>]+>", "", s))
    lines = [re.sub(r" +", " ", x).strip() for x in s.split("\n")]
    return re.sub(r"\n{3,}", "\n\n", "\n".join(lines)).strip()


def main():
    path = ROOT / "APPSTORE.md"
    src = path.read_text(encoding="utf-8")
    parts = re.split(r"(?m)^(?=## )", src)
    phone, tv = [], []
    for part in parts:
        lang = part[3:].split("\n", 1)[0].strip()
        if not part.startswith("## ") or lang not in TV:
            phone.append(part)
            continue
        part = part.split(FIELD)[0].rstrip() + "\n"
        m = re.search(r"(### 설명\n\n)(.*?)(\n\n### )", part, flags=re.S)
        legal = m.group(2).rstrip().split("\n")[-2:]   # 이용약관 · 방침 주소
        assert all("https://" in x for x in legal), lang
        text = "\n\n".join(TV[lang] + ["\n".join(legal)])
        tv.append(part[:m.start(2)] + text + part[m.end(2):] + "\n")
        phone.append(part + f"\n{FIELD}\n\n{policy(lang)}\n\n")
    assert len(tv) == len(TV)
    path.write_text("".join(phone), encoding="utf-8")
    head = "# 달빛 오락실 App Store 문구 — Apple TV\n\n<!-- scripts/make_tv_store.py 가 만든다. 직접 고치지 않는다 -->\n\n"
    (ROOT / "APPSTORE-tvOS.md").write_text(head + "".join(tv).rstrip() + "\n", encoding="utf-8")


main()
