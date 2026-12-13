class_name Cutscene
extends Node
## Hikâye sahnesi oynatıcısı: sahneler bu sınıfın yardımcılarıyla satır satır yazılır
## (bkz. story.gd). Kamera kaydırma, yürüme, konuşma, ses, ışık ve efekt adımları
## "await" ile sırayla oynar.
##
## ATLA'ya basılınca "skipping" açılır: o andan sonra bütün adımlar beklemeden
## hemen biter, sahne kodu bir anda sonuna kadar akar. Böylece sahnenin dünyada
## bıraktığı kalıcı değişiklikler (örn. kapının buzlanması) atlanınca da uygulanır.

var game: Game
var ui: StoryUi
var skipping := false
## Sahne bitince silinen geçici oyuncular (çocuklar, kardan adamlar, ışınlar...)
var actors: Array[Node] = []

var _tweens: Array[Tween] = []
var _advance := false
var _mood_saved := {}
var _dark := false
var _mood_tw: Tween


func setup(g: Game) -> Cutscene:
	game = g
	return self


func _ready() -> void:
	ui = StoryUi.new()
	game.ui.add_child(ui)
	ui.advance.connect(func(): _advance = true)
	ui.skip.connect(request_skip)


func request_skip() -> void:
	if skipping:
		return
	skipping = true
	_advance = true
	for tw in _tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_tweens.clear()

# ================================================================== başla / bitir

## Arayüzü gizler, oyuncuyu durdurur, sinema bantlarını açar.
func begin() -> void:
	game.hud.visible = false
	game.controls.release_all()
	game.controls.visible = false
	Inp.reset()
	game.player.set_physics_process(false)
	game.player.velocity = Vector3.ZERO
	game.player._hvel = Vector3.ZERO
	game.player.model.walk = 0.0
	# Sahne boyunca kimse kimseye saldırmaz: düşmanlar durur, oyuncu vurulmaz
	game.player.invuln = 999.0
	for e in game.enemies:
		if is_instance_valid(e):
			e.set_physics_process(false)
	game.cam_rig.cine_from_game()


