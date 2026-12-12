class_name IceStatue
extends Node3D
## Buz Profesörü'nün dondurduğu bir yetişkin (Müdür Bey, Ayşe Öğretmen): buz bloğunun
## içinde, son yaptığı hareketin ortasında donmuştur. Kurtarılınca buz kırılır, kişi
## konuşur ve yanına gelen oyuncuya döner.

var game: Game
var model: KidModel
var frozen := false
## Buz kırılınca sırayla söylenecek sözler
var thaw_lines: Array[String] = []
var line_color := Color("fff6c9")
## Donunca gizlenen / duran şeyler (örn. çayın buharı) ve yalnız donukken görünenler (buz kesmiş buhar)
var warm_fx: Array[Node] = []
var cold_fx: Array[Node] = []
## Elde tutulan eşya (çay bardağı): kol nasıl dönerse dönsün dik durur
var held: Node3D
## Buzdan çıktıktan sonraki duruş (örn. {"raise": 0.0}) ve ara sıra çay yudumlama
var rest_pose := {}
var idle_sip := false

var _block: Node3D
var _ice_mat: StandardMaterial3D
var _height := 2.6
var _greet_lines: Array[String] = []
var _greeted := false
## Buzdan yeni çıkan kişi selamını hemen söylemez: oyuncu uzaklaşıp geri gelince söyler
var _greet_armed := true
var _t := 0.0


func setup(g: Game, cfg: Dictionary, pos: Vector3, yaw: float, height := 2.6) -> IceStatue:
	game = g
	position = pos
	_height = height
	model = KidModel.new().configure(cfg)
	model.adult = true
	model.show_ball = false
	model.rotation.y = yaw
	model.scale = Vector3.ONE * 1.25
	return self


func _ready() -> void:
	add_child(model)
	# İnsanlar içinden geçilmez
	var sb := StaticBody3D.new()
	sb.collision_layer = B.LAYER_WORLD
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.6
	sh.height = _height
	cs.shape = sh
	cs.position.y = _height * 0.5
	sb.add_child(cs)
	add_child(sb)
	_ice_mat = StandardMaterial3D.new()
	_ice_mat.albedo_color = Color(0.78, 0.93, 1.0, 0.42)
	_ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ice_mat.roughness = 0.05
	_ice_mat.metallic_specular = 1.0
	_ice_mat.emission_enabled = true
	_ice_mat.emission = Color("9fdcff")
	_ice_mat.emission_energy_multiplier = 0.35
	_ice_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_build_block()


## Kişinin etrafındaki buz bloğu: köşeli kalıp, tepede ve dipte sivri kristaller
func _build_block() -> void:
	_block = Node3D.new()
	add_child(_block)
	var h := _height
	var slab := B.add(_block, B.box_mesh(Vector3(1.25, h, 1.05)), _ice_mat, Vector3(0, h * 0.5, 0), Vector3(0, 8, 0))
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spikes := [[-0.45, 0.32, 0.7, -14], [0.05, 0.38, 0.9, 6], [0.48, 0.3, 0.6, 18], [-0.15, 0.26, 0.5, -30]]
	for s in spikes:
		var sp := B.add(_block, B.cyl_mesh(0.0, s[1], s[2], 6), _ice_mat, Vector3(s[0], h + s[2] * 0.35, 0.05), Vector3(0, 20, s[3]))
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 6:
		var a := i * TAU / 6.0 + 0.4
		var lump := B.add(_block, B.sphere_mesh(0.3, 6), _ice_mat, Vector3(cos(a) * 0.72, 0.1, sin(a) * 0.6), Vector3(0, i * 40.0, 0), Vector3(1.0, 0.7 + (i % 2) * 0.4, 0.8))
		lump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Parıltı çizgileri (buzun parlak yüzü)
	var shine := B.mat(Color(1, 1, 1, 0.55), 0.2, {"unshaded": true, "alpha": 0.55})
	for k in 2:
		B.add(_block, B.box_mesh(Vector3(0.06, h * (0.5 - k * 0.15), 0.02)), shine, Vector3(-0.38 + k * 0.16, h * 0.55, 0.53), Vector3(0, 8, 12), Vector3.ONE, false)
	_block.visible = false


