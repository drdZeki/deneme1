class_name Game
extends Node3D
## Oyun dünyası: haritayı, oyuncuyu, kamerayı, düşmanları ve arayüzü kurar;
## teneffüs (dalga) sistemini, skoru, kombo ve güçlendirmeleri yönetir.
## Zil çalınca okulun kapısı açılır: içeri girince okul bahçesi ağaçtan çıkarılır ama
## hafızada tutulur (yeniden kurulmaz), okulun içi yüklenir; çıkınca bahçe aynen geri gelir.

signal request_menu
signal request_restart

const PRAISE := ["Süper!", "Harika!", "Muhteşem!", "Efsane!", "Kartopu Ustası!"]

## Şu an oynanan harita (bahçe ya da okulun içi)
var map: GameMap
## Okul bahçesi: okuldayken ağaçta değildir ama silinmez
var yard: SchoolYard
var school: SchoolInterior
var mode := "yard"
var school_level := 0
var school_cleared: Array[String] = []
var player: Player
var cam_rig: CameraRig
var fx: Fx
var ui: CanvasLayer
var hud: Hud
var controls: TouchControls
var enemies: Array[Node3D] = []
var allies: Array[Node3D] = []
var boss: Enemy = null
var sun: DirectionalLight3D

var wave := 0
var wave_total := 0
var wave_killed := 0
var score := 0
var stars_run := 0
var kills := 0
var combo := 0
var state := "intro"

var _snowfall: CPUParticles3D
var _to_spawn: Array[String] = []
var _spawn_t := 0.0
var _state_t := 2.0
var _combo_t := 0.0
var _praise_i := 0
var _recent_kills: Array[float] = []
var _time := 0.0
var _pause_menu: PauseMenu
var _over_panel: GameOverPanel
var _tut_step := 0
var _tut_t := 0.0
var _banked_stars := 0
var _door_t := 0.0
var _fade: ColorRect
var _fade_label: Label
## Oynayan hikâye sahnesi (yoksa null)
var story: Story = null
## Hikâye sahnesinin geçtiği yer (Kar Kralı'nın geldiği nokta)
var story_spot := Vector3.ZERO
## Hikâye Defteri'nden izlenen sahne: oynar, bitince menüye (deftere) dönülür
var replay := ""


func _ready() -> void:
	yard = SchoolYard.new()
	yard.game = self
	add_child(yard)
	map = yard
	sun = yard.sun
	fx = Fx.new()
	add_child(fx)
	player = Player.new()
	player.game = self
	if GameState.easy:
		player.max_hp = 7
		player.hp = 7
	add_child(player)
	player.global_position = Vector3(0, 0, 10)
	if GameState.args.has("ppos"):
		var pp := String(GameState.args["ppos"]).split("x")
		player.global_position = Vector3(float(pp[0]), 0, float(pp[1]))
	player.facing = Vector3(0, 0, 1)
	player.died.connect(_on_player_died)
	cam_rig = CameraRig.new()
	cam_rig.target = player
	add_child(cam_rig)
	cam_rig.zoom = float(GameState.args.get("zoom", "1.0"))
	cam_rig.bounds = map.camera_bounds
	cam_rig.snap()
	_snowfall = World.build_snowfall(cam_rig)
	ui = CanvasLayer.new()
	add_child(ui)
	controls = TouchControls.new()
	controls.player = player
	ui.add_child(controls)
	hud = Hud.new()
	ui.add_child(hud)
	hud.bind(self)
	_build_fade()
	if GameState.args.has("nohud"):
		ui.visible = false # test: temiz ekran görüntüsü
	if GameState.args.has("showcase"):
		_showcase()
	if GameState.args.has("wave"):
		wave = int(GameState.args["wave"]) - 1
	_state_t = 1.5
	Sfx.play_music("music_game")
	if GameState.args.has("pauseat"):
		get_tree().create_timer(float(GameState.args["pauseat"])).timeout.connect(toggle_pause)
	if not GameState.tutorial_done and not GameState.bot:
		_tut_step = 1
		_tut_t = 1.0
	# Hikâye: ilk oyunda açılış sahnesi oynar (Buz Profesörü okulun kapısını dondurur).
	# Sahne yoksa kapı zaten buzla kilitli başlar; zil ilk çalınca buz kırılır.
	replay = GameState.replay_story
	GameState.replay_story = ""
	if replay != "":
		_tut_step = 0
		state = "cutscene"
		_play_replay.call_deferred()
	elif _wants_intro():
		state = "cutscene"
		play_story.call_deferred("acilis")
	else:
		yard.set_door_iced(true)
	# Test: doğrudan okulun içinden başla / kapı açık başla
	if GameState.args.has("inside"):
		if GameState.args.has("rooms"):
			for id in String(GameState.args["rooms"]).split(","):
				school_cleared.append(id)
		_tut_step = 0
		enter_school.call_deferred(true)
	elif GameState.args.has("dooropen"):
		_open_school_door.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	if state == "cutscene":
		# Hikâye sahnesi: Esc/P sahneyi atlar; teneffüs ve ipuçları beklemede
		if Inp.take_pressed("pause") and story != null:
			story.request_skip()
		return
	if Inp.take_pressed("pause"):
		toggle_pause()
	if get_tree().paused:
		return
	if mode == "yard":
		_update_waves(delta)
	_update_combo(delta)
	_update_tutorial(delta)

