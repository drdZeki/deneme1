class_name PenguinEnemy
extends Enemy
## Kaykaycı Penguen: paytak paytak yürür, "!" diye uyarır, sonra karnı üstünde
## hızla kayarak saldırır. Buzda daha da hızlıdır!

var state := "yuru"
var _st := 0.0
var _cool := 1.5
var _slide_dir := Vector3.ZERO
var _hit_done := false
var _body: Node3D
var _feet: Array[Node3D] = []
var _flippers: Array[Node3D] = []
var _alert: Label3D
var _meshes: Array[MeshInstance3D] = []
static var _flash_mat: StandardMaterial3D


func _init() -> void:
	kind = "penguin"
	hp = 1
	max_hp = 1
	speed = 3.0
	radius = 0.4
	height = 1.2
	score_value = 12
	star_drop = 1


func _pm(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE, opts := {}) -> MeshInstance3D:
	var o := {"rim": 0.3}
	o.merge(opts, true)
	var mi := B.add(parent, mesh, B.mat(color, 0.6, o), pos, rot, scl)
	_meshes.append(mi)
	return mi


func _build_model() -> void:
	model = Node3D.new()
	add_child(model)
	B.blob_shadow(model, 1.0)
	_body = Node3D.new()
	_body.position.y = 0.0
	model.add_child(_body)
	var dark := Color("263045")
	var orange := Color("ff9a2a")
	_pm(_body, B.sphere_mesh(0.38, 18), dark, Vector3(0, 0.52, 0), Vector3.ZERO, Vector3(1, 1.3, 0.95))
	_pm(_body, B.sphere_mesh(0.3, 16), Color("fbfbff"), Vector3(0, 0.48, -0.12), Vector3.ZERO, Vector3(1, 1.25, 0.9))
	_pm(_body, B.sphere_mesh(0.27, 16), dark, Vector3(0, 1.0, -0.02))
	_pm(_body, B.sphere_mesh(0.2, 14), Color("fbfbff"), Vector3(0, 0.97, -0.12), Vector3.ZERO, Vector3(1.1, 0.9, 0.8))
	for side in [-1, 1]:
		_pm(_body, B.sphere_mesh(0.06, 8), Color.WHITE, Vector3(0.09 * side, 1.04, -0.24))
		_pm(_body, B.sphere_mesh(0.035, 6), Color("111111"), Vector3(0.09 * side, 1.04, -0.29), Vector3.ZERO, Vector3.ONE, {"rim": 0.0})
		_pm(_body, B.sphere_mesh(0.045, 6), Color("ff9fb0"), Vector3(0.17 * side, 0.94, -0.2), Vector3.ZERO, Vector3(1, 0.6, 0.5), {"rim": 0.0})
	_pm(_body, B.cyl_mesh(0.0, 0.07, 0.18, 8), orange, Vector3(0, 0.95, -0.32), Vector3(-95, 0, 0))
	# Kırmızı minik bere
	_pm(_body, B.sphere_mesh(0.22, 12, true), Color("e84a4a"), Vector3(0, 1.1, 0), Vector3(-10, 0, 0))
	_pm(_body, B.sphere_mesh(0.07, 8), Color.WHITE, Vector3(0, 1.33, 0.03))
	for side in [-1, 1]:
		var fl := Node3D.new()
		fl.position = Vector3(0.36 * side, 0.7, 0)
		_body.add_child(fl)
		_pm(fl, B.sphere_mesh(0.16, 10), dark, Vector3(0.03 * side, -0.15, 0), Vector3.ZERO, Vector3(0.35, 1.1, 0.7))
		_flippers.append(fl)
		var ft := Node3D.new()
		ft.position = Vector3(0.14 * side, 0.05, -0.08)
		_body.add_child(ft)
		_pm(ft, B.sphere_mesh(0.1, 8), orange, Vector3(0, 0, -0.04), Vector3.ZERO, Vector3(1, 0.4, 1.5))
		_feet.append(ft)
	_alert = B.label3d(self, "!", Vector3(0, 1.9, 0), 120, Color("ffde3d"), Color("b33a1a"), true)
	_alert.no_depth_test = true
	_alert.visible = false


