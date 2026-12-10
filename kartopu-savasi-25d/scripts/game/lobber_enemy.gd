class_name LobberEnemy
extends Enemy
## Topçu Kardan Adam: uzaktan dev kartopunu havaya kaldırır, yere kırmızı bir
## hedef halkası çıkar; halkadan çıkmazsan dev kartopu tepene iner!

var sm: SnowmanModel
var _cd := 2.5
var _windup := 0.0
var _target := Vector3.ZERO


func _init() -> void:
	kind = "lobber"
	hp = 3
	max_hp = 3
	speed = 1.8
	radius = 0.55
	height = 2.0
	score_value = 20
	star_drop = 3


func _build_model() -> void:
	sm = SnowmanModel.new().configure({
		"hat": "kova", "hat_color": Color("4a5a3a"), "scarf_color": Color("4cc37a"),
		"body_color": Color("f3f6ff"),
	})
	model = sm
	add_child(sm)
	sm.scale = Vector3.ONE * 1.12
	_cd = randf_range(1.5, 3.0)


func _think(delta: float) -> Vector3:
	var tp := to_player()
	var d := tp.length()
	_cd -= delta
	if _windup > 0.0:
		_windup -= delta
		face_player()
		sm.arms_up = 1.0
		sm.wobble = 0.4
		if _windup <= 0.0:
			_fire()
		return Vector3.ZERO
	if _cd <= 0.0 and d < 17.0 and can_see_player():
		_windup = 0.9
		var pl := game.player
		_target = pl.global_position + pl.get_velocity_h() * 0.9
		_target = game.map.clamp_to_yard(_target, 1.5)
		_target.y = 0
		game.fx.target_ring(_target, 0.9 + 1.25, 1.8)
		return Vector3.ZERO
	var want := Vector3.ZERO
	if d > 13.0:
		want = tp / d
	elif d < 8.0:
		want = -tp / maxf(d, 0.01)
	return want * speed


func _fire() -> void:
	sm.arms_up = 0.0
	sm.wobble = 0.0
	var origin := global_position + Vector3(0, 2.6, 0)
	var dist := Vector2(_target.x - origin.x, _target.z - origin.z).length()
	game.throw_ball(origin, _target, dist / 1.25, false, {"damage": 1, "size": 2.4, "splash": 1.8})
	Sfx.play("throw_big", 0.1, -2.0)
	_cd = randf_range(3.0, 4.5)


func _animate(_delta: float, moving: float) -> void:
	sm.hop = clampf(moving, 0.0, 1.0) * 0.6


func _death_fx(dir: Vector3) -> void:
	sm.set_flash(false)
	var head := sm.head
	var hp_pos := head.global_position
	head.get_parent().remove_child(head)
	head.scale = Vector3.ONE * 1.12
	game.fx.debris(head, hp_pos, dir * 2.0 + Vector3(randf_range(-1, 1), 7.5, randf_range(-1, 1)), 2.2, 0.35)
	game.fx.poof(global_position + Vector3(0, 1.0, 0), Color.WHITE, 2.0)
	game.fx.splash(global_position, 2.0, true)
	Sfx.play("break", 0.1)
	queue_free()
