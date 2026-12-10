class_name KidEnemy
extends Enemy
## Rakip Takım Çocuğu: mesafesini korur, yana kayar, nişan alıp kartopu atar.
## Yenilince ellerini kaldırıp beyaz bayrak sallar: "Pes ettim!"

var km: KidModel
var _throw_cd := 2.0
var _aim_t := 0.0
var _strafe := 1.0
var _strafe_t := 0.0
var _flag: Node3D


func _init() -> void:
	kind = "kid"
	hp = 3
	max_hp = 3
	speed = 3.3
	radius = 0.42
	height = 1.8
	score_value = 15
	star_drop = 2


func _build_model() -> void:
	var coats := [Color("d93a3a"), Color("e8553a"), Color("c8325a"), Color("7a3ad9")]
	var hats := ["bere", "kulakli", "bere"]
	var hair := [Color("2b1d14"), Color("6b3e26"), Color("c98d4a"), Color("1d1d1d")]
	var skins := [Color("ffd2b0"), Color("f1c09a"), Color("c99169"), Color("ffe0c8")]
	km = KidModel.new().configure({
		"coat_color": coats.pick_random(),
		"hat_type": hats.pick_random(),
		"hat_color": Color("2b2b38"),
		"scarf_color": Color("f2f2f2"),
		"mitten_color": Color("2b2b38"),
		"hair_color": hair.pick_random(),
		"skin_color": skins.pick_random(),
		"angry": true,
	})
	model = km
	add_child(km)
	_throw_cd = randf_range(1.2, 2.5)


func _think(delta: float) -> Vector3:
	var tp := to_player()
	var d := tp.length()
	var dir := tp / maxf(d, 0.01)
	_throw_cd -= delta
	if _aim_t > 0.0:
		_aim_t -= delta
		face_player()
		km.charge = clampf(1.0 - _aim_t / 0.55, 0.0, 1.0)
		if _aim_t <= 0.0:
			km.charge = 0.0
			_throw()
		return Vector3.ZERO
	if _throw_cd <= 0.0 and d < 14.0 and can_see_player():
		_aim_t = 0.55
		return Vector3.ZERO
	var want := Vector3.ZERO
	if d > 10.0:
		want = dir
	elif d < 6.5:
		want = -dir
	_strafe_t -= delta
	if _strafe_t <= 0.0:
		_strafe_t = randf_range(1.2, 2.8)
		_strafe = -_strafe
	want += Vector3(-dir.z, 0, dir.x) * _strafe * 0.7
	var p := global_position
	if absf(p.x) > 27.0 or p.z > 20.0 or p.z < -17.0:
		want += Vector3(-p.x, 0, -p.z).normalized() * 1.5
	if want.length() < 0.1:
		return Vector3.ZERO
	return want.normalized() * speed


func _throw() -> void:
	var pl := game.player
	var err := Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.7, 0.7))
	var target := pl.aim_point() + pl.get_velocity_h() * 0.4 + err
	var speed_h := 11.5 + minf(game.wave * 0.4, 4.0)
	game.throw_ball(global_position + Vector3(0, 1.45, 0) + facing * 0.35, target, speed_h, false, {"damage": 1})
	km.play_throw()
	Sfx.play("throw", 0.15, -4.0)
	_throw_cd = randf_range(1.8, 3.0) * maxf(0.55, 1.0 - game.wave * 0.04)


func _animate(_delta: float, moving: float) -> void:
	km.walk = moving


func _death_fx(_dir: Vector3) -> void:
	km.set_flash(false)
	km.walk = 0.0
	km.charge = 0.0
	km.cheer = 1.0
	# Beyaz bayrak
	_flag = Node3D.new()
	_flag.position = Vector3(0, -0.45, 0)
	km.arm_r.add_child(_flag)
	B.add(_flag, B.cyl_mesh(0.02, 0.02, 0.9, 6), B.mat(Color("8a5a3c")), Vector3(0, -0.3, 0))
	B.add(_flag, B.box_mesh(Vector3(0.02, 0.3, 0.42)), B.mat(Color.WHITE, 0.9), Vector3(0, -0.6, -0.22))
	var lines := ["Pes ettim!", "Tamam tamam!", "Teslim!", "Yenildim!", "Mola!"]
	game.fx.float_text(global_position + Vector3(0, 2.4, 0), lines.pick_random(), Color.WHITE, 46)
	Sfx.play("surrender", 0.1)
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(func():
		game.fx.poof(global_position + Vector3(0, 0.9, 0), Color.WHITE, 1.5)
		queue_free())
