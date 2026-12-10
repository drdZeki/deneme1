class_name Enemy
extends CharacterBody3D
## Tüm düşmanların ortak temeli: hareket, birbirinden ayrışma, buzda kayma,
## donma, sersemleme, can noktaları, vurulma parlaması, karda belirme animasyonu.

var game: Game
var kind := "enemy"
var hp := 2
var max_hp := 2
var speed := 3.0
var accel := 18.0
var radius := 0.45
var height := 1.6
var score_value := 10
var star_drop := 1
var alive := true
var frozen_t := 0.0
var stun_t := 0.0
var spawn_t := 0.7
var model: Node3D
var facing := Vector3(0, 0, 1)

var _hvel := Vector3.ZERO
var _knock := Vector3.ZERO
var _pips: Node3D
var _pip_meshes: Array[MeshInstance3D] = []
var _ice: MeshInstance3D
var _flash_t := 0.0
var _anim_t := 0.0
var _stars: Node3D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = radius * 0.85
	sh.height = maxf(height, radius * 2.0)
	cs.shape = sh
	cs.position.y = height * 0.5
	add_child(cs)
	_build_model()
	_build_pips()
	# Karın içinden belirme
	model.scale = Vector3(1.0, 0.05, 1.0)
	model.position.y = -0.3
	var tw := create_tween()
	tw.tween_property(model, "position:y", 0.0, spawn_t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(model, "scale", Vector3.ONE, spawn_t).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	game.fx.poof(global_position + Vector3(0, 0.3, 0), Color.WHITE, 1.2)


## Alt sınıflar modeli kurar
func _build_model() -> void:
	model = Node3D.new()
	add_child(model)


## Alt sınıflar: istenen yatay hızı döndürür
func _think(_delta: float) -> Vector3:
	return Vector3.ZERO


## Alt sınıflar: modeli canlandırır
func _animate(_delta: float, _moving: float) -> void:
	pass


func is_targetable() -> bool:
	return alive and spawn_t <= 0.25


func aim_point() -> Vector3:
	return global_position + Vector3(0, height * 0.55, 0)


func get_velocity_h() -> Vector3:
	return _hvel


func hit_test(p: Vector3, r: float) -> bool:
	if not alive:
		return false
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	return d < radius + r and p.y < height + 0.1 and p.y > -0.2


func to_player() -> Vector3:
	var v := game.player.global_position - global_position
	v.y = 0
	return v


func _physics_process(delta: float) -> void:
	if not alive:
		return
	_anim_t += delta
	if spawn_t > 0.0:
		spawn_t -= delta
		return
	var desire := Vector3.ZERO
	if frozen_t > 0.0:
		frozen_t -= delta
		if frozen_t <= 0.0:
			_unfreeze()
	elif stun_t > 0.0:
		stun_t -= delta
		if _stars:
			_stars.rotation.y += delta * 6.0
			if stun_t <= 0.0:
				_stars.queue_free()
				_stars = null
	elif game.player.alive:
		desire = _apply_nav(_think(delta))
	else:
		desire = _wander()
	# Diğer düşmanlardan ayrış
	var sep := Vector3.ZERO
	for e in game.enemies:
		if e == self or not is_instance_valid(e):
			continue
		var d: Vector3 = global_position - e.global_position
		d.y = 0
		var l := d.length()
		var min_d: float = radius + e.radius + 0.2
		if l < min_d and l > 0.001:
			sep += d / l * (min_d - l) * 6.0
	var on_ice := game.map.is_on_ice(global_position)
	var a := accel * (0.25 if on_ice else 1.0)
	_hvel = _hvel.move_toward(desire, a * delta)
	velocity = _hvel + _knock + sep
	move_and_slide()
	_knock = _knock.move_toward(Vector3.ZERO, (6.0 if on_ice else 14.0) * delta)
	position.y = 0.0
	if desire.length() > 0.2:
		facing = facing.slerp(desire.normalized(), 1.0 - exp(-10.0 * delta)).normalized()
	model.rotation.y = atan2(-facing.x, -facing.z)
	if frozen_t <= 0.0:
		_animate(delta, _hvel.length() / maxf(speed, 0.1))
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			_set_flash(false)


func _wander() -> Vector3:
	# Oyuncu yenildiyse etrafta sevinçle dolanırlar
	return Vector3(sin(_anim_t * 0.7 + position.x), 0, cos(_anim_t * 0.5 + position.z)) * speed * 0.3


## Duvarlı haritalarda (okulun içi) oyuncu başka bir odadaysa kapılardan dolaşarak yürür.
func _apply_nav(desire: Vector3) -> Vector3:
	if not _can_nav():
		return desire
	var pp := game.player.global_position
	if game.map.same_zone(global_position, pp):
		return desire
	var to := game.map.nav_target(global_position, pp) - global_position
	to.y = 0
	if to.length() < 0.05:
		return desire
	return to.normalized() * speed


## Alt sınıflar: bu an yol bulma ile yönlendirilebilir mi (ör. kayarken değil)
func _can_nav() -> bool:
	return true


## Aynı oda/bölgede mi? (duvarın arkasındaki oyuncuya kartopu atılmaz)
func can_see_player() -> bool:
	return game.map.can_see(global_position, game.player.global_position)


func face_player() -> void:
	var tp := to_player()
	if tp.length() > 0.1:
		facing = tp.normalized()

# ------------------------------------------------------------------ hasar

func take_hit(dmg: int, dir: Vector3, opts := {}) -> void:
	if not alive:
		return
	hp -= dmg
	_knock += dir * (7.0 if opts.get("slide", false) else 4.5)
	_flash_t = 0.12
	_set_flash(true)
	_update_pips()
	game.on_enemy_hit(self, dmg)
	if hp <= 0:
		die(dir)
		return
	if opts.get("freeze", false):
		freeze(3.0)
	elif opts.get("slide", false):
		stun(1.2)
	if model.has_method("hurt"):
		model.hurt()
	Sfx.play("hit", 0.15)


func freeze(t: float) -> void:
	if frozen_t <= 0.0:
		game.fx.float_text(global_position + Vector3(0, height + 0.6, 0), "Dondu!", Color("9fe8ff"), 48)
		Sfx.play("freeze")
	frozen_t = t
	_hvel = Vector3.ZERO
	if _ice == null:
		_ice = B.add(self, B.box_mesh(Vector3(radius * 2.4, height + 0.3, radius * 2.4)),
			B.mat(Color("bfefff"), 0.05, {"alpha": 0.45, "spec": 0.9}), Vector3(0, (height + 0.3) * 0.5, 0), Vector3(0, 20, 0))
		_ice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ice.visible = true


func _unfreeze() -> void:
	if _ice:
		_ice.visible = false
	game.fx.splash(global_position + Vector3(0, height * 0.5, 0), 1.2)
	game.fx.sparkle(global_position + Vector3(0, height * 0.5, 0), Color("9fe8ff"), 8)


func stun(t: float) -> void:
	stun_t = t
	if _stars == null:
		_stars = Node3D.new()
		_stars.position.y = height + 0.25
		add_child(_stars)
		for i in 3:
			var a := i * TAU / 3.0
			var st := B.add(_stars, B.sphere_mesh(0.07, 6), B.mat(Color("ffd84d"), 0.4, {"emit": 1.0}), Vector3(cos(a) * 0.4, 0, sin(a) * 0.4))
			st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func die(dir: Vector3) -> void:
	alive = false
	collision_layer = 0
	if _ice:
		_ice.visible = false
	if _pips:
		_pips.visible = false
	game.on_enemy_killed(self)
	_death_fx(dir)


## Alt sınıflar özel ölüm efekti yapabilir
func _death_fx(_dir: Vector3) -> void:
	game.fx.poof(global_position + Vector3(0, height * 0.5, 0), Color.WHITE, 1.5)
	queue_free()


func _set_flash(on: bool) -> void:
	if model.has_method("set_flash"):
		model.set_flash(on)

# ------------------------------------------------------------------ can noktaları

func _build_pips() -> void:
	if max_hp <= 1 or max_hp > 8:
		return
	_pips = Node3D.new()
	_pips.position.y = height + 0.35
	add_child(_pips)
	for i in max_hp:
		var x := (i - (max_hp - 1) * 0.5) * 0.2
		var pm := B.add(_pips, B.sphere_mesh(0.07, 8), B.mat(Color("ff5d5d"), 0.5, {"unshaded": true}), Vector3(x, 0, 0))
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pip_meshes.append(pm)
	_pips.visible = false


func _update_pips() -> void:
	if _pips == null:
		return
	_pips.visible = true
	for i in _pip_meshes.size():
		_pip_meshes[i].material_override = B.mat(Color("ff5d5d") if i < hp else Color("5a6478"), 0.5, {"unshaded": true})
