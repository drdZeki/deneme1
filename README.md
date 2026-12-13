# ❄️ Kartopu Savaşı 2.5D

<img src="docs/kartopu-25d/ikon.png" width="96" align="right" alt="Oyun ikonu">

**Kardelen İlkokulu'nun karla kaplı bahçesinde kartopu savaşı!** Bahçede özgürce dolaş,
kızgın kardan adamlara, yaramaz çocuklara ve kayan penguenlere kartopu at, her 5. teneffüste
gelen **Kar Kralı**'nı yen. Zil çalınca **okulun içine gir**: Buz Profesörü'nün dondurduğu
sınıfları tek tek kurtar! Topladığın yıldızlarla gardıroptan yeni şapkalar al.
Oyun, Buz Profesörü'nün okulu dondurduğu bir **açılış sahnesiyle** başlar.

Çocuklar için tasarlanmış, Godot 4.7 ile yapılmış 2.5D (yukarıdan, eğik kameralı 3D) bir mobil oyun.

| | |
|---|---|
| ![Ana menü](docs/kartopu-25d/menu.jpg) | ![Oyun](docs/kartopu-25d/oyun.jpg) |
| ![Kar Kralı](docs/kartopu-25d/kar-krali.jpg) | ![Gardırop](docs/kartopu-25d/gardirop.jpg) |
| ![Okulun içi: giriş holü](docs/kartopu-25d/okul-hol.jpg) | ![Donmuş kütüphanede savaş](docs/kartopu-25d/okul-kutuphane.jpg) |

## 📲 Telefona kurmak

**Doğrudan indirme:** https://github.com/drdZeki/deneme1/releases/latest/download/KartopuSavasi25D.apk

Bağlantıyı telefonun tarayıcısında aç, inen `KartopuSavasi25D.apk` dosyasına dokunup kur
(ayarlardan "bilinmeyen kaynaklardan yükleme" izni gerekebilir). Her yeni sürüm aynı anahtarla
imzalandığı için güncellemeler eski sürümün üstüne kurulur; yıldızların ve şapkaların silinmez.
Tüm sürümler: https://github.com/drdZeki/deneme1/releases

APK, `kartopu-savasi-25d/` klasöründe bir değişiklik her push edildiğinde GitHub Actions
(`.github/workflows/kartopu-25d.yml`) tarafından otomatik derlenir ve sürüm sayfasına yüklenir.

## 📖 Hikâye: Kardelen İlkokulu ve Sonsuz Kış

Kar Şenliği sabahı sen, **Ece** ve **Can** bahçede bir kardan adam yaparsınız. Havuç burnunu
sen takarsın ve adını **Pamuk** koyarsınız. Tam o sırada gökyüzü kararır, okulun çatısında
**Buz Profesörü** belirir: baharın hiç gelmemesini, okulun sonsuza dek kışta kalmasını ister.
Okulun kapısını buzla kilitler, bahçedeki kardan adamları kızgın birer savaşçı olarak uyandırır.
Pamuk'a ise büyüsü işlemez, çünkü onu sevgiyle yaptınız: Pamuk senin dostun olur.
Oyundaki **KARDAN DOST** güçlendirmesi aslında Pamuk'tur.

| | |
|---|---|
| ![Kardan adamımız bitti!](docs/kartopu-25d/hikaye-cocuklar.jpg) | ![Buz Profesörü çatıda](docs/kartopu-25d/hikaye-profesor.jpg) |
| ![Kapı buzla kilitlendi](docs/kartopu-25d/hikaye-buz-kapi.jpg) | ![Pamuk canlandı](docs/kartopu-25d/hikaye-pamuk.jpg) |

