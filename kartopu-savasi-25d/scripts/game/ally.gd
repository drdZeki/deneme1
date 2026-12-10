class_name Ally
extends Node3D
## Kardan Dost: oyuncunun yanında zıplayarak gezen, düşmanlara kartopu atan
## dost kardan adam. Bir süre sonra el sallayıp vedalaşır.
## Hikâyede bu, açılış sahnesinde çocukların yaptığı kardan adam PAMUK'tur.

var game: Game
var sm: SnowmanModel
var hp := 4
var life := 22.0
var alive := true
var _cd := 0.8
var _offset := Vector3(1.6, 0, 1.0)
var _t := 0.0
var _flash := 0.0


func setup(g: Game, pos: Vector3) -> Ally:
	game = g
	position = pos
	return self


func _ready() -> void:
	sm = SnowmanModel.new().configure({"angry": false, "hat": "bere", "hat_color": Color("4cc37a"), "scarf_color": Color("ffc93c"), "body_color": Color("fbfdff")})
	sm.scale = Vector3.ONE * 0.85
	add_child(sm)
	var l := B.label3d(self, "PAMUK", Vector3(0, 2.2, 0), 40, Color("bfffe8"), Color("1d6f5a"), true)
	l.no_depth_test = true
	game.fx.poof(global_position + Vector3(0, 0.8, 0), Color("bfffe8"), 1.5)


func hit_test(p: Vector3, r: float) -> bool:
	if not alive:
		return false
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() < 0.5 + r and p.y < 1.7


func take_hit(dmg: int, _dir: Vector3) -> void:
	hp -= dmg
	sm.hurt()
	sm.set_flash(true)
	_flash = 0.12
	if hp <= 0:
		_leave()


func _process(delta: float) -> void:
	if not alive:
		return
	_t += delta
	life -= delta
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0:
			sm.set_flash(false)
	if life <= 0.0 or not game.player.alive:
		_leave()
		return
	# Oyuncunun yanında dur
	_offset = Vector3(cos(_t * 0.4) * 1.9, 0, sin(_t * 0.4) * 1.9)
	var want := game.player.global_position + _offset
	var to := want - global_position
	to.y = 0
	var moving := to.length() > 0.4
	if moving:
		global_position += to.normalized() * minf(to.length(), 6.5 * delta)
	sm.hop = 1.0 if moving else 0.0
	# Kartopu at
	_cd -= delta
	var target: Node3D = null
	var bd := 14.0
	for e in game.enemies:
		if is_instance_valid(e) and e.is_targetable():
			var d := global_position.distance_to(e.global_position)
			if d < bd:
				bd = d
				target = e
	if target != null:
		var dir: Vector3 = target.global_position - global_position
		sm.rotation.y = atan2(-dir.x, -dir.z)
		if _cd <= 0.0:
			_cd = 0.85
			game.throw_ball(global_position + Vector3(0, 1.5, 0), target.aim_point(), 17.0, true, {"damage": 1})
			sm.arms_up = 1.0
			get_tree().create_timer(0.15).timeout.connect(func(): if is_instance_valid(sm): sm.arms_up = 0.0)
	elif moving:
		sm.rotation.y = atan2(-to.x, -to.z)


func _leave() -> void:
	if not alive:
		return
	alive = false
	game.allies.erase(self)
	game.fx.float_text(global_position + Vector3(0, 2.3, 0), "Hoşça kal!", Color("bfffe8"), 44)
	sm.arms_up = 1.0
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(func():
		game.fx.poof(global_position + Vector3(0, 0.8, 0), Color.WHITE, 1.5)
		queue_free())