## Test: tüm düşman ve eşya türlerini oyuncunun önüne dizer (ekran görüntüsü için)
func _showcase() -> void:
	state = "showcase"
	var kinds := String(GameState.args.get("showcase", "snowman,buz,kid,penguin,lobber")).split(",")
	var pp := player.global_position
	for i in kinds.size():
		var e := spawn_enemy(kinds[i])
		e.global_position = pp + Vector3((i - (kinds.size() - 1) * 0.5) * 2.2, 0, -3.5)
		e.set_physics_process(false)
		e.spawn_t = 0.0
		e.facing = Vector3(0, 0, 1)
		e.model.rotation.y = PI
	var picks := ["star", "cocoa", "triple", "giant", "ice", "speed", "shield", "ally"]
	for i in picks.size():
		spawn_pickup(picks[i], pp + Vector3((i - 3.5) * 1.6, 0, 2.6))


# ================================================================== teneffüsler (dalgalar)

func _update_waves(delta: float) -> void:
	match state:
		"intro":
			_state_t -= delta
			if _state_t <= 0.0:
				_next_wave()
		"fight":
			_spawn_t -= delta
			var cap := mini(4 + wave, 11) - (2 if GameState.easy else 0)
			if not _to_spawn.is_empty() and _spawn_t <= 0.0 and enemies.size() < cap:
				var group := randi_range(1, mini(3, 1 + wave / 2))
				for i in group:
					if _to_spawn.is_empty() or enemies.size() >= cap:
						break
					var kind: String = _to_spawn.pop_back()
					# Hikâye: Kar Kralı ilk kez gelirken görkemli (ve komik) bir giriş yapar
					if kind == "boss" and wants_story("kar_krali"):
						_king_story()
						break
					spawn_enemy(kind)
				_spawn_t = randf_range(1.4, 2.6) * maxf(0.5, 1.0 - wave * 0.04)
			if _to_spawn.is_empty() and enemies.is_empty():
				_wave_cleared()
		"break":
			_state_t -= delta
			if _state_t <= 0.0:
				_next_wave()
		"school_open":
			_update_school_door(delta)


## Sıradaki teneffüs: yan sınıfın çetesi ilk kez gelirken önce sesli düello sahnesi oynar
func _next_wave() -> void:
	if _wave_theme(wave + 1) == "cete" and mode == "yard" and wants_story("cete"):
		state = "cutscene"
		await play_story("cete")
		if replay == "" and mode == "yard":
			_start_wave()
		return
	_start_wave()


