class_name KidModel
extends Node3D
## Kodla oluşturulan sevimli çocuk karakteri. Oyuncu ve rakip çocuklar bunu kullanır.
## Yürüme, kartopu atma, eğilip kar toplama, sevinme, göz kırpma animasyonları içerir.

const HATS := ["bere", "kulakli", "tavsan", "geyik", "korsan", "silindir", "viking", "tac"]

var coat_color := Color("3a8dde")
var hat_color := Color("e84a4a")
var scarf_color := Color("ffc93c")
var pants_color := Color("34405a")
var skin_color := Color("ffd2b0")
var hair_color := Color("6b3e26")
var mitten_color := Color("ffc93c")
var boot_color := Color("6b4433")
var hat_type := "bere"
var angry := false
## Yetişkinler (hikâye: Müdür Bey, Ayşe Öğretmen): saç biçimi, gözlük, bıyık, kravat
var hair_style := "normal"  # normal, kel, topuz
var glasses := false
var mustache := Color(0, 0, 0, 0)
var tie := Color(0, 0, 0, 0)
var adult := false

var rig: Node3D
var torso: Node3D
var head: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var scarf_tail: Node3D
var held_ball: MeshInstance3D
var shadow: MeshInstance3D
var eyes: Array[Node3D] = []

## Animasyon girdileri (sahibi tarafından ayarlanır)
var walk := 0.0
var crouch := 0.0
var charge := 0.0
var cheer := 0.0
## Sağ kolu öne uzatma (hikâye sahneleri: kardan adama havuç takmak gibi)
var reach := 0.0
## Sağ eli ağza götürme (çay yudumlama), sağ kolu havaya kaldırma (parmak kaldırma / kızma)
var sip := 0.0
var raise := 0.0
## Konuşma (0..1): ağız sesle açılıp kapanır; kısık gözler (vahşi batı bakışı!)
var talk := 0.0
var squint := 0.0
var mouth: MeshInstance3D
var _mouth_base := Vector3.ONE
var show_ball := true

var _meshes: Array[MeshInstance3D] = []
var _phase := 0.0
var _t := 0.0
var _throw_t := 1.0
var _blink := 2.0
var _flash := 0.0
var _squash := 0.0
var _crouch_s := 0.0
var _cheer_s := 0.0

static var _flash_mat: StandardMaterial3D


func configure(cfg: Dictionary) -> KidModel:
	for k in cfg:
		set(k, cfg[k])
	return self


func _ready() -> void:
	_t = randf() * 10.0
	_blink = randf_range(1.0, 4.0)
	_build()


func _m(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE, opts := {}) -> MeshInstance3D:
	var o := {"rim": 0.35}
	o.merge(opts, true)
	var mi := B.add(parent, mesh, B.mat(color, 0.75, o), pos, rot, scl)
	_meshes.append(mi)
	return mi


