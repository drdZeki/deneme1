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


## Bir sahneyi baştan sona oynatır
func play(id: String) -> void:
	begin()
	match id:
		"acilis":
			await acilis()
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