func _start_wave() -> void:
	wave += 1
	_to_spawn = _compose_wave(wave)
	wave_total = _to_spawn.size()
	wave_killed = 0
	_spawn_t = 0.8
	state = "fight"
	hud.set_wave(wave)
	var subs := ["Kartopu savaşı başlasın!", "Hazır ol!", "Herkes bahçeye!", "Zil çaldı!"]
	# Yeni düşman ilk kez gelirken çocuğa kısa bir uyarı
	var intro := {2: "Rakip çocuklar geldi!", 3: "Dikkat: kayan penguenler!", 4: "Topçular uzaktan atar: halkadan kaç!", 6: "Buz kardan adamlar geliyor!"}
	var theme := _wave_theme(wave)
	if wave % 5 == 0:
		hud.banner("%d. TENEFFÜS" % wave, "KAR KRALI GELİYOR!", Color("e7c6ff"), 2.2)
		Sfx.play("boss_horn")
	elif theme == "penguen":
		hud.banner("%d. TENEFFÜS" % wave, "PENGUEN AKINI!", Color("9fe8ff"), 2.0)
		Sfx.play("penguin")
	elif theme == "cete":
		hud.banner("%d. TENEFFÜS" % wave, "YAN SINIFIN ÇETESİ!", Color("ffc1a0"), 2.0)
	elif intro.has(wave):
		hud.banner("%d. TENEFFÜS" % wave, intro[wave], Color("fff6a0"), 2.0)
	else:
		hud.banner("%d. TENEFFÜS" % wave, subs[(wave - 1) % subs.size()])
	Sfx.play("bell")


## Bazı teneffüsler temalıdır: 7, 12, 17… penguen akını; 9, 14, 19… çocuk çetesi.
func _wave_theme(n: int) -> String:
	if n >= 7 and n % 5 == 2:
		return "penguen"
	if n >= 9 and n % 5 == 4:
		return "cete"
	return ""


func _compose_wave(n: int) -> Array[String]:
	var list: Array[String] = []
	var budget := 4 + n * 3
	if GameState.easy:
		budget = int(ceil(budget * 0.7))
	if n % 5 == 0:
		list.append("boss")
		budget = n
	var pool: Array = [["snowman", 2, 4.0]]
	if n >= 2:
		pool.append(["kid", 3, 2.5])
	if n >= 3:
		pool.append(["penguin", 2, 2.0])
	if n >= 4:
		pool.append(["lobber", 4, 1.2])
	if n >= 6:
		pool.append(["buz", 3, 1.5])
	match _wave_theme(n):
		"penguen":
			pool = [["penguin", 2, 5.0], ["mini", 1, 1.0]]
		"cete":
			pool = [["kid", 3, 4.0], ["lobber", 4, 1.5]]
	var wsum := 0.0
	for p in pool:
		wsum += p[2]
	while budget > 0:
		var r := randf() * wsum
		for p in pool:
			r -= p[2]
			if r <= 0.0:
				list.append(p[0])
				budget -= p[1]
				break
	# Boss önce gelmesin diye sona (pop_back ile ilk çıkacak) koyma
	var boss_in := list.has("boss")
	list.erase("boss")
	list.shuffle()
	if boss_in:
		list.push_front("boss")
		list.insert(0, "snowman")
		# Test: boss dalganın ilk düşmanı olsun (--bossfirst)
		if GameState.args.has("bossfirst"):
			list.erase("boss")
			list.push_back("boss")
	return list


func spawn_enemy(kind: String, at: Variant = null) -> Enemy:
	var e: Enemy
	match kind:
		"snowman":
			e = SnowmanEnemy.new()
		"buz":
			e = SnowmanEnemy.new().set_variant("buz")
		"mini":
			e = SnowmanEnemy.new().set_variant("mini")
		"kid":
			e = KidEnemy.new()
		"penguin":
			e = PenguinEnemy.new()
		"lobber":
			e = LobberEnemy.new()
		"boss":
			e = BossEnemy.new()
			boss = e
		"profesor":
			e = BossEnemy.new().set_variant("profesor")
			boss = e
		_:
			e = SnowmanEnemy.new()
	e.game = self
	e.position = at if at != null else _pick_spawn_point(kind == "boss")
	enemies.append(e)
	add_child(e)
	map.on_enemy_spawned(e)
	return e


func spawn_enemy_at(kind: String, pos: Vector3) -> Enemy:
	return spawn_enemy(kind, map.clamp_to_yard(pos, 1.5))


func _pick_spawn_point(far: bool) -> Vector3:
	var pp := player.global_position
	var best: Array[Vector3] = []
	for sp in map.spawn_points:
		var d := sp.distance_to(pp)
		if d > (14.0 if far else 10.0) and d < 30.0:
			best.append(sp)
	if best.is_empty():
		best = map.spawn_points.duplicate()
	var p: Vector3 = best.pick_random()
	return p + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))


