class_name SnowmanModel
extends Node3D
## Kodla kurulan kardan adam: kömür gözler, havuç burun, dal kollar, kova/şapka, atkı.
## Düşman (kızgın), dost (gülen) ve boss (taçlı dev) olarak kullanılır.

var hat := "kova"  # kova, silindir, tac, kep, bere, yok
var hat_color := Color("e84a4a")
var scarf_color := Color("3a8dde")
var body_color := Color("f7faff")
var angry := true
var cape := false
var cape_color := Color("8e2de2")
## Buz Profesörü süsleri
var glasses := false
var mustache := false
var bowtie := false
var ruler := false

var low: Node3D
var mid: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var nose: MeshInstance3D
var hat_node: Node3D
var held_ball: MeshInstance3D
var shadow: MeshInstance3D

## Animasyon girdileri
var hop := 0.0
var arms_up := 0.0
var wobble := 0.0
var lift := 0.0
## Konuşma (0..1): gülümsemenin ortasında koyu bir ağız açılır
var talk := 0.0
var _talk_mouth: MeshInstance3D

var _meshes: Array[MeshInstance3D] = []
var _t := 0.0
var _squash := 0.0
var _phase := 0.0
static var _flash_mat: StandardMaterial3D


func configure(cfg: Dictionary) -> SnowmanModel:
	for k in cfg:
		set(k, cfg[k])
	return self


func _ready() -> void:
	_t = randf() * 5.0
	_build()


func _m(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE, opts := {}) -> MeshInstance3D:
	var o := {"rim": 0.3}
	o.merge(opts, true)
	var mi := B.add(parent, mesh, B.mat(color, 0.8, o), pos, rot, scl)
	_meshes.append(mi)
	return mi


