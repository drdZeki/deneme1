class_name Story
extends Cutscene
## KARDELEN İLKOKULU VE SONSUZ KIŞ: oyunun hikâye sahneleri.
##
## Hikâye: Kar Şenliği sabahı çocuklar bahçede bir kardan adam yapar ve adını Pamuk koyar.
## Tam o sırada okulun çatısında Buz Profesörü belirir: baharın hiç gelmemesini, okulun
## sonsuza dek kışta kalmasını ister. Kapıyı buzla kilitler, bahçedeki kardan adamları
## kızgın birer savaşçı olarak uyandırır. Pamuk'u ise sevgiyle yapıldığı için büyüsü
## etkilemez: Pamuk oyuncunun dostu olur (oyundaki KARDAN DOST güçlendirmesi Pamuk'tur).
##
## Metinleri değiştirmek kolaydır: her say(...) satırı ekranda bir konuşma balonudur.
## *yıldızlı* kelimeler konuşanın renginde yazılır. Konuşanlar: pamuk, profesor, ece, can, sen.

## Çocukların ve Pamuk'un sahnedeki yerleri (oyuncu oyuna (0, 0, 10) civarında başlar)
const P_PAMUK := Vector3(0.0, 0, 7.0)
const P_ECE := Vector3(-1.65, 0, 6.0)
const P_CAN := Vector3(2.6, 0, 6.3)
const P_SEN := Vector3(0.95, 0, 7.55)
const DOOR := Vector3(0, 0, -23.6)

const PAMUK_CFG := {"angry": false, "hat": "bere", "hat_color": Color("4cc37a"), "scarf_color": Color("ffc93c"), "body_color": Color("fbfdff")}
const PROF_CFG := {"hat": "kep", "cape": true, "cape_color": Color("1d2f55"), "scarf_color": Color("e84a4a"),
	"body_color": Color("eaf6ff"), "glasses": true, "mustache": true, "bowtie": true, "ruler": true}
const ECE_CFG := {"coat_color": Color("ff6fae"), "hat_color": Color("b06ae0"), "scarf_color": Color.WHITE,
	"mitten_color": Color("b06ae0"), "hair_color": Color("3b2416"), "hat_type": "bere"}
const CAN_CFG := {"coat_color": Color("4cc37a"), "hat_color": Color("ffc93c"), "scarf_color": Color("3a8dde"),
	"mitten_color": Color("3a8dde"), "hair_color": Color("1d1d26"), "hat_type": "kulakli", "pants_color": Color("3b3f66")}

## Profesör'ün uyandırdığı kardan adamlar: yer ve kova rengi
const WAKERS := [
	[Vector3(-4.5, 0, 2.5), Color("e84a4a")], [Vector3(4.8, 0, 2.0), Color("3a8dde")],
	[Vector3(-1.6, 0, -1.5), Color("ffc93c")], [Vector3(2.0, 0, -3.0), Color("b06ae0")],
	[Vector3(-7.4, 0, 8.8), Color("4cc37a")], [Vector3(7.6, 0, 8.6), Color("ff8a3d")],
	[Vector3(-5.2, 0, 12.0), Color("3a8dde")], [Vector3(4.6, 0, 11.8), Color("e84a4a")],
]


## Hikâye Defteri (ana menü): sahneler oyundaki sırasıyla. Bir sahne oyunda bir kez
## izlenince defterde açılır ve oradan istenildiği kadar yeniden izlenir.
## who: karttaki portre (bkz. Portraits), hint: henüz açılmamışsa nerede açılacağı
const BOOK := [
	{"id": "acilis", "title": "Kar Şenliği Sabahı", "desc": "Pamuk doğuyor, okul donuyor!",
		"who": "pamuk", "color": Color("35b46a"), "hint": "İlk oyunda açılır"},
	{"id": "okul", "title": "Biraz Önce...", "desc": "Buzlu çay ve buz sınavı",
		"who": "mudur", "color": Color("8a5a3c"), "hint": "Okula ilk girişte açılır"},
	{"id": "kar_krali", "title": "Kar Kralı Geliyor!", "desc": "Uzuuun unvan listesi: KISA\u00a0KES!",
		"who": "kral", "color": Color("8e2de2"), "hint": "5. teneffüste açılır"},
	{"id": "cete", "title": "Bahçede Düello", "desc": "Sesli sahne: yan sınıfın çetesi!",
		"who": "kaan", "color": Color("d93a3a"), "hint": "9. teneffüste açılır"},
	{"id": "spor", "title": "Son Ders", "desc": "Isınma hareketi ve uçan kafa!",
		"who": "profesor", "color": Color("3a8dde"), "hint": "Spor salonunda açılır"},
	{"id": "spor_son", "title": "Dondurucu Fikri", "desc": "Okul kurtuldu ama... RÖVANŞ!",
		"who": "sen", "color": Color("f0a020"), "hint": "Buz Profesörü'nü yenince açılır"},
]


## Bir sahneyi baştan sona oynatır
func play(id: String) -> void:
	begin()
	match id:
		"acilis":
			await acilis()
		"okul":
			await okul()
		"spor":
			await spor()
		"spor_son":
			await spor_son()
		"kar_krali":
			await kar_krali()
		"cete":
			await cete()
	await finish()

# ================================================================== AÇILIŞ