### 👑 Kar Kralı geliyor!
**5. teneffüste Kar Kralı ilk kez sahaya çıkarken** (oyuncu bahçenin neresindeyse orada) yer
sallanır, bahçedeki herkes donup bakakalır. Tek gözlüklü iki **kraliyet habercisi** karın içinden
çıkıp boru çalar, **kırmızı halı** serilir: *"Dikkaaat! Kral Hazretleri geliyor!"* Haberci
kralın uzuuun unvan listesini okur; kâğıt yuvarlanarak oyuncunun ayaklarının dibine kadar gelir
(*"Kar Kralı Birinci! Buzların Efendisi! Kartopların Sahibi! Kızakların Hükümdarı! Havuçların..."*).
Kral bağırır: *"KISA KES!"* Haberci: *"...Kral geldi."* Kar Kralı karın içinden yükselir, Buz
Profesörü'nün bahçe komutanı olduğunu söyler ve bahçedeki bütün kartoplarını ister. Oyuncu
vermez: *"İstiyorsan gel de al!"* Kral *"SALDIRIN!"* deyince haberciler kaçar: *"Ben sadece
haberciyim!"* Kral tam orada kapışmaya başlar.

| | |
|---|---|
| ![Kraliyet habercisi](docs/kartopu-25d/kral-haberci.jpg) | ![Uzuuun unvan listesi](docs/kartopu-25d/kral-unvan.jpg) |
| ![Kar Kralı yükseliyor](docs/kartopu-25d/kral-giris.jpg) | ![Ben KAR KRALI!](docs/kartopu-25d/kral-yakin.jpg) |

### 🤠 Bahçede düello (seslendirilmiş sahne)
**9. teneffüs başlarken** yan sınıfın çetesi gelir ve sahne vahşi batı düellosu gibi oynar:
rüzgâr uğuldar, uzaktan teneffüs uğultusu gelir, bir kartopu çalı yumağı gibi yuvarlanarak
geçer, ıslıklı düello müziği çalar, çete ağır adımlarla yaklaşır, gözler kısılır...
**Bu sahnede karakterler gerçekten konuşur:** ekranda yazı yoktur; konuşanın portresi, adı ve
sesle oynayan çubuklar görünür, konuşan karakterin ağzı sesle açılıp kapanır.
- Çete lideri **Kaan**: *"Demek bahçenin yeni kahramanı sensin, ha?"*
- **Mert**: *"Patron! İşte bu! Kar Kralı'nı bile yendi!"* · **Ozan**: *"Hiç ödev yok... Bütün gün teneffüs..."*
- Profesör çeteye "okul donarsa ders yok, sınav yok, ödev yok" sözü vermiştir. **Pamuk**
  araya girer: *"Ama kış hiç bitmezse bahar gelmez. Yaz tatili de gelmez!"* Sessizlik... rüzgâr,
  bir karga... *"Ne? Yaz tatili de mi gelmeyecek?"* *"Dondurma da yok mu yani?"*
- Kaan yine de inatçı: *"Olsun! Önce kartopu düellosu! Kazanan haklı sayılır!"*

Konuşma sırasında müzik kendiliğinden kısılır. Oyunun sesi kapalıysa yazı (altyazı) gösterilir.

### 🏫 Okula ilk giriş: "Biraz önce..."
Zil çalıp okula ilk kez girince sepya renkli (eski fotoğraf gibi) bir geri dönüş oynar:
- **Müdür Bey** holde, çay sehpasının yanında ince belli bardaktan çayını höpürdetir: *"Hüüüp!"*
  Buz Profesörü çıkagelir. Müdür Bey ona *"Veli toplantısı Cuma günü!"* der, Profesör de onu
  **çayını yudumlarken** dondurur: *"Size BUZLU ÇAY yapayım!"*
- **1-A sınıfında Ayşe Öğretmen** sorar: *"Kışın en güzel yanı nedir?"* Ali parmak kaldırır,
  uykucu öğrenci horlar. Profesör içeri dalıp *"HİÇ BİTMEMESİ!"* diye bağırınca öğretmen ona
  kızar: *"Parmak kaldırmadan söz alınmaz!"* Koca Profesör utanıp kollarını kaldırır, çocuklar
  kıkırdar... sonra *"BUZ SINAVI!"* der ve öğretmeni **parmağı havadayken** dondurur. Sınıf buz
  tutar, çocuklar kaçar, tahtaya "KAR TATİLİ YOK!" yazılır.
