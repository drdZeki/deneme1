class_name BossEnemy
extends Enemy
## KAR KRALI: taçlı, pelerinli dev kardan adam. Her 5. teneffüste gelir.
## BUZ PROFESÖRÜ: okulu donduran gözlüklü, kepli, bıyıklı dev kardan adam (spor salonunda).
## Saldırıları: yelpaze atış, zıplayıp yere çakılma (hedef halkalı), minik kardan adam çağırma.

var sm: SnowmanModel
var _cd := 2.0
var _attack := ""
var _at := 0.0
var _jump_from := Vector3.ZERO
var _jump_to := Vector3.ZERO
var _fired := false
var _next := 0
var _enraged := false
var variant := "kral"
var title := "KAR KRALI"


func set_variant(v: String) -> BossEnemy:
	variant = v
	if v == "profesor":
		title = "BUZ PROFESÖRÜ"
		score_value = 400
		star_drop = 24
	return self


func _init() -> void:
	kind = "boss"
	speed = 1.7
	radius = 1.15
	height = 4.3
	score_value = 250
	star_drop = 18
	spawn_t = 1.4


func _ready() -> void:
	max_hp = 25 + game.wave * 3
	if variant == "profesor":
		max_hp = 30 + game.school_level * 8 + game.wave * 2
		if GameState.easy:
			max_hp = int(max_hp * 0.75)
	hp = max_hp
	super._ready()
	game.shake(0.6)
	# Test: boss doğduktan birkaç saniye sonra kendiliğinden yenilsin (--killboss=3)
	if GameState.args.has("killboss"):
		get_tree().create_timer(float(GameState.args["killboss"]), false).timeout.connect(func():
			if is_instance_valid(self) and alive:
				take_hit(hp + 5, Vector3(0, 0, -1)))


func _build_model() -> void:
	if variant == "profesor":
		sm = SnowmanModel.new().configure({"hat": "kep", "cape": true, "cape_color": Color("1d2f55"),
			"scarf_color": Color("e84a4a"), "body_color": Color("eaf6ff"), "glasses": true,
			"mustache": true, "bowtie": true, "ruler": true})
	else:
		sm = SnowmanModel.new().configure({"hat": "tac", "cape": true, "scarf_color": Color("8e2de2"), "body_color": Color("f2f6ff")})
	sm.scale = Vector3.ONE * 2.3
	model = sm
	add_child(sm)


func take_hit(dmg: int, dir: Vector3, opts := {}) -> void:
	var o := opts.duplicate()
	o.erase("slide")
	if o.get("freeze", false) and frozen_t <= 0.0:
		o.erase("freeze")
		frozen_t = 0.0
	super.take_hit(dmg, dir * 0.15, o)
	if not _enraged and hp < max_hp * 0.5 and alive:
		_enraged = true
		game.fx.float_text(global_position + Vector3(0, height + 1.0, 0), "SINAV ZAMANI!" if variant == "profesor" else "KIZDIM!", Color("ff7b7b"), 70)
		game.shake(0.5)
		Sfx.play("boss_horn")
		# Adil olsun: öfkelenince oyuncuya bir sıcak kakao ve bir güçlendirme fırlat
		var pp: Vector3 = game.player.global_position
		var away := (pp - global_position)
		away.y = 0
		away = away.normalized() if away.length() > 0.1 else Vector3.BACK
		game.spawn_pickup("cocoa", game.map.clamp_to_yard(pp + away * 2.5, 2.0), Vector3(0, 6, 0))
		game.spawn_pickup(Pickup.POWERUPS.pick_random(), game.map.clamp_to_yard(pp + away.rotated(Vector3.UP, 1.2) * 3.0, 2.0), Vector3(0, 6, 0))


func _think(delta: float) -> Vector3:
	var tp := to_player()
	var d := tp.length()
	if _attack == "":
		_cd -= delta
		if _cd <= 0.0:
			_begin_attack(d)
			return Vector3.ZERO
		if d > 6.0:
			return tp / d * speed * (1.3 if _enraged else 1.0)
		return Vector3.ZERO
	_at -= delta
	match _attack:
		"yelpaze":
			face_player()
			sm.arms_up = 1.0
			sm.wobble = 0.5
			if _at <= 0.0:
				_fan()
				_end_attack()
		"zipla":
			if _at > 1.0:
				face_player()
				sm.wobble = 1.0
			elif _at > 0.0:
				# havada: hedefe doğru süzül
				var k := 1.0 - _at / 1.0
				var p := _jump_from.lerp(_jump_to, k)
				global_position = Vector3(p.x, 0, p.z)
				sm.lift = sin(k * PI) * 2.0
				sm.wobble = 0.0
			else:
				sm.lift = 0.0
				_slam()
				_end_attack()
		"cagir":
			sm.arms_up = 1.0
			sm.wobble = 1.0
			if _at <= 0.0:
				_summon()
				_end_attack()
	return Vector3.ZERO


