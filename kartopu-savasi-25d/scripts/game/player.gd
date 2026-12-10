class_name Player
extends CharacterBody3D
## Oyuncu: serbest dolaşır, kartopu atar (otomatik nişan + basılı tutunca dev atış),
## kayarak kaçar, dururken yerden kar toplayıp yeni kartopu yapar.

signal hp_changed(hp: int, max_hp: int)
signal ammo_changed(ammo: int, max_ammo: int)
signal died

const SPEED := 6.3
const ACCEL := 45.0
const ICE_ACCEL := 6.0
const DASH_SPEED := 15.0
const DASH_TIME := 0.3
const DASH_CD := 1.0
const MAX_AMMO := 10
const THROW_CD := 0.2
const CHARGE_DELAY := 0.2
const CHARGE_TIME := 0.65
const AIM_RANGE := 17.0

var game: Game
var model: KidModel
var hp := 5
var max_hp := 5
var ammo := MAX_AMMO
var alive := true
var invuln := 0.0
var facing := Vector3(0, 0, -1)
## Etkin güçlendirmeler: ad -> kalan süre
var buffs: Dictionary = {}

var dash_t := 0.0
var dash_cd := 0.0
var _dash_dir := Vector3.ZERO
var _dash_hits: Array = []
var _hvel := Vector3.ZERO
var _ammo_acc := 0.0
var _throw_cd := 0.0
var _charging := false
var _charge_t := 0.0
var _still_t := 0.0
var _step_t := 0.0
var _breath_t := 1.0
var _on_ice := false
var _near_pile := false
var _bot_t := 0.0
var _bot_throw_t := 0.0
var _bot_charge := false
var _bot_stuck := 0.0
var _bot_side_t := 0.0
var _bot_side := 1.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.38
	sh.height = 1.5
	cs.shape = sh
	cs.position.y = 0.75
	add_child(cs)
	model = KidModel.new().configure(GameState.player_cfg())
	add_child(model)


func is_targetable() -> bool:
	return alive


func aim_point() -> Vector3:
	return global_position + Vector3(0, 0.9, 0)


func hit_test(p: Vector3, r: float) -> bool:
	if not alive:
		return false
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	return d < 0.45 + r and p.y < 1.75 and p.y > -0.2


func _physics_process(delta: float) -> void:
	if not alive:
		model.walk = 0.0
		return
	_tick_buffs(delta)
	var input := _bot_input(delta) if GameState.bot else Inp.move()
	var dir := Vector3(input.x, 0, input.y)
	_on_ice = game.map.is_on_ice(global_position)
	var spd := SPEED * (1.4 if buffs.has("speed") else 1.0)
	if _charging:
		spd *= 0.75

	# Kayma (dash)
	dash_cd -= delta
	if Inp.take_pressed("dash") and dash_cd <= 0.0:
		_start_dash(dir)
	if dash_t > 0.0:
		dash_t -= delta
		var k := clampf(dash_t / DASH_TIME, 0.0, 1.0)
		_hvel = _dash_dir * DASH_SPEED * (0.45 + 0.55 * k)
		_dash_knock()
		if fmod(dash_t, 0.05) < delta:
			game.fx.snow_spray(global_position, -_dash_dir)
	else:
		var acc := ICE_ACCEL if _on_ice else ACCEL
		_hvel = _hvel.move_toward(dir * spd, acc * delta)
	velocity = _hvel
	move_and_slide()
	_hvel = Vector3(velocity.x, 0, velocity.z)
	position.y = 0.0

	# Yön
	if dir.length() > 0.15 and not _charging and _throw_cd < THROW_CD * 0.5:
		facing = dir.normalized()
	elif dash_t > 0.0:
		facing = _dash_dir
	var yaw := atan2(-facing.x, -facing.z)
	model.rotation.y = lerp_angle(model.rotation.y, yaw, 1.0 - exp(-16.0 * delta))
	var hs := _hvel.length()
	model.walk = hs / SPEED if not (_on_ice and dir.length() < 0.2) else 0.0
	model.cheer = 0.55 if (_on_ice and hs > 2.0 and dir.length() < 0.2) else 0.0

	_handle_throw(delta)
	_handle_ammo(delta, hs)
	_effects(delta, hs)

	# Dokunulmazlık yanıp sönmesi
	if invuln > 0.0:
		invuln -= delta
		model.visible = fmod(invuln, 0.16) > 0.06 or invuln <= 0.0
	else:
		model.visible = true