## Sahneyi kapatır: geçici oyuncuları siler, ışığı düzeltir, kamerayı oyuna döndürür.
func finish() -> void:
	quiet()
	Sfx.stop_voice()
	Sfx.duck(false)
	Sfx.stop_ambience(0.8)
	var skipped := skipping
	if skipped:
		await ui.fade(1.0, 0.25)
	_clear_actors(not skipped)
	if _dark:
		mood(false, 0.0 if skipped else 1.0)
	var pl := game.player
	pl.model.walk = 0.0
	pl.model.reach = 0.0
	pl.model.cheer = 0.0
	var yaw := pl.model.rotation.y
	pl.facing = Vector3(-sin(yaw), 0, -cos(yaw))
	var rig := game.cam_rig
	if skipped:
		rig.cine_w = 0.0
		ui.bars(false, 0.01)
		await ui.fade(0.0, 0.4)
	else:
		ui.bars(false, 1.0)
		var tw := create_tween()
		tw.tween_property(rig, "cine_w", 0.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw.finished
	pl.set_physics_process(true)
	pl.invuln = 1.2 if not game.enemies.is_empty() else 0.0
	for e in game.enemies:
		if is_instance_valid(e):
			e.set_physics_process(true)
	Inp.reset()
	game.hud.visible = true
	game.controls.visible = true
	game.hud.modulate.a = 0.0
	game.controls.modulate.a = 0.0
	var tw2 := game.create_tween()
	tw2.tween_property(game.hud, "modulate:a", 1.0, 0.4)
	tw2.parallel().tween_property(game.controls, "modulate:a", 1.0, 0.4)
	ui.queue_free()


func _clear_actors(with_fx: bool) -> void:
	for a in actors:
		if not is_instance_valid(a):
			continue
		if with_fx and a is Node3D and (a as Node3D).visible and (a is SnowmanModel or a is KidModel):
			game.fx.poof((a as Node3D).global_position + Vector3(0, 0.6, 0), Color.WHITE, 1.0)
		a.queue_free()
	actors.clear()

# ================================================================== zaman

func _tween() -> Tween:
	var tw := create_tween()
	_tweens.append(tw)
	if _tweens.size() > 24:
		_tweens = _tweens.filter(func(t: Tween): return t != null and t.is_valid())
	return tw


## t saniye bekler (mola sırasında saymaz, atlanınca hemen biter)
func wait(t: float) -> void:
	if skipping:
		return
	var e := 0.0
	while e < t and not skipping:
		await get_tree().process_frame
		if not get_tree().paused:
			e += get_process_delta_time()


## Bir özelliği yumuşakça değiştirir (atlanırken anında)
func prop(obj: Object, property: String, value: Variant, dur := 0.4, trans := Tween.TRANS_SINE, ease := Tween.EASE_IN_OUT) -> void:
	if skipping or dur <= 0.0:
		obj.set_indexed(property, value)
		return
	_tween().tween_property(obj, property, value, dur).set_trans(trans).set_ease(ease)


## Bir işi t saniye sonra yapar (atlanırsa hiç yapmaz)
func later(t: float, cb: Callable) -> void:
	if skipping:
		return
	_tween().tween_callback(cb).set_delay(t)

# ================================================================== konuşma

## Konuşma kutusunda bir satır gösterir. Ekrana dokununca yazı hemen tamamlanır,
## bir daha dokununca sonraki satıra geçilir; kimse dokunmazsa okuma süresi kadar bekler.
## who: pamuk, profesor, ece, can, sen ("" = anlatıcı). opts: shake, hold
func say(who: String, text: String, opts := {}) -> void:
	if skipping:
		return
	_advance = false
	ui.show_line(who, text, opts.get("shake", false))
	while ui.typing and not _advance and not skipping:
		await get_tree().process_frame
	if skipping:
		return
	if _advance:
		ui.finish_typing()
		_advance = false
	var hold: float = opts.get("hold", 1.1 + text.length() * 0.03)
	var e := 0.0
	while not _advance and not skipping and e < hold:
		await get_tree().process_frame
		if not get_tree().paused:
			e += get_process_delta_time()
	_advance = false


## Konuşma kutusunu kapatır
func quiet() -> void:
	ui.hide_line()
	ui.hide_speaker()


## Seslendirilmiş sahnelerin ses klasörü (assets/voice/<voice_scene>/)
var voice_scene := ""


## Seslendirilmiş replik: karakter gerçekten konuşur (assets/voice/...), ekranda yazı yok;
## konuşanın portresi ve adı görünür, actor'un ağzı sesle açılıp kapanır. Ekrana dokununca
## replik biter. Oyunun sesi kapalıysa yazı (altyazı) gösterilir.
func speak(who: String, line: String, text: String, actor: Node3D = null, opts := {}) -> void:
	if skipping:
		return
	if not GameState.sfx_on:
		await say(who, text, opts)
		return
	_advance = false
	var dur := Sfx.play_voice("res://assets/voice/%s/%s.ogg" % [voice_scene, line])
	if dur <= 0.0:
		await say(who, text, opts)
		return
	ui.show_speaker(who)
	Sfx.duck(true)
	var e := 0.0
	var heard := 0.0
	while e < dur and not skipping and not _advance:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		e += get_process_delta_time()
		var lv := Sfx.voice_level()
		heard = maxf(heard, lv)
		# Ses ölçülemiyorsa (örn. ses sürücüsü yok) ağız kendiliğinden oynasın
		if heard < 0.02 and e > 0.15:
			lv = 0.35 + 0.35 * sin(e * 23.0) * sin(e * 7.0 + 1.0)
		ui.voice_level = lv
		_set_talk(actor, lv)
	Sfx.stop_voice()
	Sfx.duck(false)
	ui.voice_level = 0.0
	_set_talk(actor, 0.0)
	_advance = false
	var gap: float = opts.get("gap", 0.3)
	if gap > 0.0:
		await wait(gap)


func _set_talk(actor: Node3D, v: float) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	if actor is KidModel:
		(actor as KidModel).talk = v
	elif actor is SnowmanModel:
		(actor as SnowmanModel).talk = v
	elif actor is Player:
		(actor as Player).model.talk = v


## Ortam sesi (döngü): sahne bitince kendiliğinden kısılır
func amb(sound: String, volume_db := -10.0, fade := 1.2) -> void:
	if not skipping:
		Sfx.ambience(sound, true, volume_db, fade)


## Ortada büyük başlık
func caption(text: String, sub := "", hold := 2.6) -> void:
	if not skipping:
		ui.caption(text, sub, hold)

# ================================================================== kamera

## Sinema kamerasını açar/kapatır (dur saniyede oyun kamerasından geçiş)
func cine(on: bool, dur := 1.0) -> void:
	prop(game.cam_rig, "cine_w", 1.0 if on else 0.0, dur)


## Kamera eye noktasından look noktasına bakar; dur > 0 ise oraya yumuşakça kayar.
func cam(eye: Vector3, look: Vector3, dur := 0.0, fov := 40.0, trans := Tween.TRANS_SINE) -> void:
	var rig := game.cam_rig
	if skipping or dur <= 0.0:
		rig.cine_eye = eye
		rig.cine_look = look
		rig.cine_fov = fov
		return
	var tw := _tween().set_parallel(true)
	tw.tween_property(rig, "cine_eye", eye, dur).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(rig, "cine_look", look, dur).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(rig, "cine_fov", fov, dur).set_trans(trans).set_ease(Tween.EASE_IN_OUT)


func shake(a: float) -> void:
	if not skipping:
		game.shake(a)

# ================================================================== oyuncular

func _add(n: Node3D, pos: Vector3, yaw: float) -> void:
	game.add_child(n)
	n.global_position = pos
	n.rotation.y = yaw
	actors.append(n)


## Sahneye bir çocuk koyar (KidModel ayarlarıyla)
func kid(cfg: Dictionary, pos: Vector3, yaw := 0.0) -> KidModel:
	var k := KidModel.new().configure(cfg)
	_add(k, pos, yaw)
	return k


## Sahneye bir kardan adam koyar (SnowmanModel ayarlarıyla)
func snowman(cfg: Dictionary, pos: Vector3, yaw := 0.0, scl := 1.0) -> SnowmanModel:
	var s := SnowmanModel.new().configure(cfg)
	s.scale = Vector3.ONE * scl
	_add(s, pos, yaw)
	return s


## from noktasından to noktasına bakan yön açısı (modeller -z'ye bakar)
static func yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(-(to.x - from.x), -(to.z - from.z))


## Modeli bir noktaya çevirir
func face(model: Node3D, target: Vector3, dur := 0.3) -> void:
	var want := yaw_to(model.global_position, target)
	var cur := model.rotation.y
	want = cur + wrapf(want - cur, -PI, PI)
	prop(model, "rotation:y", want, dur)


## body'yi to noktasına yürütür; model yürüme animasyonunu oynatır ve yöne döner.
## wait_done false ise yürüme sürerken sahne devam eder.
func walk(body: Node3D, model: Node3D, to: Vector3, speed := 3.0, wait_done := true) -> void:
	var from := body.global_position
	var d := to - from
	d.y = 0.0
	var dist := d.length()
	if skipping or dist < 0.01:
		body.global_position = to
		return
	face(model, model.global_position + d, 0.2)
	var t := dist / speed
	if model is KidModel:
		(model as KidModel).walk = clampf(speed / 6.3, 0.3, 1.5)
	elif model is SnowmanModel:
		(model as SnowmanModel).hop = 1.0
	var tw := _tween()
	tw.tween_property(body, "global_position", to, t)
	tw.tween_callback(func():
		if is_instance_valid(model):
			if model is KidModel:
				(model as KidModel).walk = 0.0
			elif model is SnowmanModel:
				(model as SnowmanModel).hop = 0.0)
	if wait_done:
		await wait(t)


## Birkaç noktadan geçerek yürür (await edilmezse arka planda yürür)
func walk_path(body: Node3D, model: Node3D, pts: Array, speed := 3.0) -> void:
	for p in pts:
		await walk(body, model, p, speed, true)


## Kardan adam karın içinden yükselerek belirir
func rise(sm: SnowmanModel, dur := 0.7) -> void:
	sm.visible = true
	if skipping:
		return
	var base := sm.scale
	sm.scale = Vector3(base.x, base.y * 0.05, base.z)
	sm.position.y -= 0.3
	var tw := _tween().set_parallel(true)
	tw.tween_property(sm, "position:y", sm.position.y + 0.3, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(sm, "scale", base, dur).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	game.fx.poof(sm.global_position + Vector3(0, 0.3, 0), Color.WHITE, 1.2)

# ================================================================== ses ve efekt

func sfx(sound: String, pitch_var := 0.05, volume_db := 0.0) -> void:
	if not skipping:
		Sfx.play(sound, pitch_var, volume_db)


func music(track: String) -> void:
	if not skipping:
		Sfx.play_music(track)


func flash(color := Color.WHITE, strength := 0.85, dur := 0.5) -> void:
	if not skipping:
		ui.flash(color, strength, dur)


func poof(pos: Vector3, color := Color.WHITE, size := 1.0) -> void:
	if not skipping:
		game.fx.poof(pos, color, size)


func sparkle(pos: Vector3, color := Color.WHITE, n := 8) -> void:
	if not skipping:
		game.fx.sparkle(pos, color, n)


func float_text(pos: Vector3, text: String, color := Color.WHITE, size := 56, dur := 1.0) -> void:
	if not skipping:
		game.fx.float_text(pos, text, color, size, dur)


## Parlayan büyü ışını (a'dan b'ye), dur saniye titreşip söner
func beam(a: Vector3, b: Vector3, color: Color, dur := 0.9, radius := 0.16) -> void:
	if skipping:
		return
	var holder := Node3D.new()
	game.add_child(holder)
	actors.append(holder)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color, 0.85)
	var core := B.rod(holder, a, b, radius, Color.WHITE, 8)
	core.material_override = m
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m2 := m.duplicate() as StandardMaterial3D
	m2.albedo_color = Color(1, 1, 1, 0.95)
	var inner := B.rod(holder, a, b, radius * 0.4, Color.WHITE, 6)
	inner.material_override = m2
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m3 := m.duplicate() as StandardMaterial3D
	m3.albedo_color = Color(color, 0.28)
	var glow := B.rod(holder, a, b, radius * 2.3, Color.WHITE, 10)
	glow.material_override = m3
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 8:
		game.fx.sparkle(a.lerp(b, (i + 0.5) / 8.0), color.lightened(0.4), 5)
	var tw := _tween()
	tw.tween_property(m, "albedo_color:a", 0.35, dur * 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(m, "albedo_color:a", 0.0, dur * 0.5)
	tw.parallel().tween_property(m2, "albedo_color:a", 0.0, dur * 0.5)
	tw.parallel().tween_property(m3, "albedo_color:a", 0.0, dur * 0.5)
	tw.tween_callback(holder.queue_free)


## Yerde büyüyen ışıklı halka (büyü dalgası)
func ring_wave(center: Vector3, radius: float, dur: float, color: Color) -> void:
	if skipping:
		return
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color, 0.95)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring := B.add(game, B.torus_mesh(0.86, 1.0, 64, 4), m, center, Vector3.ZERO, Vector3(0.5, 1.0, 0.5), false)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actors.append(ring)
	var tw := _tween()
	tw.tween_property(ring, "scale", Vector3(radius, 1.0, radius), dur).set_trans(Tween.TRANS_LINEAR)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(ring.queue_free)


## Gökyüzünü ve ışığı büyülü bir karanlığa çevirir (on=false: eski haline döndürür)
func mood(dark: bool, dur := 1.5) -> void:
	var we := get_tree().get_first_node_in_group("gfx_env") as WorldEnvironment
	var sun := game.sun
	if we == null or sun == null:
		return
	var env := we.environment
	var sky := env.sky.sky_material as ProceduralSkyMaterial if env.sky else null
	if dark and not _dark:
		_mood_saved = {
			"sun_e": sun.light_energy, "sun_c": sun.light_color,
			"amb_c": env.ambient_light_color, "amb_e": env.ambient_light_energy, "fog_c": env.fog_light_color,
		}
		if sky:
			_mood_saved.merge({"top": sky.sky_top_color, "hor": sky.sky_horizon_color,
				"g_hor": sky.ground_horizon_color, "g_bot": sky.ground_bottom_color})
	if not dark and not _dark:
		return
	_dark = dark
	var to := {}
	if dark:
		to = {"sun_e": 0.55, "sun_c": Color("c4b6ff"), "amb_c": Color("8174c8"), "amb_e": 0.55,
			"fog_c": Color("9a91cc"), "top": Color("302a60"), "hor": Color("8679bf"),
			"g_hor": Color("8679bf"), "g_bot": Color("665e98")}
	else:
		to = _mood_saved
	var pairs := [[sun, "light_energy", "sun_e"], [sun, "light_color", "sun_c"],
		[env, "ambient_light_color", "amb_c"], [env, "ambient_light_energy", "amb_e"],
		[env, "fog_light_color", "fog_c"]]
	if sky:
		pairs.append_array([[sky, "sky_top_color", "top"], [sky, "sky_horizon_color", "hor"],
			[sky, "ground_horizon_color", "g_hor"], [sky, "ground_bottom_color", "g_bot"]])
	if _mood_tw != null and _mood_tw.is_valid():
		_mood_tw.kill()
	if dur <= 0.0 or (skipping and not dark):
		for p in pairs:
			if to.has(p[2]):
				p[0].set(p[1], to[p[2]])
		return
	if skipping:
		return
	# Işık tween'i atlanınca kesilmesin diye takip listesine girmez; sahne sonunda geri döner
	_mood_tw = create_tween().set_parallel(true)
	for p in pairs:
		if to.has(p[2]):
			_mood_tw.tween_property(p[0], p[1], to[p[2]], dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