func acilis() -> void:
	var pl := game.player
	var me := pl.model
	var yard := game.yard
	var school_look := Vector3(0, 10.0, -26)

	# --- Oyuncular yerlerine
	var pamuk := snowman(PAMUK_CFG, P_PAMUK, PI)
	pamuk.set_process(false) # henüz canlı değil: kıpırdamaz
	var ece := kid(ECE_CFG, P_ECE, yaw_to(P_ECE, Vector3(0.4, 0, 9.5)))
	var can := kid(CAN_CFG, P_CAN, yaw_to(P_CAN, Vector3(0.6, 0, 9.5)))
	pl.global_position = Vector3(2.4, 0, 12.6)
	me.rotation.y = yaw_to(pl.global_position, P_SEN)
	await get_tree().process_frame
	pamuk.nose.visible = false

	# --- 1) Kar Şenliği sabahı: kamera bahçe kapısından okula doğru süzülür
	Sfx.play_music("music_menu")
	cam(Vector3(0, 5.0, 34.0), Vector3(0, 4.4, -8.0))
	game.cam_rig.cine_w = 1.0
	ui.set_black(1.0)
	ui.bars(true, 0.01)
	ui.fade(0.0, 1.4)
	cam(Vector3(0.3, 6.3, 19.5), Vector3(0.3, 1.5, 4.0), 6.5, 42)
	caption("Kardelen İlkokulu", "Kar Şenliği sabahı...", 2.4)
	await wait(4.6)

	# --- 2) Çocuklar kardan adamı bitiriyor
	cam(Vector3(-0.3, 2.6, 12.5), Vector3(0.5, 1.3, 6.9), 2.0, 40)
	walk(pl, me, P_SEN, 2.4, false)
	await wait(1.6)
	await wait(0.5)
	await say("ece", "Kardan adamımız bitti! Ama bir şey eksik...")
	face(can, Vector3(1.4, 0, 9.5))
	await say("can", "Burnu eksik! Havucu sen tak!")
	quiet()
	# Havuç burun
	var nose_at := pamuk.nose.global_position
	face(me, nose_at, 0.25)
	face(can, P_PAMUK + Vector3(0, 0, 1.0))
	face(ece, P_PAMUK + Vector3(0, 0, 1.0))
	var carrot := B.add(me.arm_r, B.cyl_mesh(0.0, 0.05, 0.3, 8), B.mat(Color("ff8a2a")), Vector3(0, -0.5, -0.1), Vector3(-90, 0, 0))
	actors.append(carrot)
	await wait(0.3)
	prop(me, "reach", 1.0, 0.45)
	await wait(0.55)
	carrot.visible = false
	pamuk.nose.visible = true
	pamuk.nose.scale = Vector3(0.2, 0.2, 0.2)
	prop(pamuk.nose, "scale", Vector3.ONE, 0.35, Tween.TRANS_BACK, Tween.EASE_OUT)
	sfx("twinkle")
	sparkle(nose_at, Color("fff3c4"), 10)
	prop(me, "reach", 0.0, 0.35)
	await wait(0.35)
	for k in [ece, can, me]:
		k.cheer = 1.0
	sfx("praise")
	await wait(1.1)
	face(ece, Vector3(0.4, 0, 9.5))
	await say("ece", "Çok tatlı oldu! Adı *PAMUK* olsun!")
	for k in [ece, can, me]:
		k.cheer = 0.0
	quiet()

	# --- 3) Gökyüzü kararır, çatıda Buz Profesörü belirir
	Sfx.stop_music()
	sfx("wind")
	mood(true, 2.2)
	await wait(0.9)
	for k in [ece, can, me]:
		face(k, k.global_position + Vector3(0, 0, -1), 0.4)
	await wait(0.5)
	sfx("whoosh")
	cam(Vector3(0, 3.0, -6.0), school_look, 1.2, 46)
	await wait(1.3)
	var prof := snowman(PROF_CFG, Vector3(0, 12.35, -28.6), PI, 2.3)
	prof.held_ball.material_override = B.mat(Color("8fe8ff"), 0.2, {"emit": 2.2})
	sfx("thunder")
	flash(Color("e6e0ff"), 0.9, 0.6)
	shake(0.5)
	poof(prof.global_position + Vector3(0, 2.0, 0), Color("b9a6ff"), 3.0)
	sparkle(prof.global_position + Vector3(0, 2.5, 0), Color("9fe8ff"), 20)
	prof.scale = Vector3.ONE * 0.2
	prop(prof, "scale", Vector3.ONE * 2.3, 0.6, Tween.TRANS_BACK, Tween.EASE_OUT)
	await wait(0.5)
	sfx("villain")
	music("music_villain")
	prof.arms_up = 0.6
	cam(Vector3(0, 10.2, -16.0), Vector3(0, 14.9, -28.6), 1.4, 36)
	await wait(1.2)
	prof.arms_up = 0.0
	await say("profesor", "Ha ha haa! Günaydın çocuklar! Ben *BUZ PROFESÖRÜ*!")
	await say("profesor", "Bu okul artık benim! Bahar hiç gelmeyecek, sonsuza dek *KIŞ* olacak!")
	quiet()

	# --- 4) Kapıyı buzla kilitler
	cam(Vector3(8.0, 3.2, -7.5), Vector3(0, 7.5, -25.0), 1.1, 52)
	prof.arms_up = 1.0
	await wait(1.0)
	sfx("spell")
	var hand := prof.held_ball.global_position
	beam(hand, DOOR + Vector3(0, 2.0, 0.3), Color("7fe0ff"), 1.1, 0.32)
	await wait(0.45)
	yard.set_door_iced(true, not skipping)
	sfx("freeze")
	sparkle(DOOR + Vector3(0, 2.0, 0.8), Color("bff3ff"), 24)
	poof(DOOR + Vector3(0, 1.0, 0.8), Color("cfefff"), 1.6)
	shake(0.25)
	await wait(0.6)
	prof.arms_up = 0.0
	cam(Vector3(3.0, 3.0, -13.0), Vector3(0, 1.2, -23.6), 0.9, 42)
	await wait(0.7)
	await say("profesor", "Kapıyı buzla kilitledim! Zil çalmadan kimse giremez!")
	cam(Vector3(0, 11.5, -19.5), Vector3(0, 15.3, -28.6), 0.8, 34)
	await say("profesor", "Kardan adamlarım... *UYANIN!*", {"shake": true, "hold": 1.2})
	quiet()

	# --- 5) Büyü dalgası bahçeye yayılır, kardan adamlar karın içinden çıkar
	prof.arms_up = 1.0
	sfx("thunder")
	flash(Color("cfc4ff"), 0.8, 0.5)
	shake(0.6)
	await wait(0.5)
	# Profesör bir buz bulutunda kaybolur (okulun içine, sınıfları dondurmaya gider)
	poof(prof.global_position + Vector3(0, 2.2, 0), Color("cfc4ff"), 3.2)
	sparkle(prof.global_position + Vector3(0, 2.6, 0), Color("9fe8ff"), 24)
	float_text(prof.global_position + Vector3(0, 5.6, 0), "Ha ha haa!", Color("d9ccff"), 80, 1.2)
	sfx("summon")
	prof.visible = false
	await wait(0.6)
	sfx("whoosh")
	cam(Vector3(0, 7.0, 18.0), Vector3(0, 0.8, 5.5), 0.6, 50)
	await wait(0.6)
	var wave_from := Vector3(0, 0.12, -22.0)
	ring_wave(wave_from, 50.0, 2.6, Color("c9b6ff"))
	var wakers: Array[SnowmanModel] = []
	for w in WAKERS:
		var pos: Vector3 = w[0]
		var s := snowman({"hat": "kova", "hat_color": w[1], "scarf_color": [Color("3a8dde"), Color("e84a4a"), Color("ffc93c")].pick_random()},
			pos, yaw_to(pos, P_PAMUK))
		s.visible = false
		wakers.append(s)
		# Dalga onlara ulaşınca karın içinden çıkarlar
		var t := maxf(pos.distance_to(wave_from) / 19.0 - 0.3, 0.0)
		later(t, func():
			rise(s)
			s.hop = 0.35
			Sfx.play("splat", 0.15, -4.0))
	sfx("summon")
	for k in [ece, can, me]:
		later(0.9, func(): face(k, Vector3(0, 0, 0), 0.3))
	await wait(2.6)
	await say("can", "Eyvah! Kardan adamlar canlandı! Kaçııın!", {"shake": true})
	quiet()
	walk(ece, ece, Vector3(-13.5, 0, 10.5), 7.5, false)
	walk(can, can, Vector3(13.5, 0, 11.5), 7.5, false)
	later(2.4, func():
		ece.visible = false
		can.visible = false)
	await wait(1.1)

	# --- 6) Pamuk canlanır! (sevgiyle yapıldığı için büyü ona işlemez)
	for s in wakers:
		s.hop = 0.0
	cam(Vector3(0.75, 2.05, 11.4), Vector3(0.45, 1.35, 7.25), 1.1, 38)
	face(me, Vector3(-0.2, 0, 8.7), 0.4)
	await wait(1.2)
	pamuk.set_process(true)
	pamuk.wobble = 1.0
	sfx("magic")
	for i in 5:
		later(i * 0.25, func(): sparkle(P_PAMUK + Vector3(randf_range(-0.6, 0.6), randf_range(0.6, 2.0), randf_range(-0.2, 0.6)),
			[Color("ffd27a"), Color("ff9ed2"), Color("bfffe8")][i % 3], 6))
	mood(false, 2.4)
	await wait(1.3)
	pamuk.wobble = 0.0
	pamuk.hop = 1.0
	float_text(P_PAMUK + Vector3(0, 2.4, 0), "!", Color("ffe27a"), 90, 0.8)
	sfx("powerup")
	await wait(0.85)
	pamuk.hop = 0.0
	face(pamuk, Vector3(1.6, 0, 10.0), 0.3)
	music("music_game")
	await say("pamuk", "Hop! Merhaba! Ben *PAMUK*!")
	await say("pamuk", "Beni sevgiyle yaptınız, o yüzden Profesör'ün büyüsü bana işlemedi!")
	me.cheer = 1.0
	await say("sen", "Yaşasın! Hadi Pamuk, okulumuzu kurtaralım!")
	me.cheer = 0.0
	await say("pamuk", "Kardan adamları kartopuyla erit! Zil çalınca kapının buzu kırılır.")
	await say("pamuk", "İçinde minik beni gördüğün baloncuğu yakala, hemen yardıma koşarım!")
	quiet()

	# --- 7) Pamuk saklanır, kardan adamlar yerlerine dağılır, teneffüs başlar
	pamuk.hop = 1.0
	float_text(P_PAMUK + Vector3(0, 2.3, 0), "Görüşürüz!", Color("bfffe8"), 50, 0.9)
	await wait(0.5)
	poof(P_PAMUK + Vector3(0, 0.8, 0), Color("bfffe8"), 1.6)
	sfx("summon")
	pamuk.visible = false
	for s in wakers:
		if is_instance_valid(s) and s.visible:
			poof(s.global_position + Vector3(0, 0.6, 0), Color.WHITE, 1.0)
			s.visible = false
	await wait(0.4)