func _wave_cleared() -> void:
	state = "break"
	_state_t = 5.0
	var bonus := 4 + wave * 2
	stars_run += bonus
	hud.stars_changed()
	hud.banner("TENEFFÜS BİTTİ!", "Bonus: +%d yıldız" % bonus, Color("fff6a0"))
	Sfx.play("win")
	fx.confetti(player.global_position + Vector3(0, 1.0, 0), 80)
	player.model.cheer = 1.0
	get_tree().create_timer(1.6).timeout.connect(func(): if is_instance_valid(player): player.model.cheer = 0.0)
	# Teneffüs arası ödüller
	var c := player.global_position
	spawn_pickup("cocoa", map.clamp_to_yard(c + Vector3(randf_range(-4, 4), 0, randf_range(-4, -2)), 2.0))
	if wave % 2 == 0:
		spawn_pickup(Pickup.POWERUPS.pick_random(), map.clamp_to_yard(c + Vector3(randf_range(-5, 5), 0, randf_range(2, 4)), 2.0))
	player.refill_ammo()
	bank_progress()
	if _school_due():
		_open_school_door()

# ================================================================== skor ve kombo

func on_enemy_hit(_e: Enemy, _dmg: int) -> void:
	combo += 1
	_combo_t = 2.6
	score += 2
	hud.combo(combo)
	if combo > 0 and combo % 6 == 0:
		var word: String = PRAISE[mini(_praise_i, PRAISE.size() - 1)]
		_praise_i += 1
		hud.banner(word, "", Color("ffde3d"), 0.5)
		Sfx.play("praise")


func on_enemy_killed(e: Enemy) -> void:
	enemies.erase(e)
	if e == boss:
		boss = null
	kills += 1
	wave_killed += 1
	var mult := 1.0 + minf(combo * 0.1, 2.0)
	var pts := int(round(e.score_value * mult))
	score += pts
	fx.float_text(e.global_position + Vector3(0, e.height + 0.5, 0), "+%d" % pts, Color("ffe27a"), 50)
	# Yıldızlar fırlar
	for i in e.star_drop:
		var a := randf() * TAU
		spawn_pickup("star", e.global_position + Vector3(0, 0.6, 0), Vector3(cos(a) * 2.5, 6.0, sin(a) * 2.5))
	# Arada bir güçlendirme düşer
	var chance := 0.07 + (0.05 if e.kind == "lobber" else 0.0)
	if randf() < chance:
		spawn_pickup(Pickup.POWERUPS.pick_random(), e.global_position, Vector3(0, 5, 0))
	# Aynı anda çok devirme
	_recent_kills.append(_time)
	while _recent_kills.size() > 0 and _time - _recent_kills[0] > 1.2:
		_recent_kills.pop_front()
	if _recent_kills.size() == 2:
		fx.float_text(e.global_position + Vector3(0, e.height + 1.3, 0), "Çifte Atış!", Color("9fffb0"), 54)
	elif _recent_kills.size() >= 3:
		fx.float_text(e.global_position + Vector3(0, e.height + 1.3, 0), "Kartopu Fırtınası!", Color("ff9ff0"), 58)
	map.on_enemy_killed(e)


func _update_combo(delta: float) -> void:
	if _combo_t > 0.0:
		_combo_t -= delta
		if _combo_t <= 0.0:
			combo = 0
			_praise_i = 0

# ================================================================== eşyalar

func spawn_pickup(kind: String, pos: Vector3, pop := Vector3.ZERO) -> Pickup:
	var p := Pickup.new().setup(self, kind, pos, pop)
	add_child(p)
	return p


func collect(kind: String, pos: Vector3) -> void:
	var info: Dictionary = Pickup.INFO[kind]
	match kind:
		"star":
			stars_run += 1
			hud.stars_changed()
			Sfx.play("coin", 0.12, -4.0)
			fx.sparkle(pos + Vector3(0, 0.6, 0), Color("ffe27a"), 5)
			return
		"cocoa":
			player.heal(1)
			fx.float_text(pos + Vector3(0, 1.8, 0), "Mmm, sıcacık! +1", Color("ffb38a"), 50)
		"ally":
			var a := Ally.new().setup(self, player.global_position + Vector3(1.5, 0, 1.0))
			allies.append(a)
			add_child(a)
			fx.float_text(pos + Vector3(0, 1.8, 0), "PAMUK GELDİ!", info.color.lightened(0.3), 50)
		"shield":
			player.buffs["shield"] = 30.0
			fx.float_text(pos + Vector3(0, 1.8, 0), info.name + "!", info.color.lightened(0.3), 50)
		_:
			player.buffs[kind] = 12.0
			fx.float_text(pos + Vector3(0, 1.8, 0), info.name + "!", info.color.lightened(0.3), 50)
	Sfx.play("powerup")
	fx.sparkle(pos + Vector3(0, 0.8, 0), info.color.lightened(0.4), 14)