func _tick_buffs(delta: float) -> void:
	for k in buffs.keys():
		buffs[k] -= delta
		if buffs[k] <= 0.0:
			buffs.erase(k)


func _start_dash(dir: Vector3) -> void:
	dash_t = DASH_TIME
	dash_cd = DASH_CD
	_dash_dir = dir.normalized() if dir.length() > 0.2 else facing
	_dash_hits.clear()
	model.bounce(0.5)
	Sfx.play("dash", 0.1)


func _dash_knock() -> void:
	# Kayarken çarptığın kardan adamları devirirsin!
	for e in game.enemies:
		if not is_instance_valid(e) or e in _dash_hits or not e.is_targetable():
			continue
		if e.global_position.distance_to(global_position) < 1.3:
			_dash_hits.append(e)
			e.take_hit(1, _dash_dir, {"slide": true})

# ------------------------------------------------------------------ atış

func _handle_throw(delta: float) -> void:
	_throw_cd -= delta
	if Inp.take_pressed("throw"):
		_charging = true
		_charge_t = 0.0
	if _charging:
		_charge_t += delta
		var c := clampf((_charge_t - CHARGE_DELAY) / CHARGE_TIME, 0.0, 1.0)
		model.charge = c
		if c > 0.0:
			var t := find_target(AIM_RANGE)
			if t != null:
				var to: Vector3 = t.global_position - global_position
				to.y = 0
				if to.length() > 0.1:
					facing = to.normalized()
		var released := Inp.take_released("throw") or not Inp.held("throw")
		if GameState.bot:
			released = not _bot_charge or c >= 1.0
		if released:
			_charging = false
			model.charge = 0.0
			throw_ball(c >= 1.0)


func throw_ball(big: bool) -> void:
	if _throw_cd > 0.0 and not big:
		return
	if ammo <= 0:
		game.fx.float_text(global_position + Vector3(0, 2.2, 0), "Kar bitti! Dur ve topla", Color("9fd3ff"), 44)
		Sfx.play("empty")
		return
	ammo -= 1
	ammo_changed.emit(ammo, MAX_AMMO)
	_throw_cd = THROW_CD
	var target := find_target(AIM_RANGE)
	var origin := global_position + Vector3(0, 1.4, 0)
	var speed := 19.0
	var aim: Vector3
	if target != null:
		aim = target.aim_point()
		var flight := origin.distance_to(aim) / speed
		aim += target.get_velocity_h() * flight * 0.8
	else:
		aim = global_position + facing * 12.0 + Vector3(0, 0.2, 0)
	var flat := aim - global_position
	flat.y = 0
	if flat.length() > 0.1:
		facing = flat.normalized()
		model.rotation.y = atan2(-facing.x, -facing.z)
	origin += facing * 0.35
	var opts := {"damage": 1, "size": 1.0}
	if big:
		opts = {"damage": 3, "size": 2.0, "splash": 2.6}
		speed = 16.0
		game.shake(0.25)
	elif buffs.has("giant"):
		opts = {"damage": 2, "size": 1.7, "splash": 2.0}
	if buffs.has("ice"):
		opts["freeze"] = true
	game.throw_ball(origin, aim, speed, true, opts)
	if buffs.has("triple"):
		for ang in [-0.26, 0.26]:
			var rel := aim - global_position
			rel = rel.rotated(Vector3.UP, ang)
			game.throw_ball(origin, global_position + rel, speed, true, opts)
	model.play_throw()
	Sfx.play("throw_big" if big else "throw", 0.12)