# ================================================================== OKULA İLK GİRİŞ: "Biraz önce..."
## Oyuncu okula ilk kez girince oynar. Önce sepya renkli bir geri dönüş: Buz Profesörü
## holde çay içen Müdür Bey'i, sonra 1-A'da ders anlatan Ayşe Öğretmen'i dondurur.
## Sonra bugüne dönülür: holde buz kesmiş Müdür Bey oyuncuya "Mmmf!" der.

const ALI_CFG := {"coat_color": Color("ff8a3d"), "hat_color": Color("3a8dde"), "scarf_color": Color("4cc37a"),
	"mitten_color": Color("4cc37a"), "hair_color": Color("1d1d26"), "hat_type": "bere"}
const UYKUCU_CFG := {"coat_color": Color("b06ae0"), "hat_color": Color("ffc93c"), "scarf_color": Color("e84a4a"),
	"mitten_color": Color("e84a4a"), "hair_color": Color("8a5a3c"), "hat_type": "kulakli"}
const OGRENCI_CFGS := [
	{"coat_color": Color("4cc37a"), "hat_color": Color("ff6fae"), "scarf_color": Color.WHITE, "mitten_color": Color("ff6fae"), "hair_color": Color("3b2416"), "hat_type": "tavsan"},
	{"coat_color": Color("ffc93c"), "hat_color": Color("e84a4a"), "scarf_color": Color("3a8dde"), "mitten_color": Color("3a8dde"), "hair_color": Color("6b3e26"), "hat_type": "bere"},
]