## Dondurur; animate ise buz yerden yukarı doğru büyür
func freeze(animate := false) -> void:
	frozen = true
	# Duruşu (yudum, parmak kaldırma) bu karede uygula, sonra kıpırdamasın
	if model.is_processing():
		model._process(0.02)
	_keep_held_upright()
	model.set_frozen(true)
	_set_fx(true)
	_block.visible = true
	if animate:
		_block.scale = Vector3(1.0, 0.02, 1.0)
		var tw := create_tween()
		tw.tween_property(_block, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_block.scale = Vector3.ONE


## Buzu gösterişsiz kaldırır (hikâyede "biraz önce" sahnesi için)
func unfreeze_quiet() -> void:
	frozen = false
	model.set_frozen(false)
	_block.visible = false
	_set_fx(false)


func _set_fx(cold: bool) -> void:
	for n in warm_fx:
		if n is CPUParticles3D:
			(n as CPUParticles3D).emitting = not cold
		elif n is Node3D:
			(n as Node3D).visible = not cold
	for n in cold_fx:
		(n as Node3D).visible = cold


func _keep_held_upright() -> void:
	if held != null and is_instance_valid(held):
		held.global_rotation = Vector3(-0.35 * model.sip, model.global_rotation.y, 0.0)


## Kurtarıldı: buz kırılır, kişi sırayla sözlerini söyler
func thaw(instant := false) -> void:
	if not frozen:
		return
	unfreeze_quiet()
	if instant:
		return
	_greet_armed = false
	var c := global_position + Vector3(0, _height * 0.5, 0)
	var ice := B.mat(Color("bfefff"), 0.1, {"emit": 0.3})
	for i in 12:
		var chunk := MeshInstance3D.new()
		chunk.mesh = B.box_mesh(Vector3(0.32, 0.32, 0.2))
		chunk.material_override = ice
		chunk.scale = Vector3.ONE * randf_range(0.6, 1.4)
		var p := c + Vector3(randf_range(-0.6, 0.6), randf_range(-1.0, 1.0), randf_range(-0.5, 0.5))
		game.fx.debris(chunk, p, Vector3(randf_range(-3, 3), randf_range(3, 7), randf_range(-3, 3)), 1.6, 0.1)
	game.fx.poof(c, Color("cfefff"), 1.6)
	game.fx.sparkle(c, Color("9fe8ff"), 16)
	Sfx.play("ice_break")
	model.cheer = 1.0
	var delay := 0.5
	for line in thaw_lines:
		var l := line
		_say_later(delay, l)
		delay += 2.0
	get_tree().create_timer(delay, false).timeout.connect(func():
		if is_instance_valid(model):
			model.cheer = 0.0
			for k in rest_pose:
				model.set(k, rest_pose[k]))


## Kurtarıldıktan sonra oyuncu yanına gelince bir kez söylenecek sözler
func set_greeting(lines: Array[String]) -> void:
	_greet_lines = lines


func _say_later(t: float, text: String) -> void:
	get_tree().create_timer(t, false).timeout.connect(func():
		if is_instance_valid(self) and is_inside_tree():
			game.fx.float_text(global_position + Vector3(0, _height + 0.4, 0), text, line_color, 62, 1.9))


func _process(delta: float) -> void:
	if not frozen:
		_keep_held_upright()
	if frozen or game == null or game.player == null or game.state == "cutscene":
		return
	_t += delta
	if idle_sip and model.cheer < 0.5:
		# Her 5 saniyede bir çaydan bir yudum: hüüüp!
		var k := fmod(_t, 5.0)
		model.sip = 0.35 + 0.65 * (smoothstep(0.0, 0.4, k) - smoothstep(1.3, 1.7, k))
	# Oyuncu yakındaysa ona döner
	var to := game.player.global_position - global_position
	to.y = 0.0
	var d := to.length()
	if d < 6.5 and d > 0.1:
		var want := atan2(-to.x, -to.z)
		model.rotation.y = lerp_angle(model.rotation.y, want, 1.0 - exp(-4.0 * delta))
	if d > 7.0:
		_greet_armed = true
	if d < 6.5 and d > 0.1:
		if not _greeted and _greet_armed and d < 4.0 and not _greet_lines.is_empty():
			_greeted = true
			var delay := 0.0
			for line in _greet_lines:
				_say_later(delay, line)
				delay += 2.0