func find_target(max_d: float) -> Node3D:
	var best: Node3D = null
	var best_score := INF
	var mv := Inp.move()
	var pref := Vector3(mv.x, 0, mv.y).normalized() if mv.length() > 0.3 else facing
	for e in game.enemies:
		if not is_instance_valid(e) or not e.is_targetable():
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0
		var d := to.length()
		if d > max_d or d < 0.01:
			continue
		# Duvarın arkasındaki düşmana nişan alma (okulun içinde)
		if not game.map.can_see(global_position, e.global_position):
			continue
		var ang := pref.angle_to(to / d)
		var score := d * (1.0 + ang * 0.8)
		if score < best_score:
			best_score = score
			best = e
	if best == null:
		# Yakında düşman yoksa etkileşimli eşyalar (dolap, piyano, davul...) hedeflenir
		best = game.map.find_prop_target(global_position, pref, 9.0)
	return best


func get_velocity_h() -> Vector3:
	return _hvel

# ------------------------------------------------------------------ cephane

func _handle_ammo(delta: float, hs: float) -> void:
	var pile := game.map.nearest_snow_pile(global_position)
	_near_pile = pile.distance_to(global_position) < 2.8
	var rate := 0.8
	var crouching := false
	if _near_pile:
		rate = 10.0
	elif hs < 0.4 and not _charging and _throw_cd < 0.0 and dash_t <= 0.0:
		_still_t += delta
		if _still_t > 0.3:
			rate = 3.5
			crouching = true
	else:
		_still_t = 0.0
	if ammo < MAX_AMMO:
		_ammo_acc += rate * delta
		while _ammo_acc >= 1.0 and ammo < MAX_AMMO:
			_ammo_acc -= 1.0
			ammo += 1
			ammo_changed.emit(ammo, MAX_AMMO)
			if crouching or _near_pile:
				Sfx.play("pack", 0.15, -6.0)
				game.fx.sparkle(global_position + facing * 0.4 + Vector3(0, 0.3, 0), Color.WHITE, 3)
	else:
		_ammo_acc = 0.0
		crouching = false
	model.crouch = 1.0 if crouching else 0.0

# ------------------------------------------------------------------ hasar

func take_hit(dmg: int, from_dir: Vector3, _opts := {}) -> bool:
	if not alive or invuln > 0.0 or dash_t > 0.0:
		return false
	if buffs.has("shield"):
		buffs.erase("shield")
		invuln = 0.6
		game.fx.float_text(global_position + Vector3(0, 2.2, 0), "Kalkan!", Color("9fe8ff"), 52)
		game.fx.poof(global_position + Vector3(0, 1, 0), Color("bfefff"), 1.2)
		Sfx.play("shield")
		return true
	hp = maxi(hp - dmg, 0)
	hp_changed.emit(hp, max_hp)
	invuln = 1.3
	model.hurt()
	GameState.buzz(70)
	var fd := from_dir
	fd.y = 0
	_hvel += fd.normalized() * 7.0
	game.shake(0.55)
	game.fx.float_text(global_position + Vector3(0, 2.1, 0), ["Ay!", "Brrr!", "Üşüdüm!", "Hey!"].pick_random(), Color("ff7b7b"), 56)
	Sfx.play("hurt", 0.1)
	if hp <= 0:
		_die()
	return true


func heal(n: int) -> void:
	hp = mini(hp + n, max_hp)
	hp_changed.emit(hp, max_hp)


func refill_ammo() -> void:
	ammo = MAX_AMMO
	ammo_changed.emit(ammo, MAX_AMMO)