func okul() -> void:
	var sc := game.school
	var pl := game.player
	var me := pl.model
	var mudur := sc.principal
	var ogretmen := sc.teacher

	# --- Geri dönüş: okul donmadan önceki haline döner, oyuncu henüz burada değil
	ui.set_black(1.0)
	game.clear_fade()
	sc.story_past(true)
	pl.visible = false
	ui.bars(true, 0.01)
	ui.flashback(true, 0.01)
	Sfx.play_music("music_menu")
	cam(Vector3(1.7, 2.5, 11.6), Vector3(5.0, 1.45, 6.6), 0.0, 40)
	game.cam_rig.cine_w = 1.0
	ui.fade(0.0, 1.0)
	caption("Biraz önce...", "Okulun içinde", 2.2)
	await wait(2.8)

	# --- 1) Holde Müdür Bey çayını yudumluyor
	prop(mudur.model, "sip", 1.0, 0.5)
	sfx("slurp")
	await wait(0.9)
	prop(mudur.model, "sip", 0.35, 0.4)
	await say("mudur", "Hüüüp! Oh be... Kar Şenliği sabahı, tavşan kanı bir çay!")
	# Buz Profesörü koridordan çıkıverir
	var prof := snowman(PROF_CFG, Vector3(3.1, 0, 4.1), yaw_to(Vector3(3.1, 0, 4.1), mudur.global_position), 1.7)
	prof.held_ball.material_override = B.mat(Color("8fe8ff"), 0.2, {"emit": 2.2})
	poof(prof.global_position + Vector3(0, 1.4, 0), Color("cfc4ff"), 2.2)
	sparkle(prof.global_position + Vector3(0, 2.0, 0), Color("9fe8ff"), 16)
	prof.scale = Vector3.ONE * 0.2
	prop(prof, "scale", Vector3.ONE * 1.7, 0.45, Tween.TRANS_BACK, Tween.EASE_OUT)
	sfx("villain")
	music("music_villain")
	cam(Vector3(1.2, 3.0, 12.4), Vector3(4.0, 1.7, 5.4), 0.7, 50)
	face(mudur.model, prof.global_position, 0.3)
	await wait(0.9)
	await say("profesor", "Günaydın Müdür Bey!")
	await say("mudur", "Siz de kimsiniz? Veli toplantısı Cuma günü!")
	await say("profesor", "Çayınız soğumasın... Size *BUZLU ÇAY* yapayım! Ha ha haa!")
	quiet()
	# Zap! Müdür Bey çayını yudumlarken buz kesilir
	prof.arms_up = 1.0
	prop(mudur.model, "sip", 1.0, 0.25)
	await wait(0.5)
	sfx("spell")
	beam(prof.held_ball.global_position, mudur.global_position + Vector3(0, 1.6, 0), Color("7fe0ff"), 0.9, 0.18)
	await wait(0.35)
	mudur.freeze(not skipping)
	sc.story_freeze_hall(1.4)
	sfx("freeze")
	sparkle(mudur.global_position + Vector3(0, 1.4, 0), Color("bff3ff"), 20)
	shake(0.25)
	await wait(1.0)
	prof.arms_up = 0.0
	sfx("mmf")
	float_text(mudur.global_position + Vector3(0, 3.0, 0), "Mmmf!", Color("cfefff"), 56, 1.0)
	await wait(1.2)

	# --- 2) 1-A sınıfı: Ayşe Öğretmen ders anlatıyor
	prof.visible = false
	sfx("whoosh")
	flash(Color("fff3d6"), 0.6, 0.35)
	cam(Vector3(-5.6, 3.8, -3.8), Vector3(-5.0, 1.4, -13.5), 0.0, 50)
	var ali := kid(ALI_CFG, Vector3(-4.3, 0, -10.3), 0.0)
	var uykucu := kid(UYKUCU_CFG, Vector3(-8.7, 0, -10.3), 0.0)
	var o1 := kid(OGRENCI_CFGS[0], Vector3(-8.7, 0, -7.7), 0.0)
	var o2 := kid(OGRENCI_CFGS[1], Vector3(-2.0, 0, -7.7), 0.0)
	var kids: Array[KidModel] = [ali, uykucu, o1, o2]
	for k in kids:
		k.crouch = 1.0
		k.show_ball = false
	ogretmen.model.rotation.y = yaw_to(ogretmen.global_position, Vector3(-4.2, 0, -15.8))
	prop(ogretmen.model, "reach", 1.0, 0.3)
	sfx("chalk")
	# Uykucu öğrenci hiçbir şeyi duymuyor: Zzz...
	for i in 4:
		later(0.4 + i * 2.6, func():
			if is_instance_valid(uykucu) and uykucu.crouch > 0.5:
				float_text(uykucu.global_position + Vector3(0, 1.9, 0), "Zzz...", Color("d9e4ff"), 40, 1.6)
				Sfx.play("snore", 0.05, -6.0))
	await wait(1.1)
	prop(ogretmen.model, "reach", 0.0, 0.3)
	face(ogretmen.model, Vector3(-5.5, 0, -8.0), 0.3)
	cam(Vector3(-5.2, 2.6, -8.6), Vector3(-4.6, 1.9, -15.0), 0.6, 50)
	await wait(0.5)
	await say("ogretmen", "Çocuklar! Kışın en güzel yanı nedir? Kim söyleyecek?")
	# Ali parmak kaldırır (tahtanın önünden, çocukların yüzü görünür)
	cam(Vector3(-3.4, 2.1, -13.2), Vector3(-5.0, 1.15, -9.4), 0.0, 50)
	ali.raise = 1.0
	await say("ali", "Öğretmenim! Öğretmenim! Ben! Ben! *KARTOPU!*")
	quiet()
	# Profesör kapıdan dalar
	prof.global_position = Vector3(-6.5, 0, -2.2)
	prof.rotation.y = PI * 0.0
	prof.visible = true
	poof(prof.global_position + Vector3(0, 1.2, 0), Color("cfc4ff"), 1.8)
	sfx("door")
	ali.raise = 0.0
	cam(Vector3(-5.0, 2.7, -13.4), Vector3(-6.5, 1.7, -4.0), 0.4, 54)
	walk(prof, prof, Vector3(-6.5, 0, -6.6), 3.2, false)
	await wait(1.2)
	for k in kids:
		face(k, Vector3(-6.5, 0, -6.6), 0.25)
	cam(Vector3(-4.0, 2.7, -12.8), Vector3(-6.5, 2.0, -6.6), 0.5, 52)
	await wait(0.5)
	await say("profesor", "Yanlış! Kışın en güzel yanı... *HİÇ BİTMEMESİ!* Ha ha haa!")
	# Ayşe Öğretmen hiç korkmaz: kızar!
	cam(Vector3(-4.8, 2.1, -9.4), Vector3(-2.9, 1.75, -14.0), 0.4, 40)
	face(ogretmen.model, prof.global_position, 0.2)
	ogretmen.model.raise = 1.0
	await wait(0.35)
	await say("ogretmen", "Parmak kaldırmadan söz alınmaz!", {"shake": true})
	quiet()
	# Koca Profesör utanır, iki kolunu birden kaldırır; çocuklar kıkırdar
	cam(Vector3(-4.0, 2.7, -12.8), Vector3(-6.5, 2.0, -6.6), 0.35, 52)
	await wait(0.4)
	prof.arms_up = 0.75
	float_text(prof.global_position + Vector3(0, 4.0, 0), "...", Color("e6e0ff"), 70, 1.0)
	await wait(1.0)
	sfx("giggle")
	for k in [ali, o1, o2]:
		k.cheer = 0.6
	float_text(ali.global_position + Vector3(0, 1.9, 0), "Hihihi!", Color("fff3a0"), 44, 1.2)
	float_text(o2.global_position + Vector3(0, 1.9, 0), "Kıkıkı!", Color("fff3a0"), 44, 1.2)
	await wait(1.3)
	for k in [ali, o1, o2]:
		k.cheer = 0.0
	cam(Vector3(-4.8, 2.1, -9.4), Vector3(-2.9, 1.75, -14.0), 0.35, 40)
	ogretmen.model.raise = 0.0
	await wait(0.3)
	await say("ogretmen", "Hah şöyle! Evet, buyurun?")
	cam(Vector3(-5.0, 3.2, -12.2), Vector3(-6.5, 2.7, -6.6), 0.3, 46)
	await wait(0.2)
	await say("profesor", "*BUZ SINAVI!*", {"shake": true, "hold": 0.9})
	quiet()
	# Zap! Öğretmen parmağı havadayken donar, sınıf buz tutar, çocuklar kaçar
	cam(Vector3(-0.6, 3.8, -5.5), Vector3(-4.0, 1.8, -10.8), 0.4, 56)
	ogretmen.model.raise = 1.0
	prof.arms_up = 1.0
	await wait(0.45)
	sfx("spell")
	beam(prof.held_ball.global_position, ogretmen.global_position + Vector3(0, 1.6, 0), Color("7fe0ff"), 0.9, 0.18)
	await wait(0.35)
	ogretmen.freeze(not skipping)
	sc.story_freeze_room("1a", 1.6)
	sfx("freeze")
	sfx("thunder", 0.05, -6.0)
	shake(0.4)
	sparkle(ogretmen.global_position + Vector3(0, 1.4, 0), Color("bff3ff"), 20)
	await wait(0.4)
	sfx("whoosh")
	float_text(ali.global_position + Vector3(0, 2.0, 0), "Kaçııın!", Color("ffd6a0"), 54, 1.2)
	for k in [ali, o1, o2]:
		k.crouch = 0.0
		var side := -5.9 if k.global_position.x > -6.5 else -7.1
		walk_path(k, k, [Vector3(side, 0, k.global_position.z), Vector3(-6.5, 0, -2.2), Vector3(-1.0, 0, -0.5)], 7.0)
	await wait(0.9)
	# Uykucu en son uyanır!
	uykucu.crouch = 0.0
	float_text(uykucu.global_position + Vector3(0, 2.0, 0), "Ha? Teneffüs mü?", Color("ffffff"), 44, 1.3)
	await wait(1.2)
	walk_path(uykucu, uykucu, [Vector3(-7.1, 0, -10.3), Vector3(-6.5, 0, -2.2), Vector3(-1.0, 0, -0.5)], 8.0)
	await wait(0.8)
	prof.arms_up = 0.0
	# Profesör tahtaya kendi "dersini" yazar
	cam(Vector3(-6.6, 2.6, -9.6), Vector3(-6.6, 2.3, -15.8), 0.6, 50)
	await wait(0.6)
	sfx("chalk")
	sparkle(Vector3(-7.0, 2.3, -15.4), Color.WHITE, 14)
	sc.board_label.text = SchoolInterior.BOARD_PROF
	await wait(0.5)
	sfx("chalk")
	float_text(Vector3(-6.5, 3.6, -15.0), "Ha ha haa!", Color("d9ccff"), 70, 1.2)
	await wait(1.6)
	for k in kids:
		k.visible = false
	poof(prof.global_position + Vector3(0, 1.6, 0), Color("cfc4ff"), 2.4)
	prof.visible = false

	# --- 3) Bugün: oyuncu holde, buz kesmiş Müdür Bey'i bulur
	sfx("whoosh")
	flash(Color.WHITE, 0.85, 0.5)
	ui.flashback(false, 0.3)
	sc.story_past(false)
	music("music_school")
	pl.visible = true
	pl.global_position = Vector3(2.2, 0, 8.4)
	me.rotation.y = yaw_to(pl.global_position, Vector3(4.6, 0, 7.6))
	cam(Vector3(3.3, 2.3, 13.3), Vector3(3.9, 1.5, 6.9), 0.0, 42)
	await wait(0.9)
	await say("sen", "Müdür Bey?! Siz donmuşsunuz!")
	sfx("mmf")
	for i in 4:
		later(i * 0.35, func(): mudur.model.look_side(-1.0 if i % 2 == 0 else 1.0))
	later(1.5, func(): mudur.model.look_side(0.0))
	await say("mudur_buz", "Mmmf! Mmf mmmf mmmf!")
	await say("", "(Tercümesi: Çayım buz kesti! Kurtar beni evladım!)")
	me.cheer = 1.0
	await say("sen", "Merak etmeyin! Sınıfları kurtarıp Profesör'ü yakalayacağım!")
	me.cheer = 0.0
	quiet()
	await wait(0.3)

# ================================================================== SPOR SALONU: SON DERS
## Beş sınıf kurtarılınca spor salonu açılır. İçeri girince Profesör'ü ısınma hareketi
## yaparken buluruz (zıplarken kafası uçar!). Neden okulu dondurduğunu söyler: baharda
## erimekten korkuyor. Pamuk yardıma gelir, düdük çalar: SINAV ZAMANI!


## Profesör'ün oyuncusu (zıplama, kol açma, kafa uçurma bu modelle yapılır)
func _prof(pos: Vector3, yaw: float, scl := 2.3) -> SnowmanModel:
	var p := snowman(PROF_CFG, pos, yaw, scl)
	p.held_ball.material_override = B.mat(Color("8fe8ff"), 0.2, {"emit": 2.2})
	return p


## Sahnede gerçek Pamuk (KARDAN DOST) varsa sessizce gider: hikâyedeki Pamuk onun yerine konuşur
func _hide_allies() -> void:
	for a in game.allies.duplicate():
		if is_instance_valid(a):
			a.queue_free()
	game.allies.clear()