# ================================================================== öğretici

func _update_tutorial(delta: float) -> void:
	if _tut_step == 0:
		return
	_tut_t -= delta
	if _tut_t > 0.0:
		return
	var steps := [
		"",
		"Sol tarafta parmağını kaydır: bahçede dolaş!",
		"Kartopu tuşuna dokun: en yakın düşmana at!",
		"Tuşu basılı tut, bırak: DEV KARTOPU!",
		"Dur ve bekle: yerden kar toplarsın.",
		"KAY tuşuyla kay, kardan adamları devir!",
		"Kırmızı halkadan uzak dur! Kürekli kar yığınları cephaneyi doldurur.",
	]
	if _tut_step < steps.size():
		hud.hint(steps[_tut_step], 4.2)
		_tut_step += 1
		_tut_t = 5.0
	else:
		_tut_step = 0
		GameState.tutorial_done = true
		GameState.save_data()

# ================================================================== mola / oyun sonu

func toggle_pause() -> void:
	if state == "over" or state == "transition":
		return
	if get_tree().paused:
		if _pause_menu:
			_pause_menu.queue_free()
			_pause_menu = null
		get_tree().paused = false
	else:
		controls.release_all()
		Inp.reset()
		get_tree().paused = true
		_pause_menu = PauseMenu.new()
		_pause_menu.resume.connect(toggle_pause)
		_pause_menu.restart.connect(func():
			bank_progress()
			request_restart.emit())
		_pause_menu.to_menu.connect(func():
			bank_progress()
			request_menu.emit())
		ui.add_child(_pause_menu)


## Bu oyunda toplanan yıldızları ve rekorları kalıcı kayda işler (iki kez sayılmaz).
func bank_progress() -> void:
	GameState.stars += stars_run - _banked_stars
	_banked_stars = stars_run
	GameState.best_score = maxi(GameState.best_score, score)
	GameState.best_wave = maxi(GameState.best_wave, wave)
	GameState.save_data()


## Android geri tuşu: mola menüsünü aç/kapat; oyun bittiyse ana menüye dön.
## Hikâye sahnesi oynarken sahneyi atlar.
func on_back() -> void:
	if state == "cutscene" and story != null and not get_tree().paused:
		story.request_skip()
		return
	if state == "over":
		if _over_panel:
			bank_progress()
			request_menu.emit()
		return
	toggle_pause()