func _build() -> void:
	shadow = B.blob_shadow(self, 1.15)
	rig = Node3D.new()
	add_child(rig)

	# Bacaklar + botlar
	var legs: Array[Node3D] = []
	for side in [-1, 1]:
		var leg := Node3D.new()
		leg.position = Vector3(0.13 * side, 0.52, 0)
		rig.add_child(leg)
		_m(leg, B.capsule_mesh(0.12, 0.5), pants_color, Vector3(0, -0.2, 0))
		_m(leg, B.sphere_mesh(0.15, 12), boot_color, Vector3(0, -0.43, -0.05), Vector3.ZERO, Vector3(0.95, 0.62, 1.3))
		_m(leg, B.sphere_mesh(0.135, 12), Color("f4efe6"), Vector3(0, -0.31, 0), Vector3.ZERO, Vector3(1.0, 0.42, 1.0))
		legs.append(leg)
	leg_l = legs[0]
	leg_r = legs[1]

	torso = Node3D.new()
	torso.position.y = 0.5
	rig.add_child(torso)
	# Kabarık mont
	var dark := coat_color.darkened(0.15)
	_m(torso, B.capsule_mesh(0.31, 0.86, 16), coat_color, Vector3(0, 0.33, 0), Vector3.ZERO, Vector3(1, 1, 0.88))
	_m(torso, B.torus_mesh(0.25, 0.345, 18, 8), dark, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3(1, 1.1, 0.9))
	_m(torso, B.torus_mesh(0.25, 0.34, 18, 8), dark, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(1, 1.1, 0.9))
	_m(torso, B.torus_mesh(0.22, 0.33, 18, 8), Color("f4efe6"), Vector3(0, 0.01, 0), Vector3.ZERO, Vector3(1, 1.2, 0.9))
	_m(torso, B.box_mesh(Vector3(0.04, 0.6, 0.03)), coat_color.lightened(0.35), Vector3(0, 0.36, -0.275))
	_m(torso, B.sphere_mesh(0.03, 6), Color("d0d4dc"), Vector3(0, 0.66, -0.27), Vector3.ZERO, Vector3.ONE, {"metal": 0.7})

	# Kollar + eldivenler
	var arms: Array[Node3D] = []
	for side in [-1, 1]:
		var arm := Node3D.new()
		arm.position = Vector3(0.34 * side, 0.6, 0)
		arm.rotation.z = 0.18 * side
		torso.add_child(arm)
		_m(arm, B.capsule_mesh(0.098, 0.46), coat_color, Vector3(0, -0.19, 0))
		_m(arm, B.torus_mesh(0.06, 0.11, 12, 6), Color("f4efe6"), Vector3(0, -0.36, 0))
		_m(arm, B.sphere_mesh(0.105, 12), mitten_color, Vector3(0, -0.45, 0))
		_m(arm, B.sphere_mesh(0.045, 8), mitten_color, Vector3(-0.07 * side, -0.41, -0.05))
		arms.append(arm)
	arm_l = arms[0]
	arm_r = arms[1]
	held_ball = B.add(arm_r, B.sphere_mesh(0.12, 12), B.mat(Color("f7fbff"), 0.6, {"rim": 0.4}), Vector3(0, -0.52, -0.06))

	# Kafa
	head = Node3D.new()
	head.position.y = 1.0
	torso.add_child(head)
	_m(head, B.sphere_mesh(0.36, 20), skin_color, Vector3.ZERO, Vector3.ZERO, Vector3(1.05, 1.0, 1.0))
	match hair_style:
		"kel":
			# Tepesi parlayan kel kafa: saç yalnız arkada ve yanlarda
			_m(head, B.sphere_mesh(0.3, 14), hair_color, Vector3(0, -0.06, 0.17), Vector3.ZERO, Vector3(1.15, 0.75, 0.75))
			for side in [-1, 1]:
				_m(head, B.sphere_mesh(0.12, 10), hair_color, Vector3(0.31 * side, -0.02, 0.06), Vector3.ZERO, Vector3(0.6, 1.0, 1.0))
			B.add(head, B.sphere_mesh(0.07, 8), B.mat(Color.WHITE, 0.3, {"unshaded": true, "alpha": 0.55}), Vector3(-0.1, 0.3, -0.12), Vector3.ZERO, Vector3(1.4, 0.5, 1.0), false)
		"topuz":
			_m(head, B.sphere_mesh(0.37, 16), hair_color, Vector3(0, 0.08, 0.12), Vector3.ZERO, Vector3(1.0, 1.0, 0.95))
			_m(head, B.sphere_mesh(0.17, 12), hair_color, Vector3(0, 0.38, 0.2))
			_m(head, B.torus_mesh(0.1, 0.16, 14, 6), hair_color.lightened(0.15), Vector3(0, 0.3, 0.18), Vector3(-30, 0, 0))
		_:
			_m(head, B.sphere_mesh(0.37, 16), hair_color, Vector3(0, 0.08, 0.12), Vector3.ZERO, Vector3(1.0, 1.0, 0.95))
	for side in [-1, 1]:
		_m(head, B.sphere_mesh(0.08, 8), skin_color, Vector3(0.36 * side, -0.02, 0.03), Vector3.ZERO, Vector3(0.6, 1, 1))
	# Gözler (parlak benekli)
	for side in [-1, 1]:
		var eye := Node3D.new()
		eye.position = Vector3(0.13 * side, 0.04, -0.31)
		head.add_child(eye)
		_m(eye, B.sphere_mesh(0.068, 10), Color("1d1d2b"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.35, 0.55), {"rim": 0.0})
		B.add(eye, B.sphere_mesh(0.024, 6), B.mat(Color.WHITE, 0.5, {"unshaded": true}), Vector3(0.02 * side, 0.035, -0.035))
		eyes.append(eye)
		if angry:
			_m(head, B.box_mesh(Vector3(0.15, 0.04, 0.03)), hair_color.darkened(0.3), Vector3(0.13 * side, 0.17, -0.32), Vector3(-15, 0, -22 * side))
	# Yanaklar, burun, ağız
	for side in [-1, 1]:
		_m(head, B.sphere_mesh(0.07, 8), Color("ff9c9c"), Vector3(0.21 * side, -0.08, -0.28), Vector3.ZERO, Vector3(1, 0.65, 0.4), {"rim": 0.0})
	var nose_col := Color("ff4d4d") if hat_type == "geyik" else Color("ffab91")
	var nose_opts := {"emit": 0.8} if hat_type == "geyik" else {}
	_m(head, B.sphere_mesh(0.055 if hat_type != "geyik" else 0.075, 10), nose_col, Vector3(0, -0.03, -0.36), Vector3.ZERO, Vector3.ONE, nose_opts)
	if angry:
		mouth = _m(head, B.box_mesh(Vector3(0.12, 0.028, 0.03)), Color("7a2e2e"), Vector3(0, -0.15, -0.33))
	else:
		# Gülen ağız (ters yarım küre) + dil
		mouth = _m(head, B.sphere_mesh(0.07, 12, true), Color("7a2e2e"), Vector3(0, -0.12, -0.325), Vector3(180, 0, 0), Vector3(1.15, 0.85, 0.45), {"rim": 0.0})
		_m(head, B.sphere_mesh(0.035, 8), Color("ff7f8f"), Vector3(0, -0.165, -0.335), Vector3.ZERO, Vector3(1.2, 0.6, 0.5), {"rim": 0.0})
	_build_hat()
	if glasses:
		var frame := Color("2a2a33")
		for side in [-1, 1]:
			_m(head, B.torus_mesh(0.075, 0.1, 16, 4), frame, Vector3(0.13 * side, 0.04, -0.34), Vector3(90, 0, 0))
			B.add(head, B.cyl_mesh(0.08, 0.08, 0.01, 12), B.mat(Color("dff4ff"), 0.05, {"alpha": 0.3, "spec": 1.0}), Vector3(0.13 * side, 0.04, -0.345), Vector3(90, 0, 0), Vector3.ONE, false)
		_m(head, B.box_mesh(Vector3(0.07, 0.02, 0.02)), frame, Vector3(0, 0.06, -0.35))
	if mustache.a > 0.0:
		for side in [-1, 1]:
			_m(head, B.sphere_mesh(0.08, 10), mustache, Vector3(0.08 * side, -0.08, -0.34), Vector3(0, 0, -20 * side), Vector3(1.5, 0.6, 0.6))
	if tie.a > 0.0:
		_m(torso, B.box_mesh(Vector3(0.11, 0.42, 0.03)), tie, Vector3(0, 0.42, -0.29), Vector3(-6, 0, 0))
		_m(torso, B.sphere_mesh(0.06, 8), tie.darkened(0.2), Vector3(0, 0.66, -0.29), Vector3.ZERO, Vector3(1, 0.8, 0.6))
	if adult:
		head.scale = Vector3.ONE * 0.86

	# Atkı
	_m(torso, B.torus_mesh(0.16, 0.31, 18, 8), scarf_color, Vector3(0, 0.76, 0), Vector3.ZERO, Vector3(1, 1.35, 0.95))
	scarf_tail = Node3D.new()
	scarf_tail.position = Vector3(0.15, 0.72, -0.2)
	torso.add_child(scarf_tail)
	_m(scarf_tail, B.box_mesh(Vector3(0.15, 0.42, 0.06)), scarf_color, Vector3(0, -0.2, 0))
	_m(scarf_tail, B.box_mesh(Vector3(0.16, 0.05, 0.065)), Color.WHITE, Vector3(0, -0.12, 0))
	_m(scarf_tail, B.box_mesh(Vector3(0.16, 0.05, 0.065)), Color.WHITE, Vector3(0, -0.28, 0))
	# Yetişkinlerde atkı ucu yok: boyundaki halka gömlek yakası gibi görünür
	scarf_tail.visible = not adult