func spor() -> void:
	var sc := game.school
	var pl := game.player
	var me := pl.model
	var center := sc.gym_center()
	_hide_allies()
	var spot := center + Vector3(0, 0, -1.2)
	var prof := _prof(spot, PI)
	var sen_pos := Vector3(-15.0, 0, 0.6)
	pl.global_position = sen_pos
	me.rotation.y = yaw_to(sen_pos, spot)
	# Isınma hareketleri: kollar açılıp kapanır, zıplar (bir-iki, bir-iki!)
	var exercising := [true]
	prof.hop = 0.7
	for i in 24:
		later(i * 0.42, func():
			if exercising[0] and is_instance_valid(prof):
				prof.arms_up = 1.0 if i % 2 == 0 else 0.0)
	cam(Vector3(-18.6, 3.4, 7.2), spot + Vector3(0, 2.1, 0), 0.0, 48)
	cine(true, 0.9)
	ui.bars(true, 0.6)
	music("music_villain")
	sfx("whistle")
	await wait(1.2)
	await say("profesor", "Bir-iki! Bir-iki! Sınavdan önce ısınma hareketleri! Bir-iki!")
	quiet()
	# Zıplarken kafası uçar!
	cam(Vector3(-19.4, 4.4, 4.6), spot + Vector3(0, 3.6, 0), 0.4, 50)
	await wait(0.5)
	var head := prof.head
	var y0 := head.position.y
	sfx("boss_jump")
	prop(head, "position:y", y0 + 1.5, 0.35, Tween.TRANS_QUAD, Tween.EASE_OUT)
	prop(head, "rotation:y", head.rotation.y + TAU, 0.9)
	exercising[0] = false
	prof.hop = 0.0
	prof.arms_up = 1.0
	await wait(0.4)
	float_text(spot + Vector3(0, 6.6, 0), "Ay, kafam!", Color("e6e0ff"), 66, 1.2)
	prop(head, "position:y", y0, 0.45, Tween.TRANS_BOUNCE, Tween.EASE_OUT)
	await wait(0.55)
	sfx("pack")
	prof.arms_up = 0.0
	shake(0.15)
	await wait(0.6)
	float_text(spot + Vector3(0, 6.2, 0), "Ehem... kimse görmedi.", Color("e6e0ff"), 50, 1.4)
	await wait(1.3)
	# Oyuncu konuşur
	cam(Vector3(-17.8, 3.6, 8.6), Vector3(-18.0, 1.8, 0.0), 0.6, 52)
	await wait(0.4)
	await say("sen", "Buz Profesörü! Bütün sınıfları kurtardım. Okulumuzu geri ver!")
	face(prof, pl.global_position, 0.4)
	await wait(0.4)
	await say("profesor", "Demek sınıflarımı eriten sensin! Ama asıl sınav şimdi başlıyor!")
	await say("sen", "Okulumuzu neden donduruyorsun ki?")
	cam(Vector3(-16.4, 4.0, 3.6), spot + Vector3(0, 3.3, 0), 0.5, 48)
	await wait(0.3)
	sfx("sniff")
	await say("profesor", "Çünkü... bahar gelirse ben ERİRİM! O yüzden kış hiç bitmemeli!", {"shake": true})
	quiet()
	# Pamuk yardıma gelir
	var pp := sen_pos + Vector3(0.4, 0, 1.8)
	var pamuk := snowman(PAMUK_CFG, pp, yaw_to(pp, spot), 0.85)
	poof(pp + Vector3(0, 0.8, 0), Color("bfffe8"), 1.6)
	sfx("summon")
	pamuk.hop = 1.0
	later(0.8, func(): pamuk.hop = 0.0)
	cam(Vector3(-16.6, 2.4, 6.6), Vector3(-15.0, 1.1, 1.4), 0.5, 46)
	await wait(0.9)
	await say("pamuk", "Hop! Ben de geldim! Birlikte yeneriz!")
	me.cheer = 1.0
	await wait(0.6)
	me.cheer = 0.0
	# Düdük: SINAV ZAMANI!
	cam(Vector3(-17.8, 3.8, 8.8), Vector3(-18.4, 2.0, 0.0), 0.5, 54)
	await wait(0.3)
	sfx("whistle")
	prof.arms_up = 1.0
	await say("profesor", "Düüüt! *SINAV ZAMANI!*", {"shake": true, "hold": 1.0})
	quiet()
	# Gerçek Pamuk (KARDAN DOST) kapışmada yanında olur
	pamuk.visible = false
	var ally := Ally.new().setup(game, pp)
	ally.life = 40.0
	game.allies.append(ally)
	game.add_child(ally)
	prof.visible = false
	poof(spot + Vector3(0, 2.0, 0), Color("cfc4ff"), 3.0)
	await wait(0.3)


# ================================================================== SPOR SALONU: PROFESÖR YENİLDİ
## Profesör dağılır, sonra sersem sersem toparlanır (kafası ters takılı!). Neden üzgün olduğunu
## anlatır; oyuncu kantindeki kocaman dondurucuyu önerir. Profesör çok sevinir ve okulu geri
## verir... ama giderken "Bir dahaki zilde RÖVANŞ!" diye bağırır.

