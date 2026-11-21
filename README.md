# ❄️ Kartopu Saldırısı

Android için kartopu savaşı oyunu. Siperlerin arkasına saklanan çocuklara kartopu fırlat,
gelen toplardan kaç ya da duvarının arkasına eğil, dalga dalga gelen rakipleri devir!

## Oynanış

| Hareket | Nasıl |
|---|---|
| Kartopu fırlat | Ekranın üst kısmında düşmana **dokun** |
| Sağa-sola git | Alt bölgede parmağını **sürükle** |
| Saklan + kartopu yap | **EĞİL** tuşunu basılı tut |

- **Kırmızı halkalar** düşman topunun nereye düşeceğini gösterir: kaç ya da eğil.
- Eğildiğinde önündeki **kar duvarı** topları karşılar ama her darbede erir.
- Kartopun sınırlı (6). Eğilince hızlı, ayaktayken yavaş yeni top yaparsın.
- Üst üste isabetler **KOMBO** çarpanı verir (x5'e kadar).
- Her 5. dalgada **Dev Kardan Adam** gelir.

### Düşmanlar
- **Çocuk** – siperden çıkar, atar, saklanır.
- **İri Yarı** – 2 isabet ister, iri top atar.
- **Keskin Nişancı** – gözlüklü; hızlı ve isabetli, hareketini önceden hesaplar.
- **Koşucu** – sahanın ortasından koşarak geçer, durup bir kez atar.
- **Dev Kardan Adam** – yelpaze şeklinde 3 (sinirlenince 5) top atar.

### Güç topları (vurarak alınır)
- **KAKAO** +1 can · **ÜÇLÜ** 3'lü atış · **DEV TOP** alan hasarı · **BUZ** herkesi dondurur · **TAMİR** duvarı onarır

## APK'yı indirme

**Doğrudan indirme:** https://github.com/drdZeki/deneme1/releases/latest/download/KartopuSaldirisi.apk

Bağlantıyı telefonun tarayıcısında açın, inen `KartopuSaldirisi.apk` dosyasına dokunup kurun
(ayarlardan "bilinmeyen kaynaklardan yükleme" izni gerekebilir).
Tüm sürümler: https://github.com/drdZeki/deneme1/releases

## Kendin derlemek

Android Studio ile projeyi açıp çalıştırabilir ya da komut satırından:

```bash
./gradlew assembleRelease
# çıktı: app/build/outputs/apk/release/app-release.apk
```

## Teknik

- Kotlin, harici kütüphane yok (yalnızca Android SDK), minSdk 24 (Android 7.0), targetSdk 35
- Tüm grafikler Canvas ile kodla çizilir; tüm sesler kodla sentezlenir, hazır görsel/ses dosyası yok
- `SurfaceView` üzerinde ayrı iş parçacığında oyun döngüsü, çoklu dokunma desteği
- En yüksek skor ve ses ayarı cihazda saklanır