func _die() -> void:
	alive = false
	model.walk = 0.0
	model.crouch = 0.0
	var tw := create_tween()
	tw.tween_property(model, "rotation:x", deg_to_rad(80), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	game.fx.poof(global_position + Vector3(0, 0.6, 0), Color.WHITE, 2.0)
	died.emit()

# ------------------------------------------------------------------ efektler

func _effects(delta: float, hs: float) -> void:
	# Karda ayak izleri
	if hs > 1.0 and not _on_ice and dash_t <= 0.0:
		_step_t -= delta * hs
		if _step_t <= 0.0:
			_step_t = 2.2
			game.fx.footprint(global_position, facing)
	# Soğukta nefes buharı
	_breath_t -= delta
	if _breath_t <= 0.0:
		_breath_t = randf_range(1.6, 2.6)
		game.fx.breath(global_position + facing * 0.6 + Vector3(0, 1.4, 0), facing)

# ------------------------------------------------------------------ test botu

func _bot_input(delta: float) -> Vector2:
	_bot_t += delta
	_bot_throw_t -= delta
	var mv := Vector2(sin(_bot_t * 0.5), cos(_bot_t * 0.37)) * 0.7
	var t := find_target(AIM_RANGE)
	var inside := game.mode == "school"
	if inside and (t == null or t is SchoolProp):
		# Okulun içinde: hedef noktaya (sınıf kapısı, spor salonu, çıkış) kapılardan geçerek yürü
		var goal: Variant = game.map.goal_point()
		if goal != null:
			var nt: Vector3 = game.map.nav_target(global_position, goal)
			var tg := nt - global_position
			if tg.length() > 0.5:
				mv = Vector2(tg.x, tg.z).normalized()
	elif game.state == "school_open":
		# Bahçede zil çaldı: okulun kapısına yürü
		var dg: Variant = game.map.goal_point()
		if dg != null:
			var tg2: Vector3 = (dg as Vector3) + Vector3(0, 0, -1.5) - global_position
			return _bot_unstick(delta, Vector2(tg2.x, tg2.z).normalized())
	if t != null:
		var to: Vector3 = t.global_position - global_position
		var d := to.length()
		var dir2 := Vector2(to.x, to.z).normalized()
		if d < 5.0:
			mv = -dir2
		elif d > 12.0:
			mv = dir2
		else:
			mv = Vector2(-dir2.y, dir2.x) * (1.0 if sin(_bot_t * 0.3) > 0 else -1.0) * 0.8
		if _bot_throw_t <= 0.0 and not _charging and ammo > 0:
			_bot_throw_t = randf_range(0.3, 0.7)
			_bot_charge = randf() < 0.15
			Inp.press("throw")
			Inp.release("throw")
			Inp._released["throw"] = false
			Inp._held["throw"] = _bot_charge
	if ammo < 2 and not (inside and t != null and not (t is SchoolProp)):
		var pp := game.map.nearest_snow_pile(global_position)
		var pile := game.map.nav_target(global_position, pp) - global_position
		mv = Vector2(pile.x, pile.z).normalized()
	if randf() < delta * (0.1 if inside else 0.3):
		Inp.press("dash")
		Inp.release("dash")
	# Sınırdan uzak dur
	var p := global_position
	var r: Rect2 = game.map.play_rect.grow(-3.0)
	if not inside and not r.has_point(Vector2(p.x, p.z)):
		var c := r.get_center()
		mv = (mv + Vector2(c.x - p.x, c.y - p.z).normalized() * 1.5).normalized()
	return _bot_unstick(delta, mv.limit_length(1.0))


## Bot bir engele (ağaç, sıra, duvar) takılırsa bir süre yana kayarak dolaşır
func _bot_unstick(delta: float, mv: Vector2) -> Vector2:
	if mv.length() > 0.5 and _hvel.length() < 0.8 and dash_t <= 0.0:
		_bot_stuck += delta
	else:
		_bot_stuck = maxf(_bot_stuck - delta, 0.0)
	if _bot_stuck > 0.5:
		_bot_stuck = 0.0
		_bot_side_t = randf_range(0.6, 1.2)
		_bot_side = 1.0 if randf() < 0.5 else -1.0
	if _bot_side_t > 0.0:
		_bot_side_t -= delta
		return (Vector2(-mv.y, mv.x) * _bot_side + mv * 0.2).normalized()
	return mv
