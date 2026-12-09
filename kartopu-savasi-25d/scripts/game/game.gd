class_name Game
extends Node3D
## Oyun dünyası: haritayı, oyuncuyu, kamerayı, düşmanları ve arayüzü kurar;
## teneffüs (dalga) sistemini, skoru, kombo ve güçlendirmeleri yönetir.

signal request_menu
signal request_restart

const PRAISE := ["Süper!", "Harika!", "Muhteşem!", "Efsane!", "Kartopu Ustası!"]

var yard: SchoolYard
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
var env: Environment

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


func _ready() -> void:
	sun = World.build_environment(self)
	yard = SchoolYard.new()
	add_child(yard)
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


func _process(delta: float) -> void:
	_time += delta
	if Inp.take_pressed("pause"):
		toggle_pause()
	if get_tree().paused:
		return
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
				_start_wave()
		"fight":
			_spawn_t -= delta
			var cap := mini(4 + wave, 11) - (2 if GameState.easy else 0)
			if not _to_spawn.is_empty() and _spawn_t <= 0.0 and enemies.size() < cap:
				var group := randi_range(1, mini(3, 1 + wave / 2))
				for i in group:
					if _to_spawn.is_empty() or enemies.size() >= cap:
						break
					spawn_enemy(_to_spawn.pop_back())
				_spawn_t = randf_range(1.4, 2.6) * maxf(0.5, 1.0 - wave * 0.04)
			if _to_spawn.is_empty() and enemies.is_empty():
				_wave_cleared()
		"break":
			_state_t -= delta
			if _state_t <= 0.0:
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
	return list


func spawn_enemy(kind: String) -> Enemy:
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
		_:
			e = SnowmanEnemy.new()
	e.game = self
	e.position = _pick_spawn_point(kind == "boss")
	enemies.append(e)
	add_child(e)
	return e


func spawn_enemy_at(kind: String, pos: Vector3) -> Enemy:
	var e := spawn_enemy(kind)
	e.global_position = yard.clamp_to_yard(pos, 1.5)
	return e


func _pick_spawn_point(far: bool) -> Vector3:
	var pp := player.global_position
	var best: Array[Vector3] = []
	for sp in yard.spawn_points:
		var d := sp.distance_to(pp)
		if d > (14.0 if far else 10.0) and d < 30.0:
			best.append(sp)
	if best.is_empty():
		best = yard.spawn_points.duplicate()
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
	spawn_pickup("cocoa", yard.clamp_to_yard(c + Vector3(randf_range(-4, 4), 0, randf_range(-4, -2)), 2.0))
	if wave % 2 == 0:
		spawn_pickup(Pickup.POWERUPS.pick_random(), yard.clamp_to_yard(c + Vector3(randf_range(-5, 5), 0, randf_range(2, 4)), 2.0))
	player.refill_ammo()
	bank_progress()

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
			fx.float_text(pos + Vector3(0, 1.8, 0), info.name + "!", info.color.lightened(0.3), 50)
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
	if state == "over":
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
func on_back() -> void:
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