func _build() -> void:
	shadow = B.blob_shadow(self, 1.5)
	var coal := Color("2a2a33")
	var stick := Color("6b4429")
	low = Node3D.new()
	add_child(low)
	_m(low, B.sphere_mesh(0.52, 20), body_color, Vector3(0, 0.46, 0), Vector3.ZERO, Vector3(1, 0.9, 1))
	mid = Node3D.new()
	mid.position.y = 0.95
	low.add_child(mid)
	_m(mid, B.sphere_mesh(0.4, 18), body_color, Vector3(0, 0.18, 0))
	for i in 3:
		_m(mid, B.sphere_mesh(0.045, 8), coal, Vector3(0, 0.3 - i * 0.14, -0.37 + absf(i - 1) * 0.02))
	# Dal kollar
	var arms: Array[Node3D] = []
	for side in [-1, 1]:
		var arm := Node3D.new()
		arm.position = Vector3(0.36 * side, 0.25, 0)
		mid.add_child(arm)
		var tip := Vector3(0.55 * side, 0.25, 0)
		_meshes.append(B.rod(arm, Vector3.ZERO, tip, 0.035, stick, 6))
		_meshes.append(B.rod(arm, tip * 0.75, tip * 0.75 + Vector3(0.12 * side, 0.18, 0), 0.025, stick, 5))
		_meshes.append(B.rod(arm, tip, tip + Vector3(0.14 * side, 0.08, -0.05), 0.022, stick, 5))
		_meshes.append(B.rod(arm, tip, tip + Vector3(0.1 * side, -0.06, 0.06), 0.022, stick, 5))
		arms.append(arm)
	arm_l = arms[0]
	arm_r = arms[1]
	held_ball = B.add(arm_r, B.sphere_mesh(0.2, 12), B.mat(Color("eef4ff"), 0.7, {"rim": 0.4}), Vector3(0.62, 0.35, 0))
	held_ball.visible = false
	# Kafa
	head = Node3D.new()
	head.position.y = 0.62
	mid.add_child(head)
	_m(head, B.sphere_mesh(0.31, 18), body_color, Vector3(0, 0.0, 0))
	for side in [-1, 1]:
		_m(head, B.sphere_mesh(0.05, 8), coal, Vector3(0.11 * side, 0.08, -0.27), Vector3.ZERO, Vector3(1, 1.2, 0.7))
		B.add(head, B.sphere_mesh(0.016, 6), B.mat(Color.WHITE, 0.5, {"unshaded": true}), Vector3(0.11 * side + 0.015, 0.1, -0.31))
		if angry:
			_m(head, B.box_mesh(Vector3(0.13, 0.035, 0.04)), coal, Vector3(0.11 * side, 0.17, -0.27), Vector3(-15, 0, -25 * side))
	nose = _m(head, B.cyl_mesh(0.0, 0.055, 0.32, 10), Color("ff8a2a"), Vector3(0, 0.0, -0.44), Vector3(-90, 0, 0))
	# Kömür ağız: kızgınsa aşağı, dostsa yukarı kıvrık
	for i in 5:
		var t := (i - 2) / 2.0
		var y := -0.12 + (t * t * 0.05 if not angry else -t * t * 0.05)
		_m(head, B.sphere_mesh(0.025, 6), coal, Vector3(t * 0.12, y, -0.29))
	_talk_mouth = B.add(head, B.sphere_mesh(0.06, 10), B.mat(Color("2a1a22"), 0.9), Vector3(0, -0.13, -0.28), Vector3.ZERO, Vector3(1.2, 0.05, 0.5), false)
	_talk_mouth.visible = false
	if bowtie:
		# Papyon: iki koni + ortada düğüm
		for side in [-1, 1]:
			_m(mid, B.cyl_mesh(0.0, 0.085, 0.15, 8), scarf_color, Vector3(0.075 * side, 0.5, -0.35), Vector3(0, 0, 90 * side), Vector3(1, 1, 0.5))
		_m(mid, B.sphere_mesh(0.045, 8), scarf_color.darkened(0.25), Vector3(0, 0.5, -0.37))
	else:
		# Atkı
		_m(mid, B.torus_mesh(0.18, 0.31, 18, 8), scarf_color, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3(1, 1.3, 1))
		_m(mid, B.box_mesh(Vector3(0.14, 0.4, 0.06)), scarf_color, Vector3(0.16, 0.32, -0.27), Vector3(10, 0, 12))
	# Pelerin (boss)
	if cape:
		_m(mid, B.cyl_mesh(0.3, 0.62, 1.0, 16), cape_color, Vector3(0, 0.0, 0.12), Vector3(8, 0, 0), Vector3(1, 1, 0.7))
		_m(mid, B.torus_mesh(0.28, 0.36, 18, 6), Color("fff3c4"), Vector3(0, 0.47, 0.05))
	if glasses:
		var frame := Color("2a2a33")
		for side in [-1, 1]:
			_m(head, B.torus_mesh(0.07, 0.09, 16, 4), frame, Vector3(0.11 * side, 0.08, -0.29), Vector3(90, 0, 0))
			var lens := B.add(head, B.cyl_mesh(0.075, 0.075, 0.01, 12), B.mat(Color("cfeeff"), 0.05, {"alpha": 0.35, "spec": 1.0}), Vector3(0.11 * side, 0.08, -0.29), Vector3(90, 0, 0))
			lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_m(head, B.box_mesh(Vector3(0.06, 0.02, 0.02)), frame, Vector3(0, 0.1, -0.3))
	if mustache:
		for side in [-1, 1]:
			_m(head, B.sphere_mesh(0.07, 10), Color("cfd8e6"), Vector3(0.075 * side, -0.07, -0.3), Vector3(0, 0, -18 * side), Vector3(1.5, 0.6, 0.7))
	if ruler:
		_meshes.append(B.add(arm_r, B.box_mesh(Vector3(0.07, 0.75, 0.02)), B.mat(Color("ffc93c"), 0.6), Vector3(0.75, 0.45, -0.05), Vector3(0, 0, -30)))
	_build_hat()