func set_flash(on: bool) -> void:
	if _flash_mat == null:
		_flash_mat = B.mat(Color(1, 1, 1, 0.7), 1.0, {"unshaded": true, "alpha": 0.7})
	for mi in _meshes:
		mi.material_overlay = _flash_mat if on else null


func _set_flash(on: bool) -> void:
	set_flash(on)


func _can_nav() -> bool:
	return state == "yuru"


func _think(delta: float) -> Vector3:
	var tp := to_player()
	var d := tp.length()
	_st -= delta
	_cool -= delta
	match state:
		"yuru":
			accel = 18.0
			if d < 9.0 and _cool <= 0.0 and can_see_player():
				state = "uyari"
				_st = 0.6
				_alert.visible = true
				Sfx.play("penguin", 0.1)
				return Vector3.ZERO
			return tp / maxf(d, 0.01) * speed
		"uyari":
			face_player()
			if _st <= 0.0:
				state = "kay"
				_st = 1.0
				_alert.visible = false
				_slide_dir = tp / maxf(d, 0.01)
				_hit_done = false
				var sp := 13.0 if game.map.is_on_ice(global_position) else 10.0
				_hvel = _slide_dir * sp
				Sfx.play("slide", 0.1)
			return Vector3.ZERO
		"kay":
			accel = 4.0
			facing = _slide_dir
			if not _hit_done and d < radius + 0.6:
				_hit_done = true
				game.player.take_hit(1, _slide_dir)
			if fmod(_st, 0.08) < delta:
				game.fx.snow_spray(global_position, -_slide_dir)
			if _st <= 0.0 or get_slide_collision_count() > 0:
				state = "kalk"
				_st = 0.8
			return _slide_dir * 9.0 * clampf(_st, 0.0, 1.0)
		"kalk":
			accel = 20.0
			if _st <= 0.0:
				state = "yuru"
				_cool = randf_range(1.8, 3.0)
			return Vector3.ZERO
	return Vector3.ZERO


func _animate(delta: float, moving: float) -> void:
	var t := _anim_t
	var target_x := 0.0
	var target_y := 0.0
	if state == "kay":
		target_x = -1.35
		target_y = 0.32
		for f in _flippers:
			f.rotation.z = lerpf(f.rotation.z, 0.0, 0.3)
			f.rotation.x = -1.2
	elif state == "uyari":
		_body.position.y = absf(sin(t * 20.0)) * 0.05
		for i in 2:
			_flippers[i].rotation.z = sin(t * 30.0) * 0.6 * (1 if i == 0 else -1) + (0.6 if i == 0 else -0.6)
	else:
		_body.rotation.z = sin(t * 9.0) * 0.18 * clampf(moving, 0.2, 1.0)
		for i in 2:
			_feet[i].position.y = 0.05 + maxf(0.0, sin(t * 9.0 + i * PI)) * 0.08 * moving
			_flippers[i].rotation.z = sin(t * 9.0) * 0.3 * moving
			_flippers[i].rotation.x = 0.0
	_body.rotation.x = lerpf(_body.rotation.x, target_x, 1.0 - exp(-14.0 * delta))
	_body.position.y = lerpf(_body.position.y, target_y, 1.0 - exp(-14.0 * delta))


func _death_fx(dir: Vector3) -> void:
	set_flash(false)
	_alert.visible = false
	# Penguen fırlayıp döne döne uçar, sonra puf!
	var body := _body
	var p := body.global_position
	body.get_parent().remove_child(body)
	game.fx.debris(body, p, dir * 4.0 + Vector3(0, 8.0, 0), 1.3, 0.0)
	game.fx.poof(global_position + Vector3(0, 0.6, 0), Color.WHITE, 1.0)
	game.fx.float_text(global_position + Vector3(0, 1.8, 0), "Vak!", Color("ffde3d"), 46)
	Sfx.play("penguin", 0.2)
	queue_free()