func _notification(what: int) -> void:
	var to_bg := what == NOTIFICATION_APPLICATION_PAUSED or (what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile"))
	if to_bg:
		# Uygulama arka plana geçti: oyunu durdur ve ilerlemeyi kaydet
		if state != "over" and not get_tree().paused:
			toggle_pause()
		bank_progress()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		bank_progress()
	elif what == NOTIFICATION_PREDELETE:
		# Ağaçta olmayan (hafızada bekletilen) düğümleri de temizle
		if is_instance_valid(yard) and not yard.is_inside_tree():
			yard.free()
		if is_instance_valid(_snowfall) and not _snowfall.is_inside_tree():
			_snowfall.free()


func _on_player_died() -> void:
	state = "over"
	controls.release_all()
	controls.visible = false
	var is_best := score > GameState.best_score
	bank_progress()
	GameState.buzz(220)
	Sfx.play("lose")
	await get_tree().create_timer(1.6).timeout
	_over_panel = GameOverPanel.new().setup(score, wave, stars_run, is_best)
	_over_panel.again.connect(func(): request_restart.emit())
	_over_panel.to_menu.connect(func(): request_menu.emit())
	ui.add_child(_over_panel)

# ================================================================== hikâye

## Açılış sahnesi ilk oyunda bir kez kendiliğinden oynar (--intro ile her zaman, --nointro ile hiç)
func _wants_intro() -> bool:
	var a := GameState.args
	if GameState.bot or a.has("nointro") or a.has("inside") or a.has("dooropen") or a.has("showcase") or a.has("wave"):
		return false
	return a.has("intro") or not GameState.story_was_seen("acilis")


## Okul sahnesi gibi sonraki sahneler: ilk kez bir kere oynar (--intro: her zaman, --nointro: hiç).
## Anında girişlerde (test: --inside) yalnız --intro ile oynar.
func wants_story(id: String, instant := false) -> bool:
	if replay != "":
		return id == replay
	var a := GameState.args
	if GameState.bot or a.has("nointro"):
		return false
	if instant:
		return a.has("intro")
	return a.has("intro") or not GameState.story_was_seen(id)


## "Okula giriliyor..." karartmasını hemen kaldırır (hikâye sahnesi kendi karartmasıyla açılır)
func clear_fade() -> void:
	_fade.modulate.a = 0.0
	_fade.visible = false


## Bir hikâye sahnesini oynatır; bitince (ya da atlanınca) oyun kaldığı yerden sürer.
func play_story(id: String) -> void:
	var prev := state if state != "cutscene" else "fight"
	state = "cutscene"
	story = Story.new().setup(self)
	add_child(story)
	# Test kancaları: sahneyi belli bir anda atla / belli aralıklarla ekrana dokun
	var a := GameState.args
	if a.has("skipat"):
		var s := story
		get_tree().create_timer(float(a["skipat"])).timeout.connect(func(): if is_instance_valid(s): s.request_skip())
	if a.has("tapevery"):
		var tm := Timer.new()
		tm.wait_time = float(a["tapevery"])
		tm.autostart = true
		story.add_child(tm)
		tm.timeout.connect(func(): story._advance = true)
	await story.play(id)
	story.queue_free()
	story = null
	GameState.mark_story_seen(id)
	# Hikâye Defteri'nden izlendiyse oyun başlamaz: deftere geri dönülür
	if replay != "":
		state = "replay_done"
		GameState.menu_page = "hikaye"
		request_menu.emit()
		return
	match id:
		"kar_krali", "cete":
			state = prev
		"acilis":
			state = "intro"
			_state_t = 0.5
		"okul", "spor", "spor_son":
			state = "school"

## Hikâye Defteri: seçilen sahneyi kendi yerinde kurup oynatır (bitince menüye dönülür)
func _play_replay() -> void:
	hud.visible = false
	controls.visible = false
	match replay:
		"acilis":
			await play_story("acilis")
		"kar_krali":
			yard.set_door_iced(true)
			player.global_position = Vector3(0, 0, 10)
			story_spot = Vector3(0, 0, 1)
			await play_story("kar_krali")
		"cete":
			yard.set_door_iced(true)
			player.global_position = Vector3(0, 0, 10)
			await play_story("cete")
		"okul":
			yard.set_door_iced(true)
			await enter_school(true)
		"spor", "spor_son":
			yard.set_door_iced(true)
			for id in SchoolInterior.FIGHT_ROOMS:
				school_cleared.append(id)
			await enter_school(true)
			hud.visible = false
			await play_story(replay)
		_:
			GameState.menu_page = "hikaye"
			request_menu.emit()


## Kar Kralı'nın ilk gelişi: sahne oyuncunun önünde geçer, sonra Kral tam orada savaşa katılır
func _king_story() -> void:
	var pp := player.global_position
	var to_c := -pp
	to_c.y = 0.0
	var d := to_c.normalized() if to_c.length() > 3.0 else Vector3(0, 0, -1)
	var k := map.clamp_to_yard(pp + d * 9.0, 4.0)
	if k.distance_to(pp) < 6.0:
		k = map.clamp_to_yard(pp - d * 9.0, 4.0)
	story_spot = k
	await play_story("kar_krali")
	if mode == "yard" and state != "over" and replay == "":
		spawn_enemy("boss", story_spot)

# ================================================================== okul macerası

## 3., 7., 11., 15… teneffüsten sonra zil çalar ve okulun kapısı açılır.
func _school_due() -> bool:
	if GameState.args.has("noschool"):
		return false
	return wave == 3 or (wave > 3 and (wave - 3) % 4 == 0)


func _open_school_door() -> void:
	state = "school_open"
	_door_t = 45.0
	# Zil çalınca Profesör'ün buz kilidi kırılır
	if yard.is_door_iced():
		yard.break_door_ice()
	yard.set_door_open(true)
	# Kamera biraz daha yukarı bakabilsin: kapı görünsün
	cam_rig.bounds = yard.camera_bounds.grow_side(SIDE_TOP, 3.5)
	Sfx.play("door")
	_later(2.0, func():
		if state == "school_open":
			var sub := "Okulun kapısı açıldı: içeri gir!" if school_cleared.is_empty() else "Okula dön: %d / %d sınıf kurtarıldı" % [school_cleared.size(), SchoolInterior.FIGHT_ROOMS.size()]
			hud.banner("ZİL ÇALDI!", sub, Color("9fe8ff"), 2.2)
			Sfx.play("bell")
			hud.hint("Sarı oku izle: okulun kapısına yürü!", 4.5))


func _update_school_door(delta: float) -> void:
	_door_t -= delta
	hud.set_title("OKULA GİR! %d" % ceili(maxf(_door_t, 0.0)))
	var p := player.global_position
	if player.alive and p.z < -20.9 and absf(p.x) < 2.6:
		enter_school()
	elif _door_t <= 0.0:
		yard.set_door_open(false)
		cam_rig.bounds = yard.camera_bounds
		hud.banner("KAPI KAPANDI", "Bir sonraki zilde yine açılır", Color("cfe0ff"), 1.6)
		hud.set_wave(wave)
		state = "break"
		_state_t = 2.5


## Okula gir: bahçeyi ağaçtan çıkar (hafızada kalır), okulun içini kur.
func enter_school(instant := false) -> void:
	if mode == "school" or state == "transition":
		return
	state = "transition"
	controls.release_all()
	Inp.reset()
	player.set_physics_process(false)
	if not instant:
		Sfx.play("door")
		await _fade_to(1.0, "Okula giriliyor...")
	_clear_transients()
	remove_child(yard)
	if _snowfall.get_parent():
		_snowfall.get_parent().remove_child(_snowfall)
	var t0 := Time.get_ticks_msec()
	school = SchoolInterior.new().setup(self, school_cleared, school_level)
	add_child(school)
	if GameState.args.has("census"):
		print("  okul kurulumu: %d ms" % (Time.get_ticks_msec() - t0))
	move_child(school, 0)
	map = school
	sun = school.sun
	mode = "school"
	var start := school.player_start
	if instant and GameState.args.has("ppos"):
		start = player.global_position # test: istenen yerden başla
	_place_player(start, Vector3(0, 0, -1))
	cam_rig.bounds = map.camera_bounds
	cam_rig.snap()
	Sfx.play_music("music_school")
	hud.set_title("OKUL MACERASI")
	wave_total = 1
	wave_killed = 0
	player.set_physics_process(true)
	state = "school"
	# Hikâye: okula ilk girişte "Biraz önce..." sahnesi (Müdür Bey ve Ayşe Öğretmen donar)
	if school_cleared.is_empty() and school_level == 0 and wants_story("okul", instant):
		await play_story("okul")
		if replay != "":
			return
	elif not instant:
		await _fade_to(0.0, "")
	if school_cleared.is_empty():
		hud.banner("OKULA HOŞ GELDİN!", "Buz Profesörü sınıfları dondurmuş!", Color("9fe8ff"), 2.4)
		hud.hint("Sarı ok bir sınıfı gösterir: içeri gir ve kurtar!", 4.5)
	else:
		hud.banner("OKULA DÖNDÜN!", "%d / %d sınıf kurtarıldı" % [school_cleared.size(), SchoolInterior.FIGHT_ROOMS.size()], Color("9fe8ff"), 2.0)


## Bahçeye dön: okulun içini sil, bekleyen bahçeyi geri ekle.
func exit_school() -> void:
	if mode != "school" or state == "transition":
		return
	state = "transition"
	controls.release_all()
	Inp.reset()
	player.set_physics_process(false)
	await get_tree().create_timer(0.3, false).timeout
	await _fade_to(1.0, "Bahçeye çıkılıyor...")
	var saved := school.boss_beaten
	if saved:
		school_cleared.clear()
	else:
		school_cleared = school.cleared_ids()
	_clear_transients()
	remove_child(school)
	school.queue_free()
	school = null
	add_child(yard)
	move_child(yard, 0)
	cam_rig.add_child(_snowfall)
	map = yard
	sun = yard.sun
	mode = "yard"
	_place_player(yard.door_point() + Vector3(0, 0, 1.6), Vector3(0, 0, 1))
	cam_rig.bounds = yard.camera_bounds.grow_side(SIDE_TOP, 3.5)
	cam_rig.snap()
	Sfx.play_music("music_game")
	hud.set_wave(wave)
	player.set_physics_process(true)
	state = "break"
	_state_t = 4.5
	bank_progress()
	await _fade_to(0.0, "")
	yard.set_door_open(false)
	_later(1.6, func():
		if mode == "yard" and state != "school_open":
			cam_rig.bounds = yard.camera_bounds)
	if saved:
		hud.banner("BAHÇEYE DÖNDÜN!", "Okul kurtarıldı! Teneffüs devam!", Color("ffe27a"), 2.0)
	else:
		hud.banner("BAHÇEYE DÖNDÜN!", "%d / %d sınıf kurtarıldı" % [school_cleared.size(), SchoolInterior.FIGHT_ROOMS.size()], Color("fff6a0"), 2.0)


## Buz Profesörü yenildi: büyük ödül
func on_school_saved(_center: Vector3) -> void:
	school_level += 1
	var bonus := 25 + school_level * 5
	stars_run += bonus
	score += 500
	hud.stars_changed()
	player.heal(player.max_hp)
	player.refill_ammo()
	bank_progress()
	_later(2.6, func():
		hud.banner("OKUL KURTARILDI!", "+%d yıldız • Çıkış kapısından bahçeye dön" % bonus, Color("ffe27a"), 3.0)
		Sfx.play("win")
		fx.confetti(player.global_position + Vector3(0, 1.0, 0), 120))


## Gecikmeli iş: oyuna bağlı tween kullanılır (mola ile durur, oyun silinince iptal olur)
func _later(t: float, cb: Callable) -> void:
	create_tween().tween_callback(cb).set_delay(t)


func _place_player(pos: Vector3, facing: Vector3) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player._hvel = Vector3.ZERO
	player.facing = facing
	player.model.rotation.y = atan2(-facing.x, -facing.z)
	for a in allies:
		if is_instance_valid(a):
			a.global_position = pos + Vector3(1.6, 0, 1.0)


## Harita değişirken uçan kartopları, yerdeki eşyalar ve efektler temizlenir.
## Yerde kalan yıldız ve güçlendirmeler kaybolmasın diye otomatik toplanır.
func _clear_transients() -> void:
	for c in get_children():
		if c is Snowball:
			c.queue_free()
		elif c is Pickup:
			var pk := c as Pickup
			if not pk._collected:
				pk._collected = true
				if pk.kind == "star":
					stars_run += 1
				else:
					collect(pk.kind, player.global_position)
			pk.queue_free()
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	boss = null
	fx.clear()
	hud.stars_changed()


func _build_fade() -> void:
	_fade = ColorRect.new()
	_fade.color = Color("1d2f55")
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.modulate.a = 0.0
	_fade.visible = false
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(_fade)
	_fade_label = UiKit.label("", 64, Color.WHITE, Color("0f1a33"), 12)
	_fade_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.add_child(_fade_label)


func _fade_to(a: float, text: String) -> void:
	_fade.visible = true
	if text != "":
		_fade_label.text = text
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", a, 0.45)
	await tw.finished
	if a <= 0.0:
		_fade.visible = false

# ================================================================== servisler

## Kartopunu origin'den hedef noktaya kavisli bir yolla fırlatır.
func throw_ball(origin: Vector3, target: Vector3, speed_h: float, is_player: bool, opts := {}) -> Snowball:
	var d := target - origin
	var hd := Vector2(d.x, d.z).length()
	var t := maxf(hd / speed_h, 0.18)
	var vy := (d.y + 0.5 * Snowball.GRAVITY * t * t) / t
	var vel := Vector3(d.x / t, vy, d.z / t)
	var b := Snowball.new().setup(self, origin, vel, is_player, opts)
	add_child(b)
	return b


func shake(amount: float) -> void:
	cam_rig.add_trauma(amount)