func spor_son() -> void:
	var sc := game.school
	var pl := game.player
	var me := pl.model
	var center := sc.gym_center()
	_hide_allies()
	var spot := center + Vector3(0, 0, -1.2)
	var sen_pos := spot + Vector3(3.4, 0, 1.4)
	pl.global_position = sen_pos
	me.rotation.y = yaw_to(sen_pos, spot)
	cam(Vector3(-18.0, 4.2, 7.4), spot + Vector3(0, 1.4, 0), 0.0, 50)
	cine(true, 0.8)
	ui.bars(true, 0.6)
	Sfx.stop_music()
	await wait(1.4)
	# Parçalar birleşir: Profesör sersem, kafası ters!
	# Gövde kameraya dönük, kafası ise arkaya bakıyor (ters takılmış!)
	var prof := _prof(spot, PI, 2.0)
	prof.low.scale = Vector3(1.15, 0.8, 1.15)
	prof.head.rotation.y = PI
	poof(spot + Vector3(0, 1.5, 0), Color.WHITE, 2.6)
	sfx("pack")
	var stars := Node3D.new()
	prof.head.add_child(stars)
	actors.append(stars)
	stars.position = Vector3(0, 0.55, 0)
	for i in 3:
		var a := i * TAU / 3.0
		B.add(stars, Pickup.star_mesh(), B.mat(Color("ffe27a"), 0.3, {"emit": 1.0}), Vector3(cos(a) * 0.35, 0, sin(a) * 0.35), Vector3.ZERO, Vector3.ONE * 0.45, false)
	prop(stars, "rotation:y", TAU * 6.0, 14.0, Tween.TRANS_LINEAR)
	prof.wobble = 0.6
	cam(Vector3(-18.6, 3.0, 5.6), spot + Vector3(0, 2.3, 0), 0.6, 46)
	await wait(1.0)
	await say("profesor", "Ahh... başım dönüyor... Neden herkes ters duruyor?")
	quiet()
	# Çıt! Kafasını düzeltir
	sfx("click")
	sfx("pack")
	prop(prof.head, "rotation:y", 0.0, 0.25, Tween.TRANS_BACK, Tween.EASE_OUT)
	float_text(spot + Vector3(0, 5.2, 0), "Çıt!", Color.WHITE, 60, 0.8)
	await wait(0.9)
	stars.visible = false
	prof.wobble = 0.0
	sfx("sniff")
	float_text(spot + Vector3(0, 5.0, 0), "Hıçk!", Color("bfe6ff"), 52, 1.0)
	await say("profesor", "Kaybettim... Ama ben sadece baharda erimek istemedim! Hüüü hüüü!")
	# Gözyaşları buz tanesi olup yere düşer
	for i in 4:
		later(i * 0.3, func(): sparkle(spot + Vector3(randf_range(-0.4, 0.4), 3.4, 0.5), Color("bfe6ff"), 3))
	cam(Vector3(-16.2, 2.6, 6.4), Vector3(-17.6, 1.5, -0.6), 0.6, 50)
	face(me, spot, 0.3)
	await wait(0.5)
	await say("sen", "Üzülme Profesör! Kantindeki dondurucu kocaman. Baharı orada serin serin geçirirsin!")
	# Pamuk da çıkagelir
	var pp := sen_pos + Vector3(-0.6, 0, 1.6)
	var pamuk := snowman(PAMUK_CFG, pp, yaw_to(pp, spot), 0.85)
	poof(pp + Vector3(0, 0.8, 0), Color("bfffe8"), 1.4)
	sfx("summon")
	await wait(0.4)
	await say("pamuk", "Ben de seninle kalırım! Dondurucuda kartopu oynarız!")
	quiet()
	# Profesör'ün yüzü aydınlanır
	cam(Vector3(-18.6, 3.0, 5.6), spot + Vector3(0, 2.4, 0), 0.5, 46)
	prof.low.scale = Vector3.ONE
	prof.hop = 0.6
	float_text(spot + Vector3(0, 5.4, 0), "!", Color("ffe27a"), 100, 0.8)
	sfx("powerup")
	await wait(0.6)
	prof.hop = 0.0
	await say("profesor", "Dondurucu mu?! Kocaman bir dondurucu! Bunu hiç düşünmemiştim!")
	await say("profesor", "Peki! Okulunuzu geri veriyorum!")
	quiet()
	# Şıp! Bütün okul erir
	prof.arms_up = 1.0
	cam(Vector3(-17.0, 6.0, 10.5), spot + Vector3(0, 0.8, 0), 0.6, 58)
	await wait(0.5)
	sfx("magic")
	sfx("win")
	flash(Color("fff3c4"), 0.7, 0.6)
	ring_wave(spot + Vector3(0, 0.12, 0), 36.0, 2.2, Color("ffd27a"))
	sc.story_give_back()
	game.fx.confetti(spot + Vector3(0, 3.0, 0), 140)
	me.cheer = 1.0
	pamuk.hop = 1.0
	await wait(2.0)
	me.cheer = 0.0
	pamuk.hop = 0.0
	prof.arms_up = 0.0
	# ...ama giderken
	cam(Vector3(-18.6, 3.0, 5.6), spot + Vector3(0, 2.4, 0), 0.5, 46)
	await wait(0.4)
	await say("profesor", "Ama bir dahaki zilde... *RÖVANŞ!* Ha ha haa!", {"shake": true})
	quiet()
	sfx("whistle")
	poof(spot + Vector3(0, 2.0, 0), Color("cfc4ff"), 3.0)
	sparkle(spot + Vector3(0, 2.5, 0), Color("9fe8ff"), 20)
	prof.visible = false
	await wait(0.8)
	cam(Vector3(-16.4, 2.4, 6.8), Vector3(-17.0, 1.2, 1.0), 0.5, 46)
	face(me, Vector3(-16.0, 0, 6.0), 0.3)
	face(pamuk, Vector3(-16.0, 0, 6.0), 0.3)
	await wait(0.5)
	await say("pamuk", "Bu Profesör hiç değişmeyecek!")
	me.cheer = 1.0
	await say("sen", "Gelsin bakalım! Kartoplarım hazır!")
	me.cheer = 0.0
	quiet()
	pamuk.visible = false
	poof(pp + Vector3(0, 0.8, 0), Color("bfffe8"), 1.2)
	await wait(0.3)

# ================================================================== KAR KRALI GELİYOR!
## 5. teneffüste Kar Kralı ilk kez sahaya çıkarken oynar (oyuncu bahçenin neresindeyse orada).
## Yer sallanır, iki kraliyet habercisi boru çalar, kırmızı halı serilir. Haberci kralın
## uzuuun unvan listesini okur (kâğıt oyuncunun ayaklarının dibine kadar yuvarlanır!),
## Kral "KISA KES!" diye bağırır. Sonra karın içinden yükselir, bahçedeki bütün
## kartopları ister; oyuncu vermez. "SALDIRIN!" Haberciler korkup kaçar.

const KRAL_CFG := {"hat": "tac", "cape": true, "scarf_color": Color("8e2de2"), "body_color": Color("f2f6ff")}
const HABERCI_CFG := {"angry": false, "hat": "silindir", "hat_color": Color("c0392b"), "scarf_color": Color("ffcf3f")}


## Kraliyet habercisi: tek gözlüklü minik kardan adam, elinde altın boru
func _herald(pos: Vector3, look: Vector3) -> SnowmanModel:
	var h := snowman(HABERCI_CFG, pos, yaw_to(pos, look), 0.75)
	h.held_ball.scale = Vector3.ZERO
	var gold := B.mat(Color("ffcf3f"), 0.25, {"metal": 0.7, "emit": 0.15})
	B.add(h.arm_r, B.cyl_mesh(0.15, 0.03, 0.6, 12), gold, Vector3(0.86, 0.25, 0), Vector3(0, 0, -90))
	B.add(h.head, B.torus_mesh(0.07, 0.09, 16, 4), gold, Vector3(0.11, 0.08, -0.3), Vector3(90, 0, 0))
	return h


## Yerde, a noktasından dir yönünde uzanan şerit (halı, kâğıt); kökü döndürülerek uzatılır
func _strip(a: Vector3, dir: Vector3, width: float, color: Color, edge := Color(0, 0, 0, 0)) -> Node3D:
	var n := Node3D.new()
	game.add_child(n)
	actors.append(n)
	n.global_position = a
	n.basis = Basis.looking_at(-dir, Vector3.UP)
	B.add(n, B.box_mesh(Vector3(width, 0.03, 1.0)), B.mat(color, 0.9), Vector3(0, 0, 0.5), Vector3.ZERO, Vector3.ONE, false)
	if edge.a > 0.0:
		for sx in [-1.0, 1.0]:
			B.add(n, B.box_mesh(Vector3(0.1, 0.04, 1.0)), B.mat(edge, 0.4, {"metal": 0.5}), Vector3(sx * width * 0.5, 0.005, 0.5), Vector3.ZERO, Vector3.ONE, false)
	n.scale = Vector3(1, 1, 0.02)
	return n