- Bugüne dönülür: buz kesmiş Müdür Bey oyuncuya *"Mmmf! Mmf mmmf!"* der.
  (Tercümesi: *"Çayım buz kesti! Kurtar beni evladım!"*)

| | |
|---|---|
| ![Müdür Bey'e buzlu çay](docs/kartopu-25d/okul-hikaye-cay.jpg) | ![Parmak kaldırmadan söz alınmaz!](docs/kartopu-25d/okul-hikaye-ogretmen.jpg) |
| ![Buz sınavı!](docs/kartopu-25d/okul-hikaye-donma.jpg) | ![Mmmf!](docs/kartopu-25d/okul-hikaye-mmmf.jpg) |

Donmuş Müdür Bey ve Ayşe Öğretmen oyunda **buz heykeli** olarak durur. **1-A kurtarılınca**
öğretmen buzdan çıkar ve yarım kalan cümlesini bitirir (*"...söz alınmaz! Aaa, buzlar erimiş!
Aferin, hepinize 100 puan!"*). **Buz Profesörü yenilince** Müdür Bey çözülür ve çayını yudumlamaya
devam eder. Kurtardığın yetişkinler yanlarına gelince sana döner ve konuşur.

### 🏀 Spor salonu: son ders
**Spor salonuna ilk girişte** Buz Profesörü'nü ısınma hareketi yaparken bulursun
(*"Bir-iki! Bir-iki!"*). Zıplarken kafası uçar, yakalayıp yerine takar: *"Ehem... kimse görmedi."*
Sonra sırrını söyler: *"Bahar gelirse ben ERİRİM!"* **Pamuk** yardıma gelir ve kapışma boyunca
yanında savaşır. Düdük çalar: *"SINAV ZAMANI!"*

**Profesör yenilince** dağılır, sonra sersem sersem toparlanır, ama kafası **ters takılmıştır**
(*"Neden herkes ters duruyor?"* ... *Çıt!*). Ağlar: *"Ben sadece baharda erimek istemedim!"*
Sen **kantindeki kocaman dondurucuyu** önerirsin, Pamuk da *"Seninle kalırım!"* der. Profesör
çok sevinir, okulu geri verir ve bütün okul erir... ama giderken bağırır: *"Bir dahaki zilde
RÖVANŞ!"* (Bu yüzden okul her macerada yeniden donar.)

| | |
|---|---|
| ![Isınma hareketleri](docs/kartopu-25d/spor-isinma.jpg) | ![Bahar gelirse ererim!](docs/kartopu-25d/spor-eririm.jpg) |
| ![Kafası ters!](docs/kartopu-25d/spor-ters-kafa.jpg) | ![Rövanş!](docs/kartopu-25d/spor-rovans.jpg) |

### 📚 Hikâye Defteri
Ana menüdeki **HİKÂYE** tuşu Hikâye Defteri'ni açar. Oyunda izlenen her sahne defterde açılır
ve **İZLE** tuşuyla istenildiği kadar yeniden izlenir; sahne bitince (ya da atlanınca) deftere
dönülür. Henüz görülmemiş sahneler kilitlidir ve nerede açılacaklarını söyler ("5. teneffüste
açılır", "Spor salonunda açılır"...). Kartlar oyundaki sırayla dizilir:
1. Kar Şenliği Sabahı · 2. Biraz Önce... · 3. Kar Kralı Geliyor! · 4. Bahçede Düello ·
5. Son Ders · 6. Dondurucu Fikri

<img src="docs/kartopu-25d/hikaye-defteri.jpg" width="640" alt="Hikâye Defteri">

### Sahneler hakkında
- Her sahne oyunda **bir kez** kendiliğinden oynar; sonra Hikâye Defteri'nden yeniden izlenir.
- Sahne oynarken düşmanlar durur, oyuncu vurulmaz.
- Sahne oyunun kendi 3D dünyasında, oyunun karakterleriyle oynar. Kamera kayar, gökyüzü kararır,
  büyü ışınları ve dalgaları çıkar.
- Konuşmalar altta, konuşanın **kodla çizilmiş portresi** ve renkli adıyla yazılır. Yazı harf harf
  akar (her konuşanın kendi "bip" sesi vardır). **Ekrana dokun:** yazı hemen tamamlanır, bir daha
  dokununca sonraki satıra geçilir. Dokunmazsan okuma süresi kadar bekler.
- **ATLA** tuşu (ya da telefonun geri tuşu) sahneyi atlar. Atlanınca da kapı buzla kilitli kalır.
- Zil ilk çaldığında okulun kapısındaki **buz kilidi kırılır**.
- Sahnelerin metni `scripts/story/story.gd` dosyasındadır. Her `say(...)` satırı bir konuşma
  balonudur, değiştirmek kolaydır.

## 🎮 Nasıl oynanır?

| Ne | Nasıl |
|---|---|
| **Yürü** | Ekranın sol yarısına dokun, parmağını kaydır (joystick parmağının altında belirir) |
| **Kartopu at** | Sağdaki kartopu tuşuna dokun: en yakın düşmana kendiliğinden nişan alır |
| **DEV kartopu** | Tuşu basılı tut, halka dolunca bırak: büyük, alan hasarlı atış |
| **Kay** | KAY tuşu: hızla kayarsın, çarptığın düşmanları devirirsin, kayarken vurulmazsın |
| **Kar topla** | Durup bekle (eğilip kar toplar) ya da kürekli kar yığınına git (çok hızlı dolar) |
| **Mola** | Sağ üstteki ‖ tuşu ya da telefonun geri tuşu |

Klavyeyle de oynanır: **WASD/oklar** yürü, **Boşluk/J** at (basılı tut: dev atış), **Shift/K** kay, **Esc/P** mola.

### Teneffüsler
- Her **teneffüs** (dalga) bir öncekinden kalabalık. Teneffüs bitince bonus yıldız, sıcak kakao
  ve (çift teneffüslerde) bir güçlendirme gelir.
- Üst üste isabetler **KOMBO** yapar; "Süper! Harika! Efsane!" övgüleri, aynı anda birden çok
  düşman devirince "Çifte Atış!" ve "Kartopu Fırtınası!" bonusları vardır.
- Yeni bir düşman türü ilk kez gelirken kısa bir uyarı çıkar; bazı teneffüsler temalıdır:
  **PENGUEN AKINI!** (7, 12, 17…) ve **YAN SINIFIN ÇETESİ!** (9, 14, 19…).
- Ekranın dışındaki düşmanlar kenarda **kırmızı oklarla** gösterilir.
- Küçük çocuklar için **Ayarlar → Zorluk: Kolay** (7 can, daha az düşman).
- Oyun sonunda ulaştığın teneffüse göre 1–3 yıldızlık karne ve rekor kaydı.

### Düşmanlar
| | |
|---|---|
| ⛄ **Kardan adam** | Zıplayarak yaklaşır, kollarını kaldırıp üstüne atlar. Ölünce kafası uçar! |
| 🧊 **Buz kardan adam** | Silindir şapkalı mavi kardan adam: daha hızlı ve daha dayanıklı |
| ⛄ **Minik kardan adam** | Küçük ve hızlı; Kar Kralı çağırır |
| 🧒 **Rakip çocuk** | Mesafesini korur, yan yan kaçar, nişan alıp atar. Yenilince beyaz bayrak sallar: "Pes ettim!" |
| 🐧 **Penguen** | "!" işareti verir, sonra göbeğinin üstünde kayarak saldırır (buzda daha hızlı) |
| 🎯 **Topçu** | Uzaktan yüksek kavisli dev top atar; düşeceği yer **kırmızı halkayla** gösterilir |
| 👑 **KAR KRALI** | Her 5. teneffüste: yelpaze atış, zıplayıp yere çakılma, asker çağırma. Yarı canında kızar! |

### Güçlendirmeler
**SICAK KAKAO** (+1 can) · **ÜÇLÜ ATIŞ** · **DEV KARTOPU** · **BUZ TOPU** (dondurur) ·
**HIZLI BOT** · **KALKAN** · **KARDAN DOST** (senin için savaşan dostun Pamuk)

### 🏫 Okul Macerası
**3. teneffüsten sonra** (ve sonra her 4 teneffüste bir) **zil çalar, okulun kapısı açılır.**
Sarı oku izleyip kapıya yürüyünce okulun içi yüklenir. Kötü **Buz Profesörü** bütün sınıfları
dondurmuş: yerler buz, pencereler kırağı, ışıklar sönük, tavanda buz sarkıtları…

| | |
|---|---|
| ![Okulun kapısı açıldı](docs/kartopu-25d/okul-kapisi.jpg) | ![Kurtarılmış müzik sınıfı](docs/kartopu-25d/okul-muzik.jpg) |
| ![Kantin](docs/kartopu-25d/okul-kantin.jpg) | ![Buz Profesörü ve Kar Kralı](docs/kartopu-25d/buz-profesoru.jpg) |

- **Koridor ve sınıflar:** renkli dolaplı koridor, giriş holü, **1-A sınıfı**, **müzik sınıfı**,
  **kütüphane**, **resim atölyesi**, **kantin** ve en sonda **spor salonu**. Kamera her yeri
  görebilsin diye okul "bebek evi" gibi kesitli çizilir: kameraya bakan duvarlar alçak ve camlıdır.
- **Her sınıf bir arena:** içeri girince kapı buzla kapanır, düşmanlar gruplar halinde gelir
  ("Saklananlar çıktı!"). Hepsini yenince buz kapı kırılır, **sınıfın buzları erir**, ışıklar
  yanar, kapı tabelasına **altın yıldız** takılır; yıldız yağmuru, güçlendirme ve kakao gelir.
- **5 sınıf kurtarılınca** spor salonunun buz kilidi kırılır: **BUZ PROFESÖRÜ** (kepli, gözlüklü,
  bıyıklı, papyonlu, cetvelli dev kardan adam) "SINAV ZAMANI!" der. Onu yenince bütün okul erir,
  büyük ödül alırsın; çıkış kapısından bahçeye dönersin.
- Koridorda arada bir **sınıftan kaçan** kardan adamlar dolaşır; **ıslak zemin** levhalı
  yerlerde kayarsın. Ekranın sol üstünde **mini harita**, üstte kurtarılan sınıf yıldızları,
  kenarda gidilecek yeri gösteren **altın ok** vardır.
- Okulun içine girince **okul bahçesi silinmez, hafızada bekletilir** (ağaçtan çıkarılır, çizilmez);
  çıkınca hiç yeniden kurulmadan aynen geri gelir. Yarım bıraktığın sınıflar da hatırlanır:
  bir sonraki zilde kaldığın yerden devam edersin. Okulu her kurtarışta bir sonraki macera zorlaşır.

**Kartopuyla vurulabilen eşyalar** (yakında düşman yoksa nişan kendiliğinden bunlara kayar):

| Eşya | Ne olur? |
|---|---|
| 🚪 Dolaplar | Açılır: yıldız, güçlendirme, kakao… ya da **sürpriz** minik kardan adam! |
| 🎹 Piyano · Ksilofon | Nota çalar (Do Re Mi…); ksilofonda gamı tamamla: **MÜZİK USTASI!** |
| 🥁 Davul | **BUM!** Çevredeki düşmanlar sersemler ve geri savrulur |
| 🎨 Boya kovaları | **RENK PATLAMASI!** Yakındakiler boyanır, yerde renkli boya gölleri kalır |
| 📚 Kitaplıklar | Kitap yağmuru ve yıldızlar |
| 🌍 Dünya küresi · 🔔 Zil · 🏀 Pota | Döner / çalar / "SAYI! +2" |
| ☕ Kakao makinesi | Sıcak kakao verir (yeşil ışık yanınca yine kullanılabilir) |

### Bahçe
Okul binası ve Türk bayrağı, seksek çizgili yol, salıncak–kaydırak–tahterevalli, basketbol sahası,
**kaygan donmuş gölet** (üstünde kayarsın!), kar kaleleri, kürekli kar yığınları, kızaklar,
"KAR ŞENLİĞİ" takı ve rengarenk bayrak süsleri, sürekli yağan kar.

### Görüntü ve performans
**Ayarlar → GÖRÜNTÜ VE PERFORMANS** (oyunda mola menüsünden de açılır; değişiklikler anında uygulanır):
- **Kalite:** Otomatik / Düşük / Orta / Yüksek. *Otomatik* oyun hızını ölçer, telefon yetişemezse
  kaliteyi kendiliğinden bir kademe düşürür ve bunu hatırlar (yeniden ölçmek için Otomatik'e tekrar dokun).
- **Elle ayarlar** (birini değiştirince kalite "Özel" olur): FPS sınırı (30/45/60/90/120),
  çözünürlük (%50–%100), gölgeler (kapalı/düşük/yüksek), kenar yumuşatma, parlama, sis,
  yağan kar (kapalı/az/çok), efekt yoğunluğu, ayak izi ve nefes buharı.
- **Performans göstergesi:** ekranın alt ortasında küçük, yarı saydam bir kutu (dokunmaları engellemez):
  FPS ve en düşük FPS, kare süresi, çizim çağrısı, üçgen ve nesne sayısı, bellek, işlem/fizik süresi,
  kalite seviyesi, ekran kartı adı ve kare süresi grafiği.

Eski telefonlarda takılma olursa **Düşük** seç: üçgen sayısı ~3 kat, çizim çağrısı ~2 kat azalır.

### Gardırop
8 şapka (Ponponlu Bere, Kulaklı Şapka, Tavşan Kulak, Geyik Boynuzu, Korsan Şapkası, Silindir Şapka,
Viking Miğferi, Kar Tacı), 8 mont rengi, 8 atkı rengi, 8 bere rengi. Şapkaları satın almadan önce
deneyebilirsin. İlerleme cihazda saklanır.

## 🛠️ Geliştirme

1. [Godot 4.7](https://godotengine.org/download) indir.
2. Godot'ta **İçe Aktar** → `kartopu-savasi-25d/project.godot` dosyasını seç → **F5** ile çalıştır.

Android için kendin dışa aktarmak istersen: Godot'ta Android dışa aktarma şablonlarını kur,
Editör Ayarları'nda Android SDK yolunu ver ve **Proje → Dışa Aktar → Android**'i kullan.

### Proje yapısı
```
kartopu-savasi-25d/
  scenes/main.tscn          tek sahne; her şey koddan kurulur
  scripts/autoload/         GameState (kayıt), Inp (girdi), Sfx (ses/müzik)
  scripts/game/             oyun dünyası, okul bahçesi, oyuncu, düşmanlar, kartopu, efektler
  scripts/ui/               ana menü, gardırop, arayüz, dokunmatik kontroller, mola/oyun sonu
  scripts/game/game_map.gd  haritaların ortak temeli (bahçe ve okulun içi), bölge/kapı yol bulma
  scripts/game/school_*.gd  okulun içi, sınıf eşyaları, vurulabilir eşyalar
  scripts/game/ice_statue.gd buz heykeli: donmuş Müdür Bey / Ayşe Öğretmen (kurtarılınca konuşur)
  scripts/story/            hikâye sahneleri: story.gd (senaryo), cutscene.gd (sahne oynatıcı:
                            kamera, yürüme, konuşma, ışık, efekt, ATLA), story_ui.gd (konuşma
                            kutusu, sinema bantları), portraits.gd (kodla çizilen portreler)
  shaders/                  parıldayan kar zemini, buz, dalgalanan bayrak, yumuşak gölge,
                            okul zeminleri (parke/halı/karo + eriyen buz)
  assets/                   Baloo 2 yazı tipi (OFL), kodla üretilen sesler ve müzikler
  assets/voice/             seslendirilmiş sahnelerin replikleri (tools/gen_voices.py üretir)
  tools/                    gen_audio.py (ses/müzik sentezi), gen_voices.py (seslendirme),
                            make_icon.py (ikon)
```

### Teknik notlar
- **Tüm modeller kodla oluşturulur** (hazır 3D model yok): karakterler, okul, ağaçlar, oyun parkı…
  Statik bahçe ve okul malzemeye göre birleştirilerek (mesh batching) telefonda az çizim çağrısıyla
  çizilir; yalnız rengi farklı malzemeler köşe rengine (vertex color) yazılıp tek malzemede toplanır
  (okulun içinde ~650 → ~75 statik çizim).
- **Tüm sesler** (çay höpürdetme, tebeşir gıcırtısı, kıkırdama, horlama, buz içinden "mmmf" dahil)
  **ve dört müzik parçası** (menü, bahçe, okulun içi, Buz Profesörü'nün sinsi ezgisi)
  `tools/gen_audio.py` ile numpy kullanılarak sentezlendi (`python3 tools/gen_audio.py story`
  yalnız hikâye seslerini üretir).
- **Seslendirme:** sesli sahnelerin replikleri `tools/gen_voices.py` ile üretilir. Açık kaynak
  [Piper](https://github.com/rhasspy/piper) Türkçe sesi (tek yetişkin erkek sesi) WORLD ses
  çözümleyicisiyle her karaktere dönüştürülür: perde, tını (gırtlak boyu), tonlamanın canlılığı
  ve hız karakter başına ayrıdır (Kaan, Mert, Ozan, Pamuk). Ayarlar Whisper konuşma tanıma ile
  anlaşılırlık ölçülerek seçildi (ortalama karakter hata oranı %3,7). Ağız hareketi ve
  konuşma çubukları, oyunda sesin o anki şiddetinden (spektrum çözümleyici) gelir.
  Uzaktan teneffüs uğultusu da aynı yolla üretilmiş çocuk seslerinden yapılır.
  Ses modeli: [tr_TR-dfki-medium](https://huggingface.co/rhasspy/piper-voices/tree/main/tr/tr_TR/dfki/medium)
  (veri: DFKI, lisans **CC BY-NC-SA 4.0**: ticari olmayan kullanım; `assets/voice/` altındaki
  sesler de aynı lisansla paylaşılır).
- Mobil için GL Compatibility oluşturucu, yatay ekran, çoklu dokunma, telefon titreşimi,
  geri tuşu desteği, uygulama arka plana geçince otomatik mola.
- Test kolaylığı için komut satırı seçenekleri: `--scene=game`, `--bot` (kendi kendine oynar),
  `--wave=5`, `--nosave`, `--shots=2:/yol/a.png`, `--inside` (okulun içinden başla),
  `--rooms=1a,muzik` (kurtarılmış sınıflar), `--dooropen`, `--census` (çizim analizi),
  `--intro` / `--nointro` (açılış sahnesini her zaman / hiç oynatma), `--skipat=6` (sahneyi
  6. saniyede atla), `--tapevery=1.5` (konuşmaları dokunarak hızlandır); okul sahnesini doğrudan
  izlemek için `--inside --intro`; spor salonu sahneleri için
  `--inside --rooms=1a,muzik,kutup,resim,kantin --intro --ppos=-14.5x0 --killboss=3`.
  Kar Kralı sahnesi için `--wave=5 --bossfirst --intro` (boss dalganın ilk düşmanı olur).
  Düello sahnesi için `--wave=9 --intro`.
  Hikâye Defteri: `--scene=menu --page=hikaye --storyall` (bütün sahneler açık);
  defterden bir sahneyi doğrudan izlemek için `--scene=game --replay=kar_krali`.

---

## Eski proje: Kartopu Saldırısı (Kotlin)

Depodaki `app/` klasörü, önceki 2D Kotlin oyunu **Kartopu Saldırısı**'dır: siperlerin arkasına
saklanan çocuklara kartopu fırlatılan, dalga dalga ilerleyen bir oyun. Kotlin, harici kütüphane yok,
tüm grafikler Canvas ile çizilir.

- APK: https://github.com/drdZeki/deneme1/releases/download/surum-9/KartopuSaldirisi.apk
- Derleme: `./gradlew assembleRelease` (çıktı: `app/build/outputs/apk/release/app-release.apk`)
- İş akışı (`.github/workflows/android.yml`) yalnızca `app/` ve Gradle dosyaları değişince çalışır.