func _build_hat() -> void:
	var hc := hat_color
	var hp := Node3D.new()
	hp.position.y = 0.05
	hp.scale = Vector3.ONE * 1.1
	head.add_child(hp)
	match hat_type:
		"bere":
			_m(hp, B.sphere_mesh(0.355, 18, true), hc, Vector3(0, 0.06, 0.01), Vector3.ZERO, Vector3(1.03, 1.05, 1.0))
			_m(hp, B.torus_mesh(0.3, 0.385, 22, 8), hc.lightened(0.25), Vector3(0, 0.08, 0.01), Vector3(-6, 0, 0), Vector3(1.02, 1.6, 1.0))
			_m(hp, B.sphere_mesh(0.13, 12), Color("fffaf0"), Vector3(0, 0.45, 0.02))
		"kulakli":
			_m(hp, B.sphere_mesh(0.36, 18, true), hc, Vector3(0, 0.07, 0.01), Vector3.ZERO, Vector3(1.04, 1.0, 1.0))
			var fur := Color("e8d9c0")
			_m(hp, B.torus_mesh(0.3, 0.41, 22, 8), fur, Vector3(0, 0.1, 0.0), Vector3(-10, 0, 0), Vector3(1.0, 1.8, 1.0))
			for side in [-1, 1]:
				_m(hp, B.sphere_mesh(0.16, 10), fur, Vector3(0.33 * side, -0.1, 0.03), Vector3(0, 0, 0), Vector3(0.4, 1.1, 0.8))
		"tavsan":
			_m(hp, B.sphere_mesh(0.355, 18, true), Color("fdfdfd"), Vector3(0, 0.06, 0.01), Vector3.ZERO, Vector3(1.03, 1.05, 1.0))
			for side in [-1, 1]:
				var ear := Node3D.new()
				ear.position = Vector3(0.13 * side, 0.36, 0.03)
				ear.rotation_degrees.z = -14 * side
				hp.add_child(ear)
				_m(ear, B.capsule_mesh(0.075, 0.55), Color("fdfdfd"), Vector3(0, 0.25, 0))
				_m(ear, B.capsule_mesh(0.045, 0.4), Color("ffb3c7"), Vector3(0, 0.25, -0.04))
		"geyik":
			_m(hp, B.sphere_mesh(0.355, 18, true), Color("8a5a3c"), Vector3(0, 0.06, 0.01), Vector3.ZERO, Vector3(1.03, 1.05, 1.0))
			var ac := Color("d9b38c")
			for side in [-1, 1]:
				var base := Vector3(0.2 * side, 0.32, 0.02)
				var tip := base + Vector3(0.18 * side, 0.4, 0.0)
				_meshes.append(B.rod(hp, base, tip, 0.04, ac))
				_meshes.append(B.rod(hp, base + Vector3(0.06 * side, 0.15, 0), base + Vector3(0.28 * side, 0.22, 0), 0.03, ac))
				_meshes.append(B.rod(hp, tip - Vector3(0.05 * side, 0.1, 0), tip + Vector3(-0.08 * side, 0.12, 0), 0.03, ac))
				_m(hp, B.sphere_mesh(0.07, 8), Color("8a5a3c"), Vector3(0.3 * side, 0.12, 0.04), Vector3.ZERO, Vector3(0.5, 1, 0.8))
		"korsan":
			_m(hp, B.sphere_mesh(0.35, 18, true), Color("26262e"), Vector3(0, 0.08, 0.01))
			_m(hp, B.cyl_mesh(0.55, 0.55, 0.05, 20), Color("26262e"), Vector3(0, 0.12, 0.0), Vector3(0, 0, 0), Vector3(1.0, 1.0, 0.72))
			_m(hp, B.box_mesh(Vector3(0.9, 0.22, 0.05)), Color("26262e"), Vector3(0, 0.24, -0.38), Vector3(10, 0, 0))
			_m(hp, B.sphere_mesh(0.07, 8), Color.WHITE, Vector3(0, 0.25, -0.41))
			_m(hp, B.box_mesh(Vector3(0.12, 0.025, 0.02)), Color("ffd34d"), Vector3(0, 0.31, -0.39), Vector3(0, 0, 0))
			# Göz bandı
			_m(hp, B.cyl_mesh(0.075, 0.075, 0.02, 12), Color("1a1a1a"), Vector3(-0.115, 0.03, -0.3), Vector3(80, 0, 0))
			_m(hp, B.torus_mesh(0.335, 0.35, 24, 4), Color("1a1a1a"), Vector3(0, 0.07, 0), Vector3(0, 0, 18))
		"silindir":
			_m(hp, B.cyl_mesh(0.48, 0.48, 0.04, 22), Color("2a2a36"), Vector3(0, 0.24, 0))
			_m(hp, B.cyl_mesh(0.28, 0.3, 0.55, 18), Color("2a2a36"), Vector3(0, 0.5, 0))
			_m(hp, B.cyl_mesh(0.305, 0.305, 0.1, 18), hc, Vector3(0, 0.3, 0))
			_m(hp, B.sphere_mesh(0.06, 8), Color("ffd34d"), Vector3(0.2, 0.32, -0.22), Vector3.ZERO, Vector3.ONE, {"metal": 0.7})
		"viking":
			_m(hp, B.sphere_mesh(0.365, 18, true), Color("a9b2c3"), Vector3(0, 0.05, 0.01), Vector3.ZERO, Vector3(1.04, 1.05, 1.0), {"metal": 0.6})
			_m(hp, B.torus_mesh(0.33, 0.39, 22, 6), Color("c99a3c"), Vector3(0, 0.08, 0.01), Vector3.ZERO, Vector3(1.0, 1.4, 1.0), {"metal": 0.5})
			_m(hp, B.box_mesh(Vector3(0.05, 0.32, 0.05)), Color("c99a3c"), Vector3(0, 0.25, -0.36), Vector3(-25, 0, 0))
			for side in [-1, 1]:
				var b := Vector3(0.3 * side, 0.2, 0.0)
				var m := b + Vector3(0.18 * side, 0.12, 0)
				var tip := m + Vector3(0.04 * side, 0.22, 0)
				_meshes.append(B.rod(hp, b, m, 0.07, Color("f3ead7")))
				var cone := _m(hp, B.cyl_mesh(0.0, 0.07, 0.26, 10), Color("f3ead7"), (m + tip) * 0.5)
				cone.basis = B._basis_y_to((tip - m).normalized())
		"yok":
			pass
		"tac":
			var gold := Color("ffcf3f")
			_m(hp, B.cyl_mesh(0.26, 0.25, 0.2, 18), gold, Vector3(0, 0.38, 0), Vector3.ZERO, Vector3.ONE, {"metal": 0.6})
			for i in 6:
				var a := i * TAU / 6.0
				_m(hp, B.cyl_mesh(0.0, 0.07, 0.18, 8), gold, Vector3(sin(a) * 0.22, 0.56, cos(a) * 0.22), Vector3.ZERO, Vector3.ONE, {"metal": 0.6})
				var gem: Color = [Color("ff4d6d"), Color("4dc3ff"), Color("6dff8a")][i % 3]
				_m(hp, B.sphere_mesh(0.035, 8), gem, Vector3(sin(a) * 0.255, 0.38, cos(a) * 0.255), Vector3.ZERO, Vector3.ONE, {"emit": 0.6})