func _build_hat() -> void:
	hat_node = Node3D.new()
	hat_node.position.y = 0.24
	head.add_child(hat_node)
	match hat:
		"kova":
			hat_node.rotation_degrees = Vector3(-8, 0, 12)
			_m(hat_node, B.cyl_mesh(0.2, 0.25, 0.3, 14), hat_color, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, {"metal": 0.3})
			_m(hat_node, B.torus_mesh(0.23, 0.27, 16, 4), hat_color.darkened(0.2), Vector3(0, -0.02, 0))
			_meshes.append(B.add(hat_node, B.torus_mesh(0.17, 0.19, 12, 4), B.mat(Color("c0c6d0"), 0.4, {"metal": 0.7}), Vector3(0.2, 0.15, 0), Vector3(0, 0, 90)))
		"silindir":
			hat_node.rotation_degrees = Vector3(-6, 0, -8)
			_m(hat_node, B.cyl_mesh(0.36, 0.36, 0.035, 18), Color("23232c"), Vector3(0, 0.0, 0))
			_m(hat_node, B.cyl_mesh(0.21, 0.22, 0.42, 16), Color("23232c"), Vector3(0, 0.22, 0))
			_m(hat_node, B.cyl_mesh(0.225, 0.225, 0.08, 16), hat_color, Vector3(0, 0.06, 0))
		"tac":
			var gold := Color("ffcf3f")
			_m(hat_node, B.cyl_mesh(0.24, 0.22, 0.2, 16), gold, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3.ONE, {"metal": 0.6, "emit": 0.15})
			for i in 5:
				var a := i * TAU / 5.0
				_m(hat_node, B.cyl_mesh(0.0, 0.07, 0.22, 8), gold, Vector3(sin(a) * 0.2, 0.28, cos(a) * 0.2), Vector3.ZERO, Vector3.ONE, {"metal": 0.6, "emit": 0.15})
				_m(hat_node, B.sphere_mesh(0.035, 8), Color("ff3d6b") if i % 2 == 0 else Color("3dd2ff"), Vector3(sin(a) * 0.235, 0.09, cos(a) * 0.235), Vector3.ZERO, Vector3.ONE, {"emit": 0.8})
		"kep":
			# Mezuniyet kepi: kare tahta + püskül
			var dark := Color("1d2f55")
			_m(hat_node, B.cyl_mesh(0.23, 0.24, 0.16, 14), dark, Vector3(0, 0.02, 0))
			_m(hat_node, B.box_mesh(Vector3(0.62, 0.04, 0.62)), dark, Vector3(0, 0.12, 0), Vector3(0, 45, 0))
			_m(hat_node, B.sphere_mesh(0.035, 8), Color("ffcf3f"), Vector3(0, 0.15, 0))
			_meshes.append(B.rod(hat_node, Vector3(0, 0.15, 0), Vector3(0.3, 0.12, 0.05), 0.012, Color("ffcf3f"), 4))
			_m(hat_node, B.cyl_mesh(0.025, 0.04, 0.14, 6), Color("ffcf3f"), Vector3(0.3, 0.04, 0.05))
		"bere":
			_m(hat_node, B.sphere_mesh(0.3, 14, true), hat_color, Vector3(0, -0.06, 0))
			_m(hat_node, B.torus_mesh(0.25, 0.32, 18, 6), hat_color.lightened(0.3), Vector3(0, -0.05, 0), Vector3.ZERO, Vector3(1, 1.5, 1))
			_m(hat_node, B.sphere_mesh(0.1, 10), Color.WHITE, Vector3(0, 0.27, 0))


func hurt() -> void:
	_squash = 1.0


func land() -> void:
	_squash = 0.7


func set_flash(on: bool) -> void:
	if _flash_mat == null:
		_flash_mat = B.mat(Color(1, 0.85, 0.85, 0.7), 1.0, {"unshaded": true, "alpha": 0.7})
	for mi in _meshes:
		if is_instance_valid(mi):
			mi.material_overlay = _flash_mat if on else null


func _process(delta: float) -> void:
	if low == null:
		return
	_t += delta
	# Zıplayarak ilerleme
	if hop > 0.05:
		_phase += delta * 7.0
		var h := absf(sin(_phase))
		low.position.y = h * 0.35 * hop + lift
		if h < 0.12 and _squash < 0.3:
			_squash = 0.45 * hop
	else:
		low.position.y = lerpf(low.position.y, lift, 1.0 - exp(-12.0 * delta)) if lift <= 0.01 else lift
	# Gövde sallanması
	mid.rotation.z = sin(_t * 3.0) * 0.05 + sin(_t * 18.0) * 0.08 * wobble
	head.rotation.z = sin(_t * 2.3 + 1.0) * 0.07
	head.rotation.x = 0.12
	# Kollar
	var flap := sin(_t * 10.0) * 0.4 * hop
	arm_l.rotation.z = flap + arms_up * -1.6
	arm_r.rotation.z = -flap + arms_up * 1.6
	held_ball.visible = arms_up > 0.3
	# Konuşma: ağız açılır, kafa hafifçe sallanır
	_talk_mouth.visible = talk > 0.05
	_talk_mouth.scale = Vector3(1.2, 0.05 + talk * 0.75, 0.5)
	head.rotation.x += talk * 0.06
	# Ezilme
	_squash = lerpf(_squash, 0.0, 1.0 - exp(-10.0 * delta))
	low.scale = Vector3(1.0 + _squash * 0.18, 1.0 - _squash * 0.22, 1.0 + _squash * 0.18)
	shadow.scale = Vector3.ONE * (1.0 - low.position.y * 0.6)