func kar_krali() -> void:
	var pl := game.player
	var me := pl.model
	var k := game.story_spot
	var p := pl.global_position
	p.y = 0.0
	var u := p - k
	u.y = 0.0
	u = u.normalized()
	var dist := k.distance_to(p)
	# Kamera bahçenin açık tarafında (güneyde ya da ortaya doğru) dursun
	var side := Vector3(-u.z, 0, u.x)
	if absf(side.z) > 0.3:
		side = side if side.z > 0.0 else -side
	elif (k + side * 8.0).length() > (k - side * 8.0).length():
		side = -side
	var up := Vector3.UP
	var mid := (k + p) * 0.5
	me.rotation.y = yaw_to(p, k)
	# Bahçedeki herkes donup bakakalır
	for e in game.enemies:
		if is_instance_valid(e) and (e as Enemy).model != null:
			(e as Enemy).model.rotation.y = yaw_to(e.global_position, k)

	# --- 1) Yer sallanır, müzik kesilir
	Sfx.stop_music()
	cam(mid + side * 8.5 + up * 4.4, mid + up * 1.2, 0.0, 52)
	cine(true, 0.9)
	ui.bars(true, 0.6)
	sfx("boss_slam")
	shake(0.6)
	await wait(0.6)
	float_text(p + up * 2.4, "?!", Color("fff3a0"), 70, 1.0)
	await wait(0.8)

	# --- 2) Haberciler çıkar, boru çalar, kırmızı halı serilir
	var h1 := _herald(k + side * 1.7 + u * 1.2, p)
	var h2 := _herald(k - side * 1.7 + u * 1.2, p)
	h1.visible = false
	h2.visible = false
	rise(h1)
	rise(h2)
	await wait(0.7)
	cam(k + u * 5.6 + side * 2.2 + up * 2.4, k + u * 1.2 + up * 0.9, 0.6, 48)
	await wait(0.4)
	h1.arms_up = 1.0
	h2.arms_up = 1.0
	sfx("boss_horn")
	await wait(1.1)
	h1.arms_up = 0.0
	h2.arms_up = 0.0
	var carpet := _strip(k + u * 0.6 + up * 0.075, u, 1.5, Color("c0392b"), Color("ffcf3f"))
	sfx("whoosh")
	cam(mid + side * 5.5 + up * 3.0, mid + up * 0.3, 0.5, 54)
	prop(carpet, "scale:z", maxf(dist - 2.4, 2.0), 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	await wait(1.2)
	cam(k + u * 5.6 + side * 2.2 + up * 2.4, k + u * 1.2 + up * 0.9, 0.5, 48)
	await wait(0.3)
	await say("haberci", "Dikkaaat! Herkes yerini alsın! Kral Hazretleri geliyor!")

	# --- 3) Uzuuun unvan listesi: kâğıt oyuncunun ayaklarına kadar yuvarlanır
	var start := h1.global_position + u * 0.5 + up * 0.1
	var scroll := _strip(start, u, 0.8, Color("efd08c"), Color("9a6a3c"))
	var roll := B.add(game, B.cyl_mesh(0.13, 0.13, 0.88, 12), B.mat(Color("e8c47a"), 0.8), start + up * 0.13)
	roll.basis = Basis.looking_at(-u, Vector3.UP) * Basis(Vector3.FORWARD, PI * 0.5)
	actors.append(roll)
	var length := dist + 3.5
	sfx("slide")
	prop(scroll, "scale:z", length, 2.6, Tween.TRANS_LINEAR)
	prop(roll, "global_position", start + u * length + up * 0.13, 2.6, Tween.TRANS_LINEAR)
	cam(mid + side * 5.0 + up * 2.6 - u * 1.5, mid + up * 0.3 - u * 1.0, 0.0, 52)
	cam(mid + side * 5.0 + up * 2.6 + u * 3.5, p + up * 0.4 + u * 1.5, 2.6, 52)
	await say("haberci", "Kar Kralı Birinci! Buzların Efendisi! Kartopların Sahibi! Kızakların Hükümdarı! Havuçların...", {"hold": 0.3})
	# Kral (henüz görünmeden) bağırır
	shake(0.5)
	await say("kral", "KISA KES!", {"shake": true, "hold": 0.8})
	sfx("whoosh")
	prop(scroll, "scale:z", 0.02, 0.35, Tween.TRANS_QUAD, Tween.EASE_IN)
	prop(roll, "global_position", start + up * 0.13, 0.35, Tween.TRANS_QUAD, Tween.EASE_IN)
	cam(k + u * 5.6 + side * 2.2 + up * 2.4, k + u * 1.2 + up * 0.9, 0.3, 48)
	await wait(0.4)
	await say("haberci", "...Kral geldi.", {"hold": 1.0})
	quiet()

	# --- 4) Kar Kralı karın içinden yükselir
	cam(p + u * 2.4 + side * 1.3 + up * 1.8, k + up * 2.6, 0.6, 52)
	await wait(0.6)
	var king := snowman(KRAL_CFG, k, yaw_to(k, p), 2.3)
	king.visible = false
	rise(king, 1.1)
	sfx("boss_slam")
	sfx("boss_jump")
	shake(0.8)
	poof(k + up * 1.0, Color.WHITE, 3.2)
	sparkle(k + up * 4.5, Color("ffe27a"), 16)
	await wait(1.2)
	music("music_villain")
	cam(k + u * 6.2 + side * 1.4 + up * 3.4, k + up * 3.5, 0.5, 42)
	await wait(0.4)
	await say("kral", "Ben KAR KRALI! Buz Profesörü'nün bahçe komutanıyım!")
	await say("kral", "Bu bahçedeki bütün kartoplar artık benim! Hepsini teslim et!")
	cam(p - u * 3.0 + side * 1.1 + up * 1.9, p + up * 1.1, 0.4, 44)
	await wait(0.3)
	await say("sen", "Kartoplarımı kimseye vermem! İstiyorsan gel de al!")
	cam(k + u * 6.2 + side * 1.4 + up * 3.4, k + up * 3.5, 0.35, 42)
	king.arms_up = 1.0
	await wait(0.3)
	await say("kral", "Cüretkâr çocuk! Askerlerim... SALDIRIN!", {"shake": true})
	quiet()
	sfx("boss_slam")
	shake(0.9)
	king.land()

	# --- 5) Haberciler korkup kaçar
	cam(k + u * 8.0 + side * 5.0 + up * 4.2, k + u * 1.5 + up * 1.8, 0.5, 52)
	float_text(h1.global_position + up * 1.9, "Ben sadece haberciyim!", Color("fff3d6"), 48, 1.4)
	float_text(h2.global_position + up * 1.9, "Ben de!", Color("fff3d6"), 48, 1.4)
	walk(h1, h1, h1.global_position - u * 6.0 + side * 3.0, 6.0, false)
	walk(h2, h2, h2.global_position - u * 6.0 - side * 3.0, 6.0, false)
	await wait(1.3)
	poof(h1.global_position + up * 0.6, Color.WHITE, 1.0)
	poof(h2.global_position + up * 0.6, Color.WHITE, 1.0)
	h1.visible = false
	h2.visible = false
	music("music_game")
	await wait(0.3)

# ================================================================== BAHÇEDE DÜELLO (seslendirilmiş)
## 9. teneffüs başlarken yan sınıfın çetesi gelir. Vahşi batı düellosu gibi: rüzgâr uğuldar,
## bir kartopu yuvarlanarak geçer, çete ağır adımlarla yaklaşır, gözler kısılır...
## Bu sahnede karakterler gerçekten konuşur (assets/voice/cete/, tools/gen_voices.py);
## ekranda yazı yoktur. Arkada rüzgâr, uzaktan teneffüs uğultusu ve ıslıklı düello müziği çalar.

const KAAN_CFG := {"coat_color": Color("d93a3a"), "hat_type": "korsan", "hat_color": Color("2b2b38"),
	"scarf_color": Color("f2f2f2"), "mitten_color": Color("2b2b38"), "hair_color": Color("2b1d14"), "angry": true}
const MERT_CFG := {"coat_color": Color("e8553a"), "hat_type": "kulakli", "hat_color": Color("2b2b38"),
	"scarf_color": Color("f2f2f2"), "mitten_color": Color("2b2b38"), "hair_color": Color("6b3e26"), "angry": true}
const OZAN_CFG := {"coat_color": Color("7a3ad9"), "hat_type": "bere", "hat_color": Color("2b2b38"),
	"scarf_color": Color("f2f2f2"), "mitten_color": Color("2b2b38"), "hair_color": Color("c98d4a"),
	"skin_color": Color("f1c09a")}


## Vahşi batıdaki çalı yumağı gibi yuvarlanan kartopu (dal parçalarıyla)
func _tumble(a: Vector3, b: Vector3, dur: float) -> void:
	if skipping:
		return
	var n := Node3D.new()
	game.add_child(n)
	actors.append(n)
	var ball := Node3D.new()
	n.add_child(ball)
	B.add(ball, B.sphere_mesh(0.42, 14), B.mat(Color("f4f8ff"), 0.8, {"rim": 0.4}), Vector3.ZERO)
	for i in 5:
		var d := Vector3(sin(i * 2.1), cos(i * 1.7), sin(i * 0.9 + 1.0)).normalized()
		B.rod(ball, d * 0.2, d * 0.62, 0.025, Color("6b4429"), 5)
	n.global_position = a + Vector3(0, 0.42, 0)
	var tw := _tween()
	tw.tween_property(n, "global_position", b + Vector3(0, 0.42, 0), dur)
	tw.parallel().tween_property(ball, "rotation:x", -a.distance_to(b) / 0.42, dur)
	tw.parallel().tween_property(ball, "position:y", 0.25, dur / 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(n.queue_free)
	sfx("tumble", 0.05, -4.0)


## Ağır ağır yaklaşan çeteye ayak sesi
func _steps(count: int, every: float) -> void:
	for i in count:
		later(i * every, func(): Sfx.play("pack", 0.15, -6.0))


func cete() -> void:
	voice_scene = "cete"
	var pl := game.player
	var me := pl.model
	var p := pl.global_position
	p.y = 0.0
	var to_c := -p
	to_c.y = 0.0
	var d := to_c.normalized() if to_c.length() > 3.0 else Vector3(0, 0, -1)
	var g := game.map.clamp_to_yard(p + d * 8.5, 4.0)
	if g.distance_to(p) < 6.0:
		g = game.map.clamp_to_yard(p - d * 8.5, 4.0)
	var u := p - g
	u.y = 0.0
	u = u.normalized()
	var side := Vector3(-u.z, 0, u.x)
	if absf(side.z) > 0.3:
		side = side if side.z > 0.0 else -side
	elif (g + side * 8.0).length() > (g - side * 8.0).length():
		side = -side
	var up := Vector3.UP
	var mid := (g + p) * 0.5
	me.rotation.y = yaw_to(p, g)
	# Çete uzaktan başlar, ağır ağır yürüyerek gelir
	var kaan := kid(KAAN_CFG, g - u * 6.0, yaw_to(g, p))
	var mert := kid(MERT_CFG, g - u * 6.4 + side * 1.6, yaw_to(g, p))
	var ozan := kid(OZAN_CFG, g - u * 6.4 - side * 1.6, yaw_to(g, p))
	for k in [kaan, mert, ozan]:
		k.show_ball = false
	var k_pos := g
	var m_pos := g + side * 1.6 - u * 0.4
	var o_pos := g - side * 1.6 - u * 0.4

	# --- 1) Rüzgâr, uzak teneffüs uğultusu, ıslıklı düello müziği
	Sfx.stop_music()
	amb("amb_ruzgar", -12.0, 1.5)
	amb("amb_cocuklar", -21.0, 2.0)
	cam(mid + side * 8.0 + up * 2.7, mid + up * 0.9, 0.0, 52)
	cine(true, 1.0)
	ui.bars(true, 0.8)
	await wait(0.8)
	music("music_duel")
	_tumble(mid - side * 10.0, mid + side * 10.0, 3.6)
	walk(kaan, kaan, k_pos, 1.7, false)
	walk(mert, mert, m_pos, 1.7, false)
	walk(ozan, ozan, o_pos, 1.7, false)
	_steps(8, 0.42)
	await wait(3.6)
	# --- 2) Gözler kısılır...
	cam(k_pos + up * 1.55 + u * 1.75, k_pos + up * 1.5, 0.0, 34)
	kaan.squint = 1.0
	sfx("whoosh", 0.05, -8.0)
	await wait(1.3)
	cam(p + up * 1.55 - u * 1.75, p + up * 1.5, 0.0, 34)
	me.squint = 1.0
	sfx("whoosh", 0.05, -8.0)
	await wait(1.3)
	# --- 3) Konuşma
	cam(p + u * 2.0 + side * 1.1 + up * 1.8, g + up * 1.1, 0.0, 46)
	kaan.squint = 0.0
	me.squint = 0.0
	await wait(0.4)
	await speak("kaan", "01_kaan", "Demek bahçenin yeni kahramanı sensin, ha?", kaan)
	var gang_shot_eye := g + u * 5.2 + side * 1.2 + up * 1.7
	cam(gang_shot_eye, g + up * 1.1 - u * 0.2, 0.4, 46)
	mert.cheer = 0.8
	await speak("mert", "02_mert", "Patron! İşte bu! Kar Kralı'nı bile yendi!", mert)
	mert.cheer = 0.0
	face(kaan, p, 0.2)
	await speak("kaan", "03_kaan", "Buz Profesörü bize söz verdi. Okul donarsa ders yok, sınav yok, ödev yok!", kaan)
	cam(o_pos + u * 2.6 + up * 1.5, o_pos + up * 1.35, 0.4, 42)
	face(ozan, o_pos + u * 3.0 + up * 2.0 + side * 2.0, 0.6)
	await speak("ozan", "04_ozan", "Hiç ödev yok... Bütün gün teneffüs...", ozan)
	# --- 4) Pamuk çıkagelir
	var pp := p + side * 1.3 - u * 0.3
	var pamuk := snowman(PAMUK_CFG, pp, yaw_to(pp, g), 0.85)
	poof(pp + up * 0.8, Color("bfffe8"), 1.4)
	sfx("summon")
	cam(p - u * 3.4 + side * 0.6 + up * 1.6, (p + pp) * 0.5 + up * 1.0, 0.0, 46)
	await wait(0.6)
	await speak("pamuk", "05_pamuk", "Ama kış hiç bitmezse bahar gelmez. Yaz tatili de gelmez!", pamuk)
	# --- 5) Sessizlik... rüzgâr, karga, yuvarlanan kartopu geri geçer
	quiet()
	Sfx.stop_music()
	cam(mid + side * 8.0 + up * 2.7, mid + up * 0.9, 0.0, 52)
	amb("amb_ruzgar", -5.0, 0.6)
	await wait(0.7)
	sfx("crow", 0.05, -3.0)
	_tumble(mid + side * 10.0, mid - side * 10.0, 3.0)
	await wait(2.4)
	amb("amb_ruzgar", -13.0, 1.0)
	cam(gang_shot_eye, g + up * 1.1 - u * 0.2, 0.0, 46)
	mert.cheer = 1.0
	await speak("mert", "06_mert", "Ne? Yaz tatili de mi gelmeyecek?", mert)
	mert.cheer = 0.0
	ozan.crouch = 0.5
	await speak("ozan", "07_ozan", "Dondurma da yok mu yani?", ozan)
	# Kaan inatçı: önce çetesine bakar, sonra yine kararlı
	face(kaan, m_pos, 0.25)
	await wait(0.5)
	face(kaan, o_pos, 0.25)
	await wait(0.5)
	face(kaan, p, 0.2)
	cam(k_pos + u * 2.4 + side * 0.4 + up * 1.6, k_pos + up * 1.4, 0.3, 42)
	await wait(0.3)
	await speak("kaan", "08_kaan", "Olsun! Önce kartopu düellosu! Kazanan haklı sayılır!", kaan)
	cam(gang_shot_eye, g + up * 1.1 - u * 0.2, 0.3, 48)
	kaan.raise = 1.0
	await speak("kaan", "09_kaan", "Hadi çocuklar, kar kalelerine!", kaan, {"gap": 0.1})
	kaan.raise = 0.0
	# --- 6) Çete kalelere koşar; Pamuk da saklanır; kartopu savaşı başlar
	ozan.crouch = 0.0
	walk(kaan, kaan, k_pos - u * 7.0, 6.5, false)
	walk(mert, mert, m_pos - u * 6.0 + side * 5.0, 6.5, false)
	walk(ozan, ozan, o_pos - u * 6.0 - side * 5.0, 6.0, false)
	poof(pp + up * 0.8, Color("bfffe8"), 1.2)
	pamuk.visible = false
	cam(mid + side * 9.5 + up * 3.0, mid + up * 0.8 - u * 2.0, 0.6, 52)
	await wait(1.4)
	for k in [kaan, mert, ozan]:
		poof(k.global_position + up * 0.7, Color.WHITE, 1.0)
		k.visible = false
	music("music_game")
	await wait(0.3)
