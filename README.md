# ❄️ Kartopu Savaşı 2.5D

<img src="docs/kartopu-25d/ikon.png" width="96" align="right" alt="Oyun ikonu">

**Kardelen İlkokulu'nun karla kaplı bahçesinde kartopu savaşı!** Bahçede özgürce dolaş,
kızgın kardan adamlara, yaramaz çocuklara ve kayan penguenlere kartopu at, her 5. teneffüste
gelen **Kar Kralı**'nı yen. Topladığın yıldızlarla gardıroptan yeni şapkalar al.

Çocuklar için tasarlanmış, Godot 4.7 ile yapılmış 2.5D (yukarıdan, eğik kameralı 3D) bir mobil oyun.

| | |
|---|---|
| ![Ana menü](docs/kartopu-25d/menu.jpg) | ![Oyun](docs/kartopu-25d/oyun.jpg) |
| ![Kar Kralı](docs/kartopu-25d/kar-krali.jpg) | ![Gardırop](docs/kartopu-25d/gardirop.jpg) |

## 📲 Telefona kurmak

**Doğrudan indirme:** https://github.com/drdZeki/deneme1/releases/latest/download/KartopuSavasi25D.apk

Bağlantıyı telefonun tarayıcısında aç, inen `KartopuSavasi25D.apk` dosyasına dokunup kur
(ayarlardan "bilinmeyen kaynaklardan yükleme" izni gerekebilir). Her yeni sürüm aynı anahtarla
imzalandığı için güncellemeler eski sürümün üstüne kurulur; yıldızların ve şapkaların silinmez.
Tüm sürümler: https://github.com/drdZeki/deneme1/releases

APK, `kartopu-savasi-25d/` klasöründe bir değişiklik her push edildiğinde GitHub Actions
(`.github/workflows/kartopu-25d.yml`) tarafından otomatik derlenir ve sürüm sayfasına yüklenir.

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
**HIZLI BOT** · **KALKAN** · **KARDAN DOST** (senin için savaşan yardımcı kardan adam)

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
  shaders/                  parıldayan kar zemini, buz, dalgalanan bayrak, yumuşak gölge
  assets/                   Baloo 2 yazı tipi (OFL), kodla üretilen sesler ve müzikler
  tools/                    gen_audio.py (ses/müzik sentezi), make_icon.py (ikon)
```

### Teknik notlar
- **Tüm modeller kodla oluşturulur** (hazır 3D model yok): karakterler, okul, ağaçlar, oyun parkı…
  Statik bahçe malzemeye göre birleştirilerek (mesh batching) telefonda az çizim çağrısıyla çizilir.
- **Tüm sesler ve iki müzik parçası** `tools/gen_audio.py` ile numpy kullanılarak sentezlendi.
- Mobil için GL Compatibility oluşturucu, yatay ekran, çoklu dokunma, telefon titreşimi,
  geri tuşu desteği, uygulama arka plana geçince otomatik mola.
- Test kolaylığı için komut satırı seçenekleri: `--scene=game`, `--bot` (kendi kendine oynar),
  `--wave=5`, `--nosave`, `--shots=2:/yol/a.png`.

---

## Eski proje: Kartopu Saldırısı (Kotlin)

Depodaki `app/` klasörü, önceki 2D Kotlin oyunu **Kartopu Saldırısı**'dır: siperlerin arkasına
saklanan çocuklara kartopu fırlatılan, dalga dalga ilerleyen bir oyun. Kotlin, harici kütüphane yok,
tüm grafikler Canvas ile çizilir.

- APK: https://github.com/drdZeki/deneme1/releases/download/surum-9/KartopuSaldirisi.apk
- Derleme: `./gradlew assembleRelease` (çıktı: `app/build/outputs/apk/release/app-release.apk`)
- İş akışı (`.github/workflows/android.yml`) yalnızca `app/` ve Gradle dosyaları değişince çalışır.