func _begin_attack(d: float) -> void:
	var order := ["yelpaze", "zipla", "yelpaze", "cagir"]
	_attack = order[_next % order.size()]
	_next += 1
	if _attack == "cagir" and game.enemies.size() > 7:
		_attack = "yelpaze"
	if _attack == "zipla" and d > 16.0:
		_attack = "yelpaze"
	match _attack:
		"yelpaze":
			_at = 0.7
		"zipla":
			_at = 1.0 + 1.0
			_jump_from = global_position
			_jump_to = game.map.clamp_to_yard(game.player.global_position, 2.0)
			game.fx.target_ring(_jump_to, 2.0, 3.2)
			Sfx.play("boss_jump")
		"cagir":
			_at = 0.9
			game.fx.float_text(global_position + Vector3(0, height + 0.8, 0), "Öğrencilerim, sınıfa!" if variant == "profesor" else "Askerlerim, gelin!", Color("e7c6ff"), 50)


func _end_attack() -> void:
	_attack = ""
	sm.arms_up = 0.0
	sm.wobble = 0.0
	_cd = randf_range(1.6, 2.4) * (0.7 if _enraged else 1.0)


func _fan() -> void:
	var count := 7 if _enraged else 5
	var origin := global_position + Vector3(0, 3.6, 0)
	var base := to_player()
	var dist := clampf(base.length(), 6.0, 15.0)
	base = base.normalized()
	for i in count:
		var ang := (i - (count - 1) * 0.5) * 0.2
		var dir := base.rotated(Vector3.UP, ang)
		var target := global_position + dir * dist + Vector3(0, 0.6, 0)
		game.throw_ball(origin, target, 9.5 if not _enraged else 10.5, false, {"damage": 1, "size": 1.5})
	Sfx.play("throw_big", 0.05)
	if variant == "profesor" and randf() < 0.35:
		game.fx.float_text(global_position + Vector3(0, height + 0.8, 0), ["Ödev yağmuru!", "Sözlü sınav!", "Tahtaya kalk!"].pick_random(), Color("cfeeff"), 46)


func _can_nav() -> bool:
	return false


func _slam() -> void:
	game.shake(0.9)
	game.fx.poof(global_position + Vector3(0, 0.5, 0), Color.WHITE, 3.0)
	for i in 12:
		var a := i * TAU / 12.0
		game.fx.splash(global_position + Vector3(cos(a) * 2.6, 0.1, sin(a) * 2.6), 1.4, true)
	Sfx.play("boss_slam")
	var pl := game.player
	var to := pl.global_position - global_position
	to.y = 0
	if to.length() < 3.4:
		pl.take_hit(1, to.normalized() if to.length() > 0.1 else Vector3.BACK)


func _summon() -> void:
	for i in 3:
		var a := randf() * TAU
		game.spawn_enemy_at("mini", global_position + Vector3(cos(a), 0, sin(a)) * 3.0)
	Sfx.play("summon")


func _animate(_delta: float, moving: float) -> void:
	sm.hop = clampf(moving, 0.0, 1.0) * 0.5


func _death_fx(dir: Vector3) -> void:
	sm.set_flash(false)
	var fx := game.fx
	var head := sm.head
	var hp_pos := head.global_position
	head.get_parent().remove_child(head)
	head.scale = Vector3.ONE * 2.3
	fx.debris(head, hp_pos, dir * 2.0 + Vector3(0, 9.0, 0), 3.0, 0.7)
	for i in 4:
		var chunk := MeshInstance3D.new()
		chunk.mesh = B.sphere_mesh(0.4, 12)
		chunk.material_override = B.mat(Color("f2f6ff"), 0.8)
		chunk.scale = Vector3.ONE * randf_range(1.2, 2.0)
		var a := randf() * TAU
		fx.debris(chunk, global_position + Vector3(0, 1.0 + i * 0.6, 0), Vector3(cos(a) * 5.0, 6.0, sin(a) * 5.0), 2.0, 0.5)
	fx.poof(global_position + Vector3(0, 1.5, 0), Color.WHITE, 3.5)
	fx.confetti(global_position + Vector3(0, 2.0, 0), 120)
	game.shake(1.0)
	if variant == "profesor":
		game.hud.banner("PROFESÖR YENİLDİ!", "Buzlar eriyor!", Color("ffe27a"), 2.0)
	else:
		game.hud.banner("KAR KRALI YENİLDİ!", "Bahçe yine senin!", Color("ffe27a"), 2.0)
	Sfx.play("boss_down")
	queue_free()