# ------------------------------------------------------------------ eylemler

func play_throw() -> void:
	_throw_t = 0.0


func hurt() -> void:
	_flash = 0.14
	_squash = 1.0


func bounce(amount := 0.6) -> void:
	_squash = -amount


func set_flash(on: bool) -> void:
	if _flash_mat == null:
		_flash_mat = B.mat(Color(1, 1, 1, 0.75), 1.0, {"unshaded": true, "alpha": 0.75})
	for mi in _meshes:
		if is_instance_valid(mi):
			mi.material_overlay = _flash_mat if on else null

## Buz kesilir: hareket durur, her yer buzlu-mavi parlar (hikâye: donmuş Müdür ve Öğretmen)
var frozen := false
static var _ice_mat: StandardMaterial3D


func set_frozen(on: bool) -> void:
	frozen = on
	set_process(not on)
	if _ice_mat == null:
		_ice_mat = B.mat(Color(0.62, 0.86, 1.0, 0.55), 0.1, {"alpha": 0.55, "emit": 0.25, "spec": 1.0})
	for mi in _meshes:
		if is_instance_valid(mi):
			mi.material_overlay = _ice_mat if on else null


## Gözleri sağa sola kaydırır (-1..1): buz içinden bakan donmuş biri için komik bakış
func look_side(k: float) -> void:
	for i in eyes.size():
		eyes[i].position.x = (0.13 if i == 1 else -0.13) + k * 0.06

