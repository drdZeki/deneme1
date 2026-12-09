class_name SnowmanEnemy
extends Enemy
## Yaramaz Kardan Adam: zıplaya zıplaya yaklaşır, yanına gelince gövdesiyle çarpar.
## Yenilince kafası havaya uçar, havuç burnu fırlar!

var sm: SnowmanModel
var variant := "normal"  # normal, buz, mini
var _attack_cd := 0.5
var _windup := 0.0


func _init() -> void:
	kind = "snowman"
	hp = 2
	max_hp = 2
	speed = 2.7
	radius = 0.5
	height = 1.9
	score_value = 10


func set_variant(v: String) -> SnowmanEnemy:
	variant = v
	match v:
		"buz":
			hp = 3
			max_hp = 3
			speed = 3.1
			score_value = 15
			star_drop = 2
		"mini":
			hp = 1
			max_hp = 1
			speed = 3.8
			radius = 0.36
			height = 1.35
			score_value = 5
			star_drop = 0
	return self


func _build_model() -> void:
	var hats := ["kova", "kova", "silindir", "bere"]
	var cols := [Color("e84a4a"), Color("3a8dde"), Color("4cc37a"), Color("ff8a3d"), Color("b06ae0")]
	var cfg := {"hat": hats.pick_random(), "hat_color": cols.pick_random(), "scarf_color": cols.pick_random()}
	if variant == "buz":
		cfg["body_color"] = Color("cdeaff")
		cfg["scarf_color"] = Color("2f6fd6")
		cfg["hat"] = "silindir"
		cfg["hat_color"] = Color("9fe8ff")
	sm = SnowmanModel.new().configure(cfg)
	model = sm
	add_child(sm)
	if variant == "mini":
		sm.scale = Vector3.ONE * 0.7


func _think(delta: float) -> Vector3:
	_attack_cd -= delta
	var tp := to_player()
	var d := tp.length()
	if _windup > 0.0:
		_windup -= delta
		sm.wobble = 1.0
		face_player()
		if _windup <= 0.0:
			sm.wobble = 0.0
			_knock += tp.normalized() * 8.0
			sm.land()
			if d < radius + 1.1:
				game.player.take_hit(1, tp.normalized())
			_attack_cd = 1.3
		return Vector3.ZERO
	if d < radius + 0.9 and _attack_cd <= 0.0:
		_windup = 0.4
		return Vector3.ZERO
	if d < 0.1:
		return Vector3.ZERO
	return tp / d * speed


func _animate(_delta: float, moving: float) -> void:
	sm.hop = clampf(moving, 0.0, 1.0)


func _death_fx(dir: Vector3) -> void:
	sm.set_flash(false)
	var fx := game.fx
	var s := sm.scale.x
	# Kafa (yüzü ve şapkasıyla birlikte) havaya uçar
	var head := sm.head
	var hp_pos := head.global_position
	head.get_parent().remove_child(head)
	head.scale = Vector3.ONE * s
	fx.debris(head, hp_pos, dir * 2.5 + Vector3(randf_range(-1.5, 1.5), 7.0, randf_range(-1.5, 1.5)), 2.2, 0.3 * s)
	# Vücut parçaları
	for i in 2:
		var chunk := MeshInstance3D.new()
		chunk.mesh = B.sphere_mesh(0.3, 12)
		chunk.material_override = B.mat(sm.body_color, 0.8)
		chunk.scale = Vector3.ONE * s * (1.0 - i * 0.25)
		fx.debris(chunk, global_position + Vector3(0, 0.5 + i * 0.6, 0) * s, dir * 3.0 + Vector3(randf_range(-2, 2), 3.5, randf_range(-2, 2)), 1.6, 0.25 * s)
	fx.poof(global_position + Vector3(0, 0.8, 0) * s, Color.WHITE, 1.6 * s)
	fx.splash(global_position, 1.6 * s, true)
	Sfx.play("break", 0.12)
	queue_free()