# ------------------------------------------------------------------ animasyon

func _process(delta: float) -> void:
	if rig == null:
		return
	_t += delta
	var w := clampf(walk, 0.0, 1.5)
	_phase += delta * (3.0 + 9.0 * w)
	_crouch_s = lerpf(_crouch_s, crouch, 1.0 - exp(-10.0 * delta))
	_cheer_s = lerpf(_cheer_s, cheer, 1.0 - exp(-8.0 * delta))

	var s := sin(_phase)
	var swing := s * 0.75 * minf(w, 1.0)
	leg_l.rotation.x = swing
	leg_r.rotation.x = -swing

	# Gövde zıplaması ve sallanması
	var bob := absf(cos(_phase)) * 0.07 * minf(w, 1.0)
	var breathe := sin(_t * 2.2) * 0.012
	torso.position.y = 0.5 + bob + breathe - _crouch_s * 0.22
	torso.rotation.z = s * 0.06 * minf(w, 1.0)
	torso.rotation.x = 0.12 * minf(w, 1.0) + _crouch_s * 0.45 - charge * 0.18
	leg_l.position.y = 0.52 - _crouch_s * 0.1
	leg_r.position.y = 0.52 - _crouch_s * 0.1
	leg_l.rotation.x += -_crouch_s * 0.9
	leg_r.rotation.x += _crouch_s * 0.35

	# Kollar
	var arm_swing := -swing * 0.9
	var la := arm_swing
	var ra := -arm_swing
	if _crouch_s > 0.05:
		var scoop := sin(_t * 9.0) * 0.35
		la = lerpf(la, 1.1 + scoop, _crouch_s)
		ra = lerpf(ra, 1.1 - scoop, _crouch_s)
	if _cheer_s > 0.05:
		var wave := sin(_t * 12.0) * 0.25
		la = lerpf(la, -2.9 + wave, _cheer_s)
		ra = lerpf(ra, -2.9 - wave, _cheer_s)
	if charge > 0.01:
		ra = lerpf(ra, -2.5, charge)
	if reach > 0.01:
		ra = lerpf(ra, 2.0, reach)
	if sip > 0.01:
		ra = lerpf(ra, 2.75, sip)
	if raise > 0.01:
		ra = lerpf(ra, -2.95 + sin(_t * 9.0) * 0.12, raise)
	if _throw_t < 1.0:
		_throw_t += delta / 0.3
		var k := clampf(_throw_t, 0.0, 1.0)
		if k < 0.25:
			ra = lerpf(ra, -2.6, k / 0.25)
		elif k < 0.55:
			ra = lerpf(-2.6, 1.4, (k - 0.25) / 0.3)
		else:
			ra = lerpf(1.4, ra, (k - 0.55) / 0.45)
		torso.rotation.y = sin(k * PI) * -0.35
	else:
		torso.rotation.y = lerpf(torso.rotation.y, 0.0, 1.0 - exp(-10.0 * delta))
	arm_l.rotation.x = la
	arm_r.rotation.x = ra
	held_ball.visible = show_ball and (_throw_t > 0.5 or charge > 0.0)
	var ball_s := 1.0 + charge * 0.8
	held_ball.scale = Vector3.ONE * ball_s

	# Kafa
	head.rotation.z = sin(_t * 1.3) * 0.05 + s * 0.04 * minf(w, 1.0)
	head.rotation.x = 0.22 - 0.08 * minf(w, 1.0)
	# Atkı ucu
	scarf_tail.rotation.x = 0.25 + 0.5 * minf(w, 1.0) + sin(_t * 6.0) * 0.12 * (0.3 + w)
	scarf_tail.rotation.z = sin(_t * 4.3) * 0.15

	# Göz kırpma
	_blink -= delta
	var eye_y := 1.0
	if _blink < 0.0:
		eye_y = 0.12
		if _blink < -0.11:
			_blink = randf_range(1.8, 4.5)
	for e in eyes:
		e.scale.y = eye_y * (1.0 - squint * 0.7)
	# Konuşurken ağız sesle açılıp kapanır
	if mouth != null:
		if _mouth_base == Vector3.ONE:
			_mouth_base = mouth.scale
		var open := 1.0 + talk * (2.6 if angry else 1.3)
		mouth.scale = Vector3(_mouth_base.x * (1.0 - talk * 0.12), _mouth_base.y * open, _mouth_base.z)

	# Ezilme / esneme
	if absf(_squash) > 0.001:
		_squash = lerpf(_squash, 0.0, 1.0 - exp(-12.0 * delta))
	var sq := _squash
	rig.scale = Vector3(1.0 + sq * 0.15, 1.0 - sq * 0.2, 1.0 + sq * 0.15)

	# Darbe parlaması
	if _flash > 0.0:
		_flash -= delta
		set_flash(_flash > 0.0)
