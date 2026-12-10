class_name SchoolYard
extends GameMap
## Okul bahçesi haritası. Her şey kodla kurulur: okul binası, oyun parkı,
## basketbol sahası, donmuş gölet, kar siperleri, ağaçlar, çit, fenerler...

const HALF_W := 32.0
const HALF_D := 24.0

# Renk paleti
const C_SNOW := Color("f4f8ff")
const C_SNOW_SHADE := Color("dbe6f7")
const C_BRICK := Color("c9694c")
const C_BRICK_DARK := Color("a8523b")
const C_TRIM := Color("f6ead2")
const C_ROOF := Color("4a5468")
const C_GLASS := Color("8fcbf2")
const C_GLASS_LIT := Color("ffd889")
const C_WOOD := Color("8a5a3c")
const C_WOOD_DARK := Color("6b4429")
const C_PINE := Color("2f6b4f")
const C_PINE_LIGHT := Color("3d8a5f")
const C_METAL := Color("3b4252")
const C_RED := Color("e84a4a")
const C_YELLOW := Color("ffc93c")
const C_BLUE := Color("3a8dde")
const C_GREEN := Color("4cc37a")
const C_ORANGE := Color("ff8a3d")
const C_PAVE := Color("a8a29b")
const C_ASPHALT := Color("5d6475")

var static_root: Node3D
var dynamic_root: Node3D
var collider_root: Node3D
var _rng := RandomNumberGenerator.new()
var _swings: Array[Node3D] = []
var _time := 0.0
var _doors: Array[Node3D] = []
var _door_guide: Node3D
var _door_open := false
var _door_ice: Node3D


func _ready() -> void:
	_rng.seed = 2026
	play_rect = Rect2(-HALF_W, -HALF_D + 4.0, HALF_W * 2.0, HALF_D * 2.0 - 4.0)
	camera_bounds = Rect2(-23, -16, 46, 33)
	# Işık ve gökyüzü bahçeye aittir: bahçe ağaçtan çıkınca onlar da çıkar
	sun = World.build_environment(self)
	static_root = Node3D.new()
	static_root.name = "Static"
	add_child(static_root)
	dynamic_root = Node3D.new()
	dynamic_root.name = "Dynamic"
	add_child(dynamic_root)
	collider_root = Node3D.new()
	collider_root.name = "Colliders"
	add_child(collider_root)

	_build_ground()
	_build_paths()
	_build_school()
	_build_flag()
	_build_fence()
	_build_playground()
	_build_court()
	_build_pond()
	_build_forts()
	_build_snow_piles()
	_build_trees()
	_build_details()
	_build_festival()
	_build_outside()
	_build_spawn_points()
	B.batch(static_root)


func _process(delta: float) -> void:
	_time += delta
	for i in _swings.size():
		_swings[i].rotation.x = sin(_time * 1.6 + i * 1.7) * 0.35
	if _door_guide.visible:
		var arrow: Node3D = _door_guide.get_child(0)
		arrow.position.y = 5.0 + sin(_time * 5.0) * 0.35
		var ring: Node3D = _door_guide.get_child(1)
		var k := fmod(_time * 0.8, 1.0)
		ring.scale = Vector3(1.0 + k * 0.6, 1.0, 1.0 + k * 0.6)

# ================================================================== yardımcı

## Okulun kapısını açar/kapatır (zil çalınca çocuklar içeri girebilir).
func set_door_open(open: bool) -> void:
	if open == _door_open:
		return
	_door_open = open
	for i in _doors.size():
		var d := _doors[i]
		var ang := deg_to_rad(-100.0 if i == 0 else 100.0) if open else 0.0
		var tw := d.create_tween()
		tw.tween_property(d, "rotation:y", ang, 0.7 if open else 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_door_guide.visible = open
	if open:
		_door_guide.scale = Vector3.ONE * 0.2
		_door_guide.create_tween().tween_property(_door_guide, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func is_door_open() -> bool:
	return _door_open


## Hikâye: Buz Profesörü okulun kapısını buzla kilitler; zil ilk çalınca buz kırılır.
func set_door_iced(on: bool, animate := false) -> void:
	if on == is_door_iced():
		return
	if not on:
		_door_ice.queue_free()
		_door_ice = null
		return
	var n := Node3D.new()
	n.position = Vector3(0, 0.5, -HALF_D + 0.42)
	dynamic_root.add_child(n)
	_door_ice = n
	var ice := B.mat(Color("bfefff"), 0.05, {"alpha": 0.62, "emit": 0.45, "spec": 1.0})
	var slab := B.add(n, B.box_mesh(Vector3(4.3, 3.7, 0.45)), ice, Vector3(0, 1.85, 0))
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Üst kenarda ve yanlarda sivri buz kristalleri
	var spikes := [[-1.9, 3.7, 0.38, 1.3, -18], [-1.1, 3.75, 0.3, 0.9, -6], [-0.3, 3.8, 0.42, 1.5, 4],
		[0.6, 3.75, 0.32, 1.0, 12], [1.5, 3.7, 0.4, 1.35, 20], [-2.2, 1.0, 0.36, 1.2, -70],
		[2.2, 1.4, 0.34, 1.1, 68], [-2.15, 2.6, 0.3, 0.9, -55], [2.15, 2.9, 0.28, 0.8, 50]]
	for s in spikes:
		var sp := B.add(n, B.cyl_mesh(0.0, s[2], s[3], 6), ice, Vector3(s[0], s[1] + s[3] * 0.3, 0), Vector3(0, 30, s[4]))
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Yerde buz birikintisi
	for i in 7:
		var x := -2.4 + i * 0.8
		var lump := B.add(n, B.sphere_mesh(0.42, 6), ice, Vector3(x, 0.05, 0.25), Vector3(0, i * 37.0, 0), Vector3(1.0, 0.55 + (i % 3) * 0.2, 0.8))
		lump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Ortada parlayan kar tanesi mührü
	var seal := B.mat(Color("eaffff"), 0.3, {"emit": 1.6})
	for k in 3:
		B.add(n, B.box_mesh(Vector3(1.5, 0.12, 0.05)), seal, Vector3(0, 1.9, 0.25), Vector3(0, 0, k * 60.0), Vector3.ONE, false)
		for e in [-1.0, 1.0]:
			var ang := deg_to_rad(k * 60.0)
			var tip: Vector3 = Vector3(cos(ang), sin(ang), 0) * 0.62 * e
			B.add(n, B.box_mesh(Vector3(0.36, 0.08, 0.05)), seal, Vector3(0, 1.9, 0.25) + tip, Vector3(0, 0, k * 60.0 + 60.0), Vector3.ONE, false)
	if animate:
		n.scale = Vector3(1.0, 0.02, 1.0)
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func is_door_iced() -> bool:
	return _door_ice != null and is_instance_valid(_door_ice)


## Kapıdaki buzu parçalara ayırarak kırar
func break_door_ice() -> void:
	if not is_door_iced():
		return
	var c := _door_ice.global_position + Vector3(0, 1.8, 0)
	set_door_iced(false)
	var ice := B.mat(Color("bfefff"), 0.1, {"emit": 0.3})
	for i in 14:
		var chunk := MeshInstance3D.new()
		chunk.mesh = B.box_mesh(Vector3(0.4, 0.4, 0.22))
		chunk.material_override = ice
		chunk.scale = Vector3.ONE * randf_range(0.6, 1.5)
		var p := c + Vector3(randf_range(-2.0, 2.0), randf_range(-1.4, 1.6), 0.3)
		game.fx.debris(chunk, p, Vector3(randf_range(-3, 3), randf_range(3, 8), randf_range(2, 6)), 1.8, 0.1)
	game.fx.poof(c, Color("cfefff"), 2.0)
	game.fx.sparkle(c, Color("9fe8ff"), 20)
	Sfx.play("ice_break")
	game.shake(0.4)


func door_point() -> Vector3:
	return Vector3(0, 0, -21.6)


func goal_point() -> Variant:
	return door_point() if _door_open else null


# ================================================================== zemin

func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(220, 220)
	plane.subdivide_width = 4
	plane.subdivide_depth = 4
	var g := B.add(self, plane, B.shader_mat("res://shaders/snow_ground.gdshader"), Vector3.ZERO)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.set_meta("nobatch", true)
	# Zeminin altına sağlam taban
	B.solid_box(collider_root, Vector3(240, 1, 240), Vector3(0, -0.5, 0))
	# Zemine hacim katan küçük kar tümsekleri
	for i in 70:
		var p := Vector3(_rng.randf_range(-HALF_W + 2, HALF_W - 2), 0, _rng.randf_range(-HALF_D + 6, HALF_D - 2))
		if absf(p.x) < 3.0 or _near_feature(p):
			continue
		B.snow_lump(static_root, p, _rng.randf_range(0.25, 0.55), 0.18, C_SNOW)


func _near_feature(p: Vector3) -> bool:
	# Saha, gölet ve oyun parkı üzerinde tümsek olmasın
	if p.x > 12 and p.x < 30 and p.z > -18 and p.z < -2:
		return true
	if Vector2(p.x + 17, (p.z - 13) * 1.5).length() < 9.0:
		return true
	if p.x < -13 and p.z > -16 and p.z < 2:
		return true
	return false


func _build_paths() -> void:
	# Kapıdan okula uzanan kürenmiş yol + okul önü meydanı
	B.box(static_root, Vector3(4.2, 0.04, 43), Vector3(0, 0.02, 2.5), C_PAVE)
	B.box(static_root, Vector3(18, 0.04, 5.5), Vector3(0, 0.02, -21.2), C_PAVE)
	# Yol taşı derzleri
	for z in range(-18, 24, 2):
		B.box(static_root, Vector3(4.2, 0.05, 0.06), Vector3(0, 0.02, z), Color("a29c94"))
	# Yol kenarlarında kürenmiş kar setleri (seksek alanında ve banklarda boşluk)
	for side in [-1.0, 1.0]:
		B.snow_bank_line(static_root, Vector3(side * 2.8, 0, -18.2), Vector3(side * 2.8, 0, 23.0), _rng, 0.45, 0.65, 0.4)
	# Seksek (taşla çizilmiş renkli kareler)
	var cols := [C_RED, C_YELLOW, C_BLUE, C_GREEN, C_ORANGE, Color("b06ae0")]
	var cells := [[0, 4.0], [0, 5.0], [-0.5, 6.0], [0.5, 6.0], [0, 7.0], [-0.5, 8.0], [0.5, 8.0], [0, 9.0]]
	for i in cells.size():
		var c: Array = cells[i]
		var col: Color = cols[i % cols.size()]
		var center := Vector3(c[0], 0.045, c[1])
		# kare çerçevesi
		B.add(static_root, B.box_mesh(Vector3(0.95, 0.01, 0.08)), B.mat(col), center + Vector3(0, 0, -0.46), Vector3.ZERO, Vector3.ONE, false)
		B.add(static_root, B.box_mesh(Vector3(0.95, 0.01, 0.08)), B.mat(col), center + Vector3(0, 0, 0.46), Vector3.ZERO, Vector3.ONE, false)
		B.add(static_root, B.box_mesh(Vector3(0.08, 0.01, 0.95)), B.mat(col), center + Vector3(-0.46, 0, 0), Vector3.ZERO, Vector3.ONE, false)
		B.add(static_root, B.box_mesh(Vector3(0.08, 0.01, 0.95)), B.mat(col), center + Vector3(0.46, 0, 0), Vector3.ZERO, Vector3.ONE, false)
		var l := B.label3d(self, str(i + 1), center + Vector3(0, 0.01, 0), 70, col)
		l.rotation_degrees.x = -90
		l.shaded = false

# ================================================================== okul

func _build_school() -> void:
	var front_z := -HALF_D
	var depth := 10.0
	var width := 44.0
	var h := 9.0
	var cz := front_z - depth * 0.5
	var root := static_root
	# Ana gövde
	B.box(root, Vector3(width, h, depth), Vector3(0, h * 0.5, cz), C_BRICK)
	# Taban şeridi ve kat ayırıcı
	B.box(root, Vector3(width + 0.3, 0.9, depth + 0.3), Vector3(0, 0.45, cz), Color("8d8a93"))
	B.box(root, Vector3(width + 0.3, 0.3, depth + 0.3), Vector3(0, 4.6, cz), C_TRIM)
	B.box(root, Vector3(width + 0.5, 0.45, depth + 0.5), Vector3(0, h, cz), C_TRIM)
	# Tuğla dokusu için yatay derzler
	for y in [1.5, 2.4, 3.3, 5.5, 6.4, 7.3, 8.2]:
		B.add(root, B.box_mesh(Vector3(width + 0.02, 0.05, 0.02)), B.mat(C_BRICK_DARK), Vector3(0, y, front_z + 0.01), Vector3.ZERO, Vector3.ONE, false)
	# Köşe sütunları
	for x in [-width * 0.5, width * 0.5]:
		B.box(root, Vector3(1.0, h, depth + 0.4), Vector3(x, h * 0.5, cz), C_TRIM)
	# Çatı (kar kaplı beşik çatı)
	var roof_y := h + 0.2
	B.add(root, B.prism_mesh(Vector3(depth + 1.6, 3.2, width + 1.6)), B.mat(C_ROOF), Vector3(0, roof_y + 1.6, cz), Vector3(0, 90, 0))
	B.add(root, B.prism_mesh(Vector3(depth + 1.4, 3.0, width + 1.2)), B.mat(C_SNOW, 0.95), Vector3(0, roof_y + 1.75, cz), Vector3(0, 90, 0))
	# Saçak kar birikintisi
	for i in 46:
		var x := -width * 0.5 - 0.3 + i * (width + 0.6) / 45.0
		B.snow_lump(root, Vector3(x, roof_y + 0.05, front_z + 0.55), _rng.randf_range(0.35, 0.5), 0.55)
	# Buz sarkıtları (saçaktan sarkan)
	var ice_mat := B.mat(Color("cfeeff"), 0.1, {"spec": 0.8})
	var x2 := -width * 0.5
	while x2 < width * 0.5:
		var l := _rng.randf_range(0.3, 1.1)
		B.add(root, B.cyl_mesh(0.07, 0.0, l, 6), ice_mat, Vector3(x2, roof_y - l * 0.5 - 0.15, front_z + 0.55), Vector3.ZERO, Vector3.ONE, false)
		x2 += _rng.randf_range(0.35, 1.2)
	# Bacalar
	for x in [-14.0, 14.0]:
		B.box(root, Vector3(1.2, 2.6, 1.2), Vector3(x, roof_y + 2.6, cz - 1.5), C_BRICK_DARK)
		B.snow_lump(root, Vector3(x, roof_y + 3.95, cz - 1.5), 0.75, 0.45)

	# Pencereler
	var cols := [-19.0, -15.0, -11.0, -7.0, 7.0, 11.0, 15.0, 19.0]
	for row in 2:
		var wy := 2.5 + row * 4.4
		for x in cols:
			_window(root, Vector3(x, wy, front_z), _rng.randf() < 0.35)
	# Kapı üstündeki 2. kat pencereleri
	for x in [-3.0, 3.0]:
		_window(root, Vector3(x, 6.9, front_z), true)

	# Giriş kapısı
	var dz := front_z + 0.05
	B.box(root, Vector3(4.6, 4.0, 0.3), Vector3(0, 2.0, dz), C_TRIM)
	# İçerinin sıcak ışığı (kapı açılınca görünür)
	B.add(root, B.box_mesh(Vector3(3.6, 3.4, 0.02)), B.mat(Color("ffd27a"), 0.5, {"emit": 1.4}), Vector3(0, 1.8, dz + 0.17), Vector3.ZERO, Vector3.ONE, false)
	# Menteşeli iki kanat (açılıp kapanır; birleştirilmez)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var hinge := Node3D.new()
		hinge.position = Vector3(side * 1.85, 0, dz + 0.12)
		dynamic_root.add_child(hinge)
		B.box(hinge, Vector3(1.8, 3.4, 0.2), Vector3(-side * 0.9, 1.8, 0), Color("2e6fbf"))
		B.add(hinge, B.box_mesh(Vector3(1.1, 1.3, 0.05)), B.mat(C_GLASS, 0.15), Vector3(-side * 0.9, 2.6, 0.12))
		B.add(hinge, B.sphere_mesh(0.08, 8), B.mat(C_YELLOW, 0.3, {"metal": 0.6}), Vector3(-side * 1.7, 1.6, 0.14))
		_doors.append(hinge)
	_build_door_guide(front_z)
	# Basamaklar
	B.box(root, Vector3(6.0, 0.25, 1.6), Vector3(0, 0.12, front_z + 0.8), Color("a9a6ad"))
	B.box(root, Vector3(5.2, 0.25, 0.9), Vector3(0, 0.37, front_z + 0.45), Color("b7b4bb"))
	# Saçak (kapı üstü)
	B.box(root, Vector3(5.6, 0.25, 1.8), Vector3(0, 4.25, front_z + 0.9), C_ROOF, Vector3(-8, 0, 0))
	B.box(root, Vector3(5.5, 0.2, 1.7), Vector3(0, 4.42, front_z + 0.9), C_SNOW, Vector3(-8, 0, 0))
	for sx in [-2.6, 2.6]:
		B.cyl(root, 0.1, 0.1, 4.1, Vector3(sx, 2.05, front_z + 1.6), C_TRIM)
	# Kapı lambaları
	for sx in [-2.9, 2.9]:
		B.add(root, B.box_mesh(Vector3(0.3, 0.45, 0.3)), B.mat(C_METAL), Vector3(sx, 3.0, front_z + 0.3))
		B.add(root, B.sphere_mesh(0.14, 10), B.mat(Color("ffe2a0"), 0.3, {"emit": 2.5}), Vector3(sx, 2.95, front_z + 0.4))
	# Okul tabelası
	B.box(root, Vector3(10.5, 1.4, 0.25), Vector3(0, 5.6, front_z + 0.15), C_BLUE)
	B.box(root, Vector3(10.1, 1.1, 0.27), Vector3(0, 5.6, front_z + 0.16), C_TRIM)
	var sign := B.label3d(self, "KARDELEN İLKOKULU", Vector3(0, 5.6, front_z + 0.32), 110, Color("2e4f8f"))
	sign.shaded = true
	# Saat
	var clock_pos := Vector3(0, 8.0, front_z + 0.15)
	B.add(root, B.cyl_mesh(0.85, 0.85, 0.2, 24), B.mat(C_TRIM), clock_pos, Vector3(90, 0, 0))
	B.add(root, B.cyl_mesh(0.72, 0.72, 0.22, 24), B.mat(Color.WHITE, 0.5), clock_pos + Vector3(0, 0, 0.02), Vector3(90, 0, 0))
	for i in 12:
		var a := i * TAU / 12.0
		B.add(root, B.box_mesh(Vector3(0.05, 0.12, 0.02)), B.mat(C_METAL), clock_pos + Vector3(sin(a) * 0.6, cos(a) * 0.6, 0.14), Vector3(0, 0, -rad_to_deg(a)))
	B.add(root, B.box_mesh(Vector3(0.06, 0.45, 0.02)), B.mat(C_METAL), clock_pos + Vector3(0, 0.2, 0.16))
	B.add(root, B.box_mesh(Vector3(0.05, 0.6, 0.02)), B.mat(C_RED), clock_pos + Vector3(0.22, -0.1, 0.17), Vector3(0, 0, -110))
	# Okul önündeki saksılar (karlı çalılar)
	for sx in [-5.0, 5.0]:
		B.box(root, Vector3(1.6, 0.7, 1.0), Vector3(sx, 0.35, front_z + 1.0), Color("9a8f86"))
		B.sphere(root, 0.6, Vector3(sx - 0.3, 0.95, front_z + 1.0), C_PINE, Vector3(1, 0.8, 0.8))
		B.sphere(root, 0.55, Vector3(sx + 0.35, 0.9, front_z + 1.0), C_PINE_LIGHT, Vector3(1, 0.8, 0.8))
		B.snow_lump(root, Vector3(sx, 1.25, front_z + 1.0), 0.55, 0.35)
	# Çarpışma
	B.solid_box(collider_root, Vector3(width + 1, 12, depth), Vector3(0, 6, cz))
	B.solid_box(collider_root, Vector3(6.0, 1.0, 1.6), Vector3(0, 0.3, front_z + 0.8))


## Kapı açıkken üstünde zıplayan ok, yerde parlayan halka ve "OKULA GİR!" yazısı
func _build_door_guide(front_z: float) -> void:
	_door_guide = Node3D.new()
	_door_guide.position = Vector3(0, 0, front_z + 2.4)
	dynamic_root.add_child(_door_guide)
	var arrow := Node3D.new()
	_door_guide.add_child(arrow)
	var gold := B.mat(Color("ffd84d"), 0.4, {"emit": 0.9})
	B.add(arrow, B.cyl_mesh(0.0, 0.6, 0.9, 4), gold, Vector3(0, -0.2, 0), Vector3(180, 45, 0))
	B.add(arrow, B.box_mesh(Vector3(0.4, 0.9, 0.4)), gold, Vector3(0, 0.6, 0), Vector3(0, 45, 0))
	var l := B.label3d(arrow, "OKULA GİR!", Vector3(0, 1.6, 0), 96, Color("fff6c9"), Color("1d4f9a"), true)
	l.no_depth_test = true
	l.render_priority = 5
	var ring := B.add(_door_guide, B.torus_mesh(1.25, 1.45, 32, 4), B.mat(Color("ffd84d"), 0.5, {"unshaded": true, "alpha": 0.75}), Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1, 0.05, 1), false)
	ring.set_meta("nobatch", true)
	_door_guide.visible = false


func _window(root: Node3D, center: Vector3, lit: bool) -> void:
	var z := center.z + 0.08
	B.box(root, Vector3(2.3, 2.5, 0.16), Vector3(center.x, center.y, z), C_TRIM)
	var glass := B.mat(C_GLASS_LIT, 0.3, {"emit": 0.6}) if lit else B.mat(C_GLASS, 0.12, {"spec": 0.8})
	B.add(root, B.box_mesh(Vector3(1.9, 2.1, 0.06)), glass, Vector3(center.x, center.y, z + 0.06))
	B.add(root, B.box_mesh(Vector3(0.1, 2.1, 0.08)), B.mat(Color.WHITE), Vector3(center.x, center.y, z + 0.09))
	B.add(root, B.box_mesh(Vector3(1.9, 0.1, 0.08)), B.mat(Color.WHITE), Vector3(center.x, center.y + 0.25, z + 0.09))
	# Pencere eşiği + üzerindeki kar
	B.box(root, Vector3(2.6, 0.15, 0.45), Vector3(center.x, center.y - 1.3, z + 0.15), C_TRIM)
	B.snow_lump(root, Vector3(center.x, center.y - 1.2, z + 0.2), 0.5, 0.22).scale = Vector3(2.4, 0.22, 0.45)
	# Bazı camlarda çocukların yapıştırdığı kağıt kar taneleri
	if _rng.randf() < 0.5:
		var fx := center.x + _rng.randf_range(-0.5, 0.5)
		var fy := center.y + _rng.randf_range(-0.6, 0.6)
		for k in 3:
			B.add(root, B.box_mesh(Vector3(0.5, 0.06, 0.02)), B.mat(Color.WHITE, 0.9), Vector3(fx, fy, z + 0.1), Vector3(0, 0, k * 60.0), Vector3.ONE, false)
	# Perdeler (bazı pencerelerde)
	if _rng.randf() < 0.4:
		var cc: Color = [C_RED, C_YELLOW, C_GREEN, C_BLUE].pick_random()
		B.add(root, B.box_mesh(Vector3(0.45, 2.0, 0.03)), B.mat(cc), Vector3(center.x - 0.72, center.y, z + 0.08), Vector3.ZERO, Vector3.ONE, false)
		B.add(root, B.box_mesh(Vector3(0.45, 2.0, 0.03)), B.mat(cc), Vector3(center.x + 0.72, center.y, z + 0.08), Vector3.ZERO, Vector3.ONE, false)


func _build_flag() -> void:
	var base := Vector3(-10.8, 0, -20.6)
	B.box(static_root, Vector3(1.2, 0.5, 1.2), base + Vector3(0, 0.25, 0), Color("a9a6ad"))
	B.snow_lump(static_root, base + Vector3(0, 0.5, 0), 0.6, 0.25)
	B.cyl(static_root, 0.07, 0.1, 9.0, base + Vector3(0, 4.5, 0), Color("d7dbe3"))
	B.add(static_root, B.sphere_mesh(0.16, 12), B.mat(C_YELLOW, 0.25, {"metal": 0.8}), base + Vector3(0, 9.1, 0))
	B.solid_cyl(collider_root, 0.5, 2.0, base)
	# Türk bayrağı (doku kodla çizilir, gölgelendirici ile dalgalanır)
	var q := QuadMesh.new()
	q.size = Vector2(3.0, 2.0)
	q.subdivide_width = 16
	q.subdivide_depth = 4
	var fm := B.shader_mat("res://shaders/flag.gdshader", {"flag_tex": _make_flag_texture()})
	var flag := B.add(dynamic_root, q, fm, base + Vector3(1.6, 7.7, 0))
	flag.set_meta("nobatch", true)


func _make_flag_texture() -> ImageTexture:
	var w := 192
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var red := Color("e30a17")
	img.fill(red)
	var g := float(h)
	var c1 := Vector2(g * 0.5, g * 0.5)
	var r1 := g * 0.25
	var c2 := Vector2(g * 0.5 + g * 0.0625, g * 0.5)
	var r2 := g * 0.2
	var star_c := Vector2(g * 0.83, g * 0.5)
	var star_r := g * 0.125
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var in_moon := p.distance_to(c1) < r1 and p.distance_to(c2) >= r2
			if in_moon or _in_star(p, star_c, star_r):
				img.set_pixel(x, y, Color.WHITE)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _in_star(p: Vector2, c: Vector2, r: float) -> bool:
	# Bir ucu sola (hilale) bakan beş köşeli yıldız
	var pts: PackedVector2Array = []
	for i in 10:
		var a := PI + i * TAU / 10.0
		var rr := r if i % 2 == 0 else r * 0.382
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return Geometry2D.is_point_in_polygon(p, pts)

# ================================================================== çit

func _build_fence() -> void:
	var segs := [
		[Vector3(-HALF_W, 0, -HALF_D), Vector3(-HALF_W, 0, HALF_D)],
		[Vector3(HALF_W, 0, -HALF_D), Vector3(HALF_W, 0, HALF_D)],
		[Vector3(-HALF_W, 0, HALF_D), Vector3(-3.6, 0, HALF_D)],
		[Vector3(3.6, 0, HALF_D), Vector3(HALF_W, 0, HALF_D)],
		[Vector3(-HALF_W, 0, -HALF_D), Vector3(-22.5, 0, -HALF_D)],
		[Vector3(22.5, 0, -HALF_D), Vector3(HALF_W, 0, -HALF_D)],
	]
	for s in segs:
		_fence_line(s[0], s[1])
	# Bahçe kapısı (kapalı demir kapı + tuğla direkler)
	for sx in [-3.6, 3.6]:
		B.box(static_root, Vector3(1.0, 2.4, 1.0), Vector3(sx, 1.2, HALF_D), C_BRICK)
		B.box(static_root, Vector3(1.2, 0.2, 1.2), Vector3(sx, 2.5, HALF_D), C_TRIM)
		B.snow_lump(static_root, Vector3(sx, 2.6, HALF_D), 0.6, 0.5)
		B.add(static_root, B.sphere_mesh(0.2, 10), B.mat(Color("ffe2a0"), 0.3, {"emit": 2.0}), Vector3(sx, 3.0, HALF_D))
	for i in 13:
		var x := -3.0 + i * 0.5
		B.cyl(static_root, 0.035, 0.035, 1.8, Vector3(x, 0.95, HALF_D), Color("2d3442"), Vector3.ZERO, 6)
		B.add(static_root, B.cyl_mesh(0.0, 0.06, 0.18, 6), B.mat(C_YELLOW, 0.3, {"metal": 0.6}), Vector3(x, 1.94, HALF_D))
	B.box(static_root, Vector3(6.2, 0.1, 0.1), Vector3(0, 1.6, HALF_D), Color("2d3442"))
	B.box(static_root, Vector3(6.2, 0.1, 0.1), Vector3(0, 0.3, HALF_D), Color("2d3442"))
	B.solid_box(collider_root, Vector3(8.0, 3, 1.0), Vector3(0, 1.5, HALF_D))


func _fence_line(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var length := d.length()
	var dir := d / length
	var yaw := rad_to_deg(atan2(dir.x, dir.z))
	var n := int(ceil(length / 2.4))
	for i in n + 1:
		var p := a + dir * (length * i / n)
		B.box(static_root, Vector3(0.2, 1.4, 0.2), p + Vector3(0, 0.7, 0), C_WOOD_DARK)
		B.snow_lump(static_root, p + Vector3(0, 1.42, 0), 0.16, 0.6)
	var mid := (a + b) * 0.5
	for ry in [0.45, 1.05]:
		B.box(static_root, Vector3(0.1, 0.16, length), mid + Vector3(0, ry, 0), C_WOOD, Vector3(0, yaw, 0))
	B.box(static_root, Vector3(0.16, 0.06, length), mid + Vector3(0, 1.16, 0), C_SNOW, Vector3(0, yaw, 0))
	# Çit dibinde kar setleri
	var side := Vector3(-dir.z, 0, dir.x)
	if (mid + side).length() > mid.length():
		side = -side
	B.snow_bank_line(static_root, a + side * 0.7, b + side * 0.7, _rng, 0.6, 0.95, 0.4)
	B.solid_box(collider_root, Vector3(0.6, 3, length + 0.6), mid + Vector3(0, 1.5, 0), yaw)

# ================================================================== oyun parkı

func _build_playground() -> void:
	_swing_set(Vector3(-25.5, 0, -12.0))
	_slide(Vector3(-25.0, 0, -2.5))
	_seesaw(Vector3(-17.5, 0, -7.0))


func _swing_set(p: Vector3) -> void:
	var r := static_root
	for sx in [-2.3, 2.3]:
		B.rod(r, p + Vector3(sx, 0, -1.0), p + Vector3(sx, 3.2, 0), 0.08, C_BLUE)
		B.rod(r, p + Vector3(sx, 0, 1.0), p + Vector3(sx, 3.2, 0), 0.08, C_BLUE)
	B.rod(r, p + Vector3(-2.5, 3.2, 0), p + Vector3(2.5, 3.2, 0), 0.09, C_RED)
	B.box(r, Vector3(5.0, 0.08, 0.2), p + Vector3(0, 3.32, 0), C_SNOW)
	var seat_cols := [C_YELLOW, C_GREEN]
	for i in 2:
		var piv := Node3D.new()
		piv.position = p + Vector3(-1.1 + i * 2.2, 3.2, 0)
		dynamic_root.add_child(piv)
		for cx in [-0.3, 0.3]:
			B.add(piv, B.cyl_mesh(0.02, 0.02, 2.3, 6), B.mat(Color("9aa3b5"), 0.4, {"metal": 0.6}), Vector3(cx, -1.15, 0))
		B.add(piv, B.box_mesh(Vector3(0.8, 0.08, 0.35)), B.mat(seat_cols[i]), Vector3(0, -2.3, 0))
		B.add(piv, B.box_mesh(Vector3(0.7, 0.05, 0.28)), B.mat(C_SNOW), Vector3(0, -2.24, 0))
		_swings.append(piv)
	B.solid_box(collider_root, Vector3(0.6, 3, 2.2), p + Vector3(-2.3, 1.5, 0))
	B.solid_box(collider_root, Vector3(0.6, 3, 2.2), p + Vector3(2.3, 1.5, 0))


func _slide(p: Vector3) -> void:
	var r := static_root
	# Platform direkleri
	for c in [Vector2(-0.7, -0.7), Vector2(0.7, -0.7), Vector2(-0.7, 0.7), Vector2(0.7, 0.7)]:
		B.cyl(r, 0.08, 0.08, 3.6, p + Vector3(c.x, 1.8, c.y), C_RED)
	B.box(r, Vector3(1.6, 0.15, 1.6), p + Vector3(0, 2.0, 0), C_YELLOW)
	B.box(r, Vector3(1.5, 0.06, 1.5), p + Vector3(0, 2.1, 0), C_SNOW)
	# Çatı
	B.add(r, B.prism_mesh(Vector3(1.9, 0.9, 1.9)), B.mat(C_BLUE), p + Vector3(0, 4.05, 0))
	B.add(r, B.prism_mesh(Vector3(1.8, 0.8, 1.7)), B.mat(C_SNOW, 0.95), p + Vector3(0, 4.2, 0))
	# Merdiven (arkada, -X)
	B.rod(r, p + Vector3(-2.2, 0, -0.45), p + Vector3(-0.75, 2.05, -0.45), 0.05, C_BLUE)
	B.rod(r, p + Vector3(-2.2, 0, 0.45), p + Vector3(-0.75, 2.05, 0.45), 0.05, C_BLUE)
	for i in 5:
		var t := (i + 0.6) / 6.0
		var q := p + Vector3(lerpf(-2.2, -0.75, t), lerpf(0, 2.05, t), 0)
		B.box(r, Vector3(0.1, 0.06, 0.9), q, C_YELLOW)
	# Kaydırak oluğu (+X yönüne iner)
	var a := p + Vector3(0.8, 2.0, 0)
	var b := p + Vector3(4.2, 0.25, 0)
	var mid := (a + b) * 0.5
	var ang := rad_to_deg(atan2(a.y - b.y, b.x - a.x))
	var length := Vector2(b.x - a.x, a.y - b.y).length()
	B.box(r, Vector3(length, 0.08, 0.9), mid, C_YELLOW, Vector3(0, 0, -ang))
	B.box(r, Vector3(length, 0.25, 0.08), mid + Vector3(0, 0.12, -0.45), C_ORANGE, Vector3(0, 0, -ang))
	B.box(r, Vector3(length, 0.25, 0.08), mid + Vector3(0, 0.12, 0.45), C_ORANGE, Vector3(0, 0, -ang))
	B.box(r, Vector3(length * 0.9, 0.05, 0.6), mid + Vector3(0, 0.07, 0), C_SNOW, Vector3(0, 0, -ang))
	B.snow_lump(r, b + Vector3(0.6, -0.25, 0), 0.8, 0.4)
	B.solid_box(collider_root, Vector3(1.8, 3, 1.8), p + Vector3(0, 1.5, 0))
	B.solid_box(collider_root, Vector3(length, 1.2, 1.0), mid + Vector3(0, -0.4, 0))


func _seesaw(p: Vector3) -> void:
	var r := static_root
	B.add(r, B.prism_mesh(Vector3(0.8, 0.7, 0.6)), B.mat(C_GREEN), p + Vector3(0, 0.35, 0))
	B.box(r, Vector3(4.0, 0.12, 0.45), p + Vector3(0, 0.62, 0), C_RED, Vector3(0, 0, 10))
	B.box(r, Vector3(3.6, 0.06, 0.35), p + Vector3(0, 0.7, 0), C_SNOW, Vector3(0, 0, 10))
	for sx in [-1.6, 1.6]:
		var y: float = 0.62 + sx * tan(deg_to_rad(10)) + 0.25
		B.add(r, B.torus_mesh(0.12, 0.17, 12, 6), B.mat(C_YELLOW), p + Vector3(sx * 0.95, y, 0), Vector3(90, 0, 0))
	B.solid_box(collider_root, Vector3(4.0, 1.0, 0.6), p + Vector3(0, 0.5, 0), 0)

# ================================================================== basketbol sahası

func _build_court() -> void:
	var c := Vector3(21, 0, -10)
	var size := Vector2(16, 13)
	B.box(static_root, Vector3(size.x, 0.04, size.y), c + Vector3(0, 0.02, 0), C_ASPHALT, Vector3.ZERO, 0.9)
	var lc := Color("f2f2f2")
	var ly := 0.05
	var lines := [
		[Vector3(0, ly, -size.y * 0.5 + 0.4), Vector3(size.x - 0.8, 0.01, 0.1)],
		[Vector3(0, ly, size.y * 0.5 - 0.4), Vector3(size.x - 0.8, 0.01, 0.1)],
		[Vector3(-size.x * 0.5 + 0.4, ly, 0), Vector3(0.1, 0.01, size.y - 0.8)],
		[Vector3(size.x * 0.5 - 0.4, ly, 0), Vector3(0.1, 0.01, size.y - 0.8)],
		[Vector3(0, ly, 0), Vector3(0.1, 0.01, size.y - 0.8)],
	]
	for l in lines:
		B.add(static_root, B.box_mesh(l[1]), B.mat(lc), c + l[0], Vector3.ZERO, Vector3.ONE, false)
	B.add(static_root, B.torus_mesh(1.6, 1.72, 32, 4), B.mat(lc), c + Vector3(0, ly, 0), Vector3.ZERO, Vector3(1, 0.05, 1), false)
	# Boyalı anahtar alanları
	for sx in [-1, 1]:
		B.add(static_root, B.box_mesh(Vector3(3.2, 0.01, 3.6)), B.mat(C_ORANGE, 0.9), c + Vector3(sx * (size.x * 0.5 - 2.0), ly - 0.005, 0), Vector3.ZERO, Vector3.ONE, false)
		_hoop(c + Vector3(sx * (size.x * 0.5 - 0.2), 0, 0), -sx)
	# Saha kenarına kürenmiş kar
	for sz in [-1.0, 1.0]:
		var zz: float = c.z + sz * (size.y * 0.5 + 0.4)
		B.snow_bank_line(static_root, Vector3(c.x - size.x * 0.5, 0, zz), Vector3(c.x + size.x * 0.5, 0, zz), _rng, 0.5, 0.75, 0.4)


func _hoop(p: Vector3, facing: int) -> void:
	var r := static_root
	B.cyl(r, 0.12, 0.14, 3.6, p + Vector3(0, 1.8, 0), C_METAL)
	B.box(r, Vector3(0.9, 0.12, 0.12), p + Vector3(facing * 0.45, 3.5, 0), C_METAL)
	var bp := p + Vector3(facing * 0.9, 3.6, 0)
	B.box(r, Vector3(0.08, 1.2, 1.9), bp, Color.WHITE)
	B.box(r, Vector3(0.09, 0.08, 0.7), bp + Vector3(0, -0.05, 0), C_ORANGE)
	B.box(r, Vector3(0.09, 0.5, 0.08), bp + Vector3(0, -0.28, -0.33), C_ORANGE)
	B.box(r, Vector3(0.09, 0.5, 0.08), bp + Vector3(0, -0.28, 0.33), C_ORANGE)
	B.box(r, Vector3(0.12, 0.08, 1.85), bp + Vector3(0, 0.62, 0), C_SNOW)
	var rim := bp + Vector3(facing * 0.35, -0.5, 0)
	B.add(r, B.torus_mesh(0.22, 0.26, 16, 6), B.mat(C_ORANGE, 0.4), rim)
	var net := B.add(r, B.cyl_mesh(0.23, 0.14, 0.45, 10), B.mat(Color.WHITE, 0.9, {"alpha": 0.55, "cull_off": true}), rim + Vector3(0, -0.24, 0), Vector3.ZERO, Vector3.ONE, false)
	net.set_meta("nobatch", true)
	B.solid_cyl(collider_root, 0.3, 4.0, p)

# ================================================================== gölet

func _build_pond() -> void:
	var c := Vector3(-17, 0, 13)
	var radii := Vector2(7.0, 4.6)
	ice_zones.append({"center": Vector2(c.x, c.z), "radii": radii})
	var ice := B.add(static_root, B.cyl_mesh(1.0, 1.0, 0.06, 40), B.shader_mat("res://shaders/ice.gdshader"), c + Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(radii.x, 1, radii.y), false)
	ice.set_meta("nobatch", true)
	# Kenar kar halkası
	var n := 34
	for i in n:
		var a := i * TAU / n
		var p := c + Vector3(cos(a) * (radii.x + 0.35), 0, sin(a) * (radii.y + 0.35))
		B.snow_lump(static_root, p, _rng.randf_range(0.5, 0.75), 0.4)
	# Kenarda birkaç kamış ve "KAYGAN!" levhası
	for i in 5:
		var a := 3.6 + i * 0.12
		var p := c + Vector3(cos(a) * (radii.x + 0.9), 0, sin(a) * (radii.y + 0.9))
		B.cyl(static_root, 0.03, 0.03, 1.2, p + Vector3(0, 0.6, 0), Color("8a7a4a"), Vector3(_rng.randf_range(-12, 12), 0, _rng.randf_range(-12, 12)), 5)
		B.add(static_root, B.capsule_mesh(0.06, 0.35, 6), B.mat(Color("6b4429")), p + Vector3(0, 1.25, 0))
	var sp := c + Vector3(radii.x + 1.4, 0, -radii.y + 0.6)
	B.cyl(static_root, 0.07, 0.07, 1.8, sp + Vector3(0, 0.9, 0), C_WOOD_DARK)
	B.box(static_root, Vector3(1.7, 0.8, 0.12), sp + Vector3(0, 1.75, 0), C_YELLOW)
	B.box(static_root, Vector3(1.75, 0.1, 0.18), sp + Vector3(0, 2.2, 0), C_SNOW)
	var l := B.label3d(self, "KAYGAN!", sp + Vector3(0, 1.75, 0.07), 52, Color("2b2b2b"))
	l.shaded = true
	B.solid_cyl(collider_root, 0.2, 2.0, sp)

# ================================================================== kar siperleri

func _build_forts() -> void:
	var forts := [
		[Vector3(-8, 0, -9), 15.0], [Vector3(8.5, 0, -2), -20.0], [Vector3(-7, 0, 5), 160.0],
		[Vector3(7, 0, 14), 200.0], [Vector3(21, 0, 9), 10.0], [Vector3(-26, 0, 8), 90.0],
		[Vector3(16, 0, -20), 0.0],
	]
	for f in forts:
		_fort(f[0], f[1])


func _fort(c: Vector3, yaw_deg: float) -> void:
	var holder := Node3D.new()
	holder.position = c
	holder.rotation_degrees.y = yaw_deg
	static_root.add_child(holder)
	var bricks := [C_SNOW, Color("e8f0fc"), Color("eef4fe")]
	var arc := 5
	for row in 2:
		for i in arc - row:
			var t := (i + row * 0.5) / float(arc - 1) - 0.5
			var x := t * 4.2
			var z := t * t * 2.2
			B.add(holder, B.box_mesh(Vector3(0.95, 0.5, 0.6)), B.mat(bricks[(i + row) % 3], 0.95), Vector3(x, 0.25 + row * 0.5, z), Vector3(_rng.randf_range(-3, 3), -t * 50.0, _rng.randf_range(-3, 3)))
	# Üst kenarda kar
	for i in 4:
		var t := (i + 0.5) / 4.0 - 0.5
		B.snow_lump(holder, Vector3(t * 3.4, 1.0, t * t * 2.0), 0.55, 0.35)
	# Kalenin bir ucunda renkli bayrak
	var fcol: Color = [C_RED, C_YELLOW, C_GREEN, C_ORANGE, Color("b46cf0"), C_BLUE][_rng.randi() % 6]
	var fx := 2.1 if _rng.randf() < 0.5 else -2.1
	B.cyl(holder, 0.035, 0.035, 2.0, Vector3(fx, 1.5, 1.0), C_WOOD)
	B.add(holder, B.prism_mesh(Vector3(0.5, 0.7, 0.03)), B.mat(fcol, 0.8), Vector3(fx + 0.32, 2.25, 1.0), Vector3(0, 0, -90), Vector3.ONE, false)
	# Önündeki kartopu stoku
	for i in 4:
		B.add(holder, B.sphere_mesh(0.16, 10), B.mat(C_SNOW, 0.9), Vector3(-0.5 + (i % 3) * 0.32, 0.16 + (i / 3) * 0.26, -0.75))
	# Çarpışma: üç parçalı yay
	for k in 3:
		var t := (k - 1) * 0.36
		var col := StaticBody3D.new()
		col.collision_layer = B.LAYER_WORLD
		col.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(1.6, 1.1, 0.7)
		cs.shape = sh
		col.add_child(cs)
		col.position = Vector3(t * 4.2, 0.55, t * t * 2.2)
		col.rotation.y = deg_to_rad(-t * 50.0)
		holder.add_child(col)

# ================================================================== kar yığınları

func _build_snow_piles() -> void:
	var piles := [Vector3(12, 0, 19), Vector3(-26, 0, -19.5), Vector3(26, 0, 1.5), Vector3(-10, 0, 19.5), Vector3(-12, 0, -2)]
	for p in piles:
		snow_piles.append(p)
		B.snow_lump(static_root, p, 1.3, 0.55)
		B.snow_lump(static_root, p + Vector3(0.8, 0, 0.5), 0.9, 0.6)
		B.snow_lump(static_root, p + Vector3(-0.7, 0, 0.6), 0.8, 0.55)
		B.snow_lump(static_root, p + Vector3(0.1, 0.55, 0.1), 0.7, 0.6)
		# Yığına saplanmış kürek
		var sh := Node3D.new()
		sh.position = p + Vector3(0.5, 0.7, -0.3)
		sh.rotation_degrees = Vector3(18, 30, -12)
		static_root.add_child(sh)
		B.cyl(sh, 0.035, 0.035, 1.3, Vector3(0, 0.6, 0), C_WOOD)
		B.box(sh, Vector3(0.3, 0.06, 0.08), Vector3(0, 1.25, 0), C_RED)
		B.box(sh, Vector3(0.4, 0.45, 0.05), Vector3(0, -0.15, 0), C_RED)

# ================================================================== ağaçlar

func _build_trees() -> void:
	var pines := [
		Vector3(-29, 0, -21), Vector3(29, 0, -21), Vector3(-29.5, 0, -6), Vector3(29.5, 0, 6),
		Vector3(-29.5, 0, 4.5),
	]
	for p in pines:
		pine_tree(static_root, p, _rng.randf_range(1.0, 1.35))
		B.solid_cyl(collider_root, 0.6, 3.0, p)
	var bare := [Vector3(-12, 0, -17), Vector3(12.5, 0, -17.5), Vector3(-21, 0, 1.5), Vector3(13, 0, 8), Vector3(27, 0, 13)]
	for p in bare:
		bare_tree(static_root, p, _rng.randf_range(0.9, 1.15))
		B.solid_cyl(collider_root, 0.4, 3.0, p)


func pine_tree(parent: Node3D, p: Vector3, s: float) -> void:
	B.cyl(parent, 0.18 * s, 0.26 * s, 1.4 * s, p + Vector3(0, 0.7 * s, 0), C_WOOD_DARK)
	var y := 0.9 * s
	var layers := 4
	for i in layers:
		var t := float(i) / layers
		var r := lerpf(2.0, 0.7, t) * s
		var h := lerpf(2.0, 1.4, t) * s
		var col := C_PINE if i % 2 == 0 else C_PINE_LIGHT
		B.add(parent, B.cyl_mesh(0.0, r, h, 10), B.mat(col), p + Vector3(0, y + h * 0.5, 0), Vector3(0, i * 17, 0))
		B.add(parent, B.cyl_mesh(0.0, r * 0.82, h * 0.62, 10), B.mat(C_SNOW, 0.95), p + Vector3(0, y + h * 0.69 + 0.04, 0), Vector3(0, i * 17 + 9, 0))
		y += h * 0.55
	B.snow_lump(parent, p + Vector3(0, y + 0.55 * s, 0), 0.22 * s, 0.9)


func bare_tree(parent: Node3D, p: Vector3, s: float) -> void:
	var trunk_top := p + Vector3(0, 2.6 * s, 0)
	B.add(parent, B.cyl_mesh(0.16 * s, 0.3 * s, 2.6 * s, 8), B.mat(C_WOOD_DARK), p + Vector3(0, 1.3 * s, 0))
	_branch(parent, trunk_top, Vector3.UP, 1.6 * s, 0.15 * s, 0)
	B.snow_lump(parent, p + Vector3(0, 0, 0), 0.7 * s, 0.35)


func _branch(parent: Node3D, from: Vector3, dir: Vector3, length: float, r: float, depth: int) -> void:
	var to := from + dir * length
	B.rod(parent, from, to, r, C_WOOD_DARK, 6)
	# Dalın üstündeki kar
	if dir.y < 0.95:
		B.rod(parent, from + Vector3(0, r * 0.9, 0), to + Vector3(0, r * 0.7, 0), r * 0.75, C_SNOW, 6)
	if depth >= 2:
		B.add(parent, B.sphere_mesh(r * 1.6, 8), B.mat(C_SNOW, 0.95), to)
		return
	var count := 3 if depth == 0 else 2
	for i in count:
		var yaw := _rng.randf_range(0, TAU) if depth > 0 else (i * TAU / count + _rng.randf_range(-0.3, 0.3))
		var up := _rng.randf_range(0.45, 0.8)
		var nd := Vector3(cos(yaw), up * 1.4, sin(yaw)).normalized()
		_branch(parent, to - dir * length * 0.1, nd, length * 0.62, r * 0.62, depth + 1)

# ================================================================== ayrıntılar

func _build_details() -> void:
	# Yol kenarı fenerleri
	for z in [-14.0, -2.0, 10.0, 20.0]:
		_lamp(Vector3(-3.6, 0, z))
		_lamp(Vector3(3.6, 0, z + 5.0))
	# Banklar ve çöp kutuları
	_bench(Vector3(-4.2, 0, -6.5), 90)
	_bench(Vector3(4.2, 0, 3.5), -90)
	_bench(Vector3(21, 0, -18.2), 0)
	_bench(Vector3(-17, 0, 6.6), 180)
	_bin(Vector3(-4.2, 0, -4.3))
	_bin(Vector3(4.3, 0, 6.0))
	_bin(Vector3(24.5, 0, -18.4))
	# Bisiklet parkı
	var bp := Vector3(-13, 0, -21.5)
	for i in 5:
		var x := bp.x + i * 0.7
		B.add(static_root, B.torus_mesh(0.35, 0.42, 16, 6), B.mat(Color("9aa3b5"), 0.4, {"metal": 0.6}), Vector3(x, 0.0, bp.z), Vector3(0, 90, 90), Vector3(1, 1, 1))
	B.box(static_root, Vector3(3.4, 0.06, 0.12), Vector3(bp.x + 1.4, 0.43, bp.z), C_SNOW)
	_bike(Vector3(bp.x + 0.7, 0, bp.z + 0.05), C_RED)
	_bike(Vector3(bp.x + 2.1, 0, bp.z + 0.05), C_GREEN)
	B.solid_box(collider_root, Vector3(3.6, 1.0, 1.4), Vector3(bp.x + 1.4, 0.5, bp.z))
	# Duyuru panosu
	var nb := Vector3(10.5, 0, -21.2)
	for sx in [-1.0, 1.0]:
		B.cyl(static_root, 0.06, 0.06, 2.2, nb + Vector3(sx, 1.1, 0), C_WOOD_DARK)
	B.box(static_root, Vector3(2.4, 1.3, 0.12), nb + Vector3(0, 1.6, 0), Color("c9a27a"))
	B.box(static_root, Vector3(2.6, 0.12, 0.3), nb + Vector3(0, 2.3, 0), C_SNOW)
	var papers := [Color.WHITE, C_YELLOW, Color("a8e6ff"), Color("ffc1d9")]
	for i in 4:
		B.add(static_root, B.box_mesh(Vector3(0.45, 0.55, 0.02)), B.mat(papers[i]), nb + Vector3(-0.8 + i * 0.53, 1.6 + (i % 2) * 0.12, 0.07), Vector3(0, 0, _rng.randf_range(-6, 6)), Vector3.ONE, false)
	B.solid_box(collider_root, Vector3(2.6, 2.0, 0.4), nb + Vector3(0, 1, 0))


# ================================================================== kar şenliği süsleri

func _build_festival() -> void:
	# Fenerler arasında zikzak bayrak dizileri (yolun iki yanı)
	# Yolun iki kenarında fenerden fenere uzanan bayrak dizileri (oyuncuyu örtmesin diye yolun üstünden geçmez)
	var rows := [[Vector3(-3.6, 0, -14), Vector3(-3.6, 0, -2), Vector3(-3.6, 0, 10), Vector3(-3.6, 0, 20)],
		[Vector3(3.6, 0, -9), Vector3(3.6, 0, 3), Vector3(3.6, 0, 15)]]
	for row in rows:
		for i in row.size() - 1:
			_bunting(row[i] + Vector3(0, 3.45, 0), row[i + 1] + Vector3(0, 3.45, 0), 0.9)
	# Salıncak ile kaydırak arasına da bir dizi
	_bunting(Vector3(-25.5, 3.3, -11.0), Vector3(-25.0, 3.9, -2.5), 0.6)
	# Bahçe kapısının hemen içinde "KAR ŞENLİĞİ" takı (kamera güneyden baktığı için okunur)
	var z := 23.3
	for sx in [-4.4, 4.4]:
		B.cyl(static_root, 0.09, 0.12, 4.8, Vector3(sx, 2.4, z), C_WOOD_DARK)
		B.snow_lump(static_root, Vector3(sx, 4.85, z), 0.16, 0.8)
		B.snow_lump(static_root, Vector3(sx, 0, z), 0.45, 0.4)
		B.solid_cyl(collider_root, 0.22, 3.0, Vector3(sx, 0, z))
	B.rod(static_root, Vector3(-4.4, 4.55, z), Vector3(4.4, 4.55, z), 0.025, Color("e9e2d0"), 6)
	B.box(static_root, Vector3(6.6, 1.15, 0.06), Vector3(0, 4.0, z), Color("e8f4ff"))
	B.box(static_root, Vector3(6.8, 0.14, 0.08), Vector3(0, 4.6, z), C_RED)
	B.box(static_root, Vector3(6.8, 0.14, 0.08), Vector3(0, 3.4, z), C_RED)
	for sx in [-3.35, 3.35]:
		B.box(static_root, Vector3(0.14, 1.3, 0.08), Vector3(sx, 4.0, z), C_RED)
		B.rod(static_root, Vector3(sx, 4.6, z), Vector3(sx * 1.31, 4.55, z), 0.02, Color("e9e2d0"), 4)
	var t := B.label3d(self, "KAR ŞENLİĞİ", Vector3(0.0, 4.0, z + 0.05), 76, Color("2e6fbf"))
	t.shaded = true
	# Afişin iki yanında kar tanesi süsleri
	for sx in [-2.95, 2.95]:
		for k in 3:
			B.add(static_root, B.box_mesh(Vector3(0.56, 0.07, 0.02)), B.mat(Color("6fb6f2"), 0.6), Vector3(sx, 4.0, z + 0.05), Vector3(0, 0, k * 60.0), Vector3.ONE, false)
	# Afişin altında bayrak dizisi
	_bunting(Vector3(-4.4, 3.3, z), Vector3(-3.3, 3.35, z), 0.15)
	_bunting(Vector3(3.3, 3.35, z), Vector3(4.4, 3.3, z), 0.15)
	# Kızaklar (yığınlara ve setlere yaslanmış)
	_sled(Vector3(-21.5, 0, -4.2), 35.0, C_RED)
	_sled(Vector3(-23.8, 0, 1.2), -70.0, C_BLUE)
	_sled(Vector3(23.6, 0, 18.4), 140.0, C_GREEN)
	_sled(Vector3(-8.4, 0, 18.6), 20.0, C_ORANGE)
	# Çocukların yaptığı kar meleği izleri ve kardan kalpler
	for p in [Vector3(-14, 0, 14), Vector3(17, 0, -4.5), Vector3(-1.0, 0, -16.5)]:
		_snow_angel(p)


func _bunting(a: Vector3, b: Vector3, sag: float) -> void:
	var cols := [C_RED, C_YELLOW, C_BLUE, C_GREEN, C_ORANGE, Color("b46cf0")]
	var d := b - a
	var length := Vector2(d.x, d.z).length()
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	var steps := 10
	var prev := a
	for i in range(1, steps + 1):
		var k := float(i) / steps
		var q := a.lerp(b, k) - Vector3(0, sin(k * PI) * sag, 0)
		B.rod(static_root, prev, q, 0.018, Color("f2efe6"), 4)
		prev = q
	var n := int(length / 0.55)
	for i in n:
		var k := (i + 0.5) / n
		var q := a.lerp(b, k) - Vector3(0, sin(k * PI) * sag, 0)
		var c: Color = cols[i % cols.size()]
		B.add(static_root, B.prism_mesh(Vector3(0.32, 0.42, 0.02)), B.mat(c, 0.8), q - Vector3(0, 0.22, 0), Vector3(0, yaw, 180), Vector3.ONE, false)


func _sled(p: Vector3, yaw: float, col: Color) -> void:
	var h := Node3D.new()
	h.position = p
	h.rotation_degrees = Vector3(0, yaw, 0)
	static_root.add_child(h)
	# Kızak hafifçe eğik dursun (ön ucu karın üstünde)
	var body := Node3D.new()
	body.rotation_degrees.x = -12
	body.position.y = 0.12
	h.add_child(body)
	for sx in [-0.32, 0.32]:
		B.box(body, Vector3(0.06, 0.06, 1.4), Vector3(sx, 0.0, 0.0), C_METAL)
		B.add(body, B.torus_mesh(0.14, 0.2, 12, 6), B.mat(C_METAL), Vector3(sx, 0.17, -0.7), Vector3(0, 90, 0), Vector3(1, 1, 1))
		for zz in [-0.4, 0.4]:
			B.box(body, Vector3(0.05, 0.22, 0.05), Vector3(sx, 0.12, zz), C_METAL)
	B.box(body, Vector3(0.8, 0.07, 1.2), Vector3(0, 0.25, 0.05), col)
	for i in 3:
		B.box(body, Vector3(0.82, 0.02, 0.05), Vector3(0, 0.29, -0.35 + i * 0.35), col.darkened(0.25))
	B.box(body, Vector3(0.6, 0.04, 0.5), Vector3(0, 0.3, 0.25), C_SNOW)
	# Çekme ipi
	B.rod(body, Vector3(-0.25, 0.3, -0.75), Vector3(0.1, 0.02, -1.3), 0.015, C_YELLOW, 4)
	B.rod(body, Vector3(0.25, 0.3, -0.75), Vector3(0.1, 0.02, -1.3), 0.015, C_YELLOW, 4)


func _snow_angel(p: Vector3) -> void:
	# Basık, hafif gölgeli girintiler: gövde, kanatlar ve bacaklar
	var c := C_SNOW_SHADE
	var r := static_root
	B.add(r, B.sphere_mesh(0.5, 12), B.mat(c, 0.95), p + Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(0.75, 0.03, 1.2), false)
	B.add(r, B.sphere_mesh(0.3, 12), B.mat(c, 0.95), p + Vector3(0, 0.0, -0.85), Vector3.ZERO, Vector3(1, 0.03, 1), false)
	for sx in [-1.0, 1.0]:
		B.add(r, B.sphere_mesh(0.5, 12), B.mat(c, 0.95), p + Vector3(sx * 0.65, 0.0, -0.3), Vector3(0, sx * 35.0, 0), Vector3(1.4, 0.03, 0.5), false)
		B.add(r, B.sphere_mesh(0.4, 12), B.mat(c, 0.95), p + Vector3(sx * 0.35, 0.0, 0.75), Vector3(0, sx * 20.0, 0), Vector3(0.6, 0.03, 1.1), false)


func _lamp(p: Vector3) -> void:
	B.cyl(static_root, 0.07, 0.11, 3.6, p + Vector3(0, 1.8, 0), Color("2d3442"))
	B.cyl(static_root, 0.16, 0.16, 0.25, p + Vector3(0, 0.12, 0), Color("2d3442"))
	B.add(static_root, B.cyl_mesh(0.12, 0.26, 0.3, 10), B.mat(Color("2d3442")), p + Vector3(0, 3.95, 0))
	B.add(static_root, B.sphere_mesh(0.2, 10), B.mat(Color("ffe2a0"), 0.3, {"emit": 3.0}), p + Vector3(0, 3.7, 0))
	B.add(static_root, B.cyl_mesh(0.0, 0.3, 0.2, 10), B.mat(C_SNOW), p + Vector3(0, 4.18, 0))
	B.solid_cyl(collider_root, 0.25, 3.0, p)


func _bench(p: Vector3, yaw: float) -> void:
	var h := Node3D.new()
	h.position = p
	h.rotation_degrees.y = yaw
	static_root.add_child(h)
	for sx in [-0.85, 0.85]:
		B.box(h, Vector3(0.08, 0.45, 0.5), Vector3(sx, 0.22, 0), C_METAL)
		B.box(h, Vector3(0.08, 0.5, 0.06), Vector3(sx, 0.7, 0.24), C_METAL)
	for i in 3:
		B.box(h, Vector3(2.0, 0.06, 0.14), Vector3(0, 0.47, -0.17 + i * 0.17), C_WOOD)
	for i in 2:
		B.box(h, Vector3(2.0, 0.14, 0.05), Vector3(0, 0.68 + i * 0.2, 0.26), C_WOOD, Vector3(-10, 0, 0))
	B.box(h, Vector3(1.85, 0.08, 0.4), Vector3(0, 0.54, -0.02), C_SNOW)
	B.box(h, Vector3(1.9, 0.06, 0.08), Vector3(0, 0.98, 0.28), C_SNOW)
	var sb := B.solid_box(collider_root, Vector3(2.1, 1.0, 0.7), p + Vector3(0, 0.5, 0), yaw)
	sb.rotation_degrees.y = yaw


func _bin(p: Vector3) -> void:
	B.cyl(static_root, 0.3, 0.26, 0.9, p + Vector3(0, 0.45, 0), Color("3c8a5f"))
	B.cyl(static_root, 0.33, 0.33, 0.08, p + Vector3(0, 0.92, 0), Color("2f6b4f"))
	B.snow_lump(static_root, p + Vector3(0, 0.97, 0), 0.3, 0.5)
	B.solid_cyl(collider_root, 0.35, 1.0, p)


func _bike(p: Vector3, col: Color) -> void:
	var wheel := B.torus_mesh(0.26, 0.31, 16, 6)
	var wm := B.mat(Color("2b2b2b"))
	B.add(static_root, wheel, wm, p + Vector3(0, 0.31, -0.5), Vector3(0, 0, 90))
	B.add(static_root, wheel, wm, p + Vector3(0, 0.31, 0.5), Vector3(0, 0, 90))
	B.rod(static_root, p + Vector3(0, 0.31, -0.5), p + Vector3(0, 0.65, 0.05), 0.03, col)
	B.rod(static_root, p + Vector3(0, 0.65, 0.05), p + Vector3(0, 0.31, 0.5), 0.03, col)
	B.rod(static_root, p + Vector3(0, 0.65, 0.05), p + Vector3(0, 0.75, -0.45), 0.03, col)
	B.box(static_root, Vector3(0.12, 0.05, 0.25), p + Vector3(0, 0.72, 0.05), Color("2b2b2b"))
	B.rod(static_root, p + Vector3(-0.22, 0.85, -0.45), p + Vector3(0.22, 0.85, -0.45), 0.025, Color("2b2b2b"))

# ================================================================== dış çevre

func _build_outside() -> void:
	# Çitin dışındaki çam ormanı
	for i in 110:
		var p := Vector3(_rng.randf_range(-70, 70), 0, _rng.randf_range(-60, 60))
		var inside := absf(p.x) < HALF_W + 3 and absf(p.z) < HALF_D + 3
		var behind_school := absf(p.x) < 24 and p.z < -HALF_D and p.z > -36
		if inside or behind_school:
			continue
		if p.z > HALF_D and p.z < HALF_D + 12 and absf(p.x) < HALF_W + 4:
			continue
		pine_tree(static_root, p, _rng.randf_range(1.0, 1.8))
	# Doğu tarafta park etmiş okul servisi
	_bus(Vector3(39, 0, -4))
	# Batı tarafta küçük evler
	_house(Vector3(-42, 0, -6), C_YELLOW, 90)
	_house(Vector3(-43, 0, 10), Color("9fd3ff"), 90)
	_house(Vector3(44, 0, 14), Color("ffb3c7"), -90)


func _bus(p: Vector3) -> void:
	var h := Node3D.new()
	h.position = p
	static_root.add_child(h)
	B.box(h, Vector3(2.6, 2.4, 9.0), Vector3(0, 1.6, 0), C_YELLOW)
	B.box(h, Vector3(2.62, 0.25, 9.02), Vector3(0, 0.6, 0), Color("2b2b2b"))
	B.box(h, Vector3(2.65, 0.75, 7.0), Vector3(0, 2.15, 0.6), Color("3e4a5e"))
	for i in 6:
		B.box(h, Vector3(2.68, 0.8, 0.12), Vector3(0, 2.15, -2.6 + i * 1.15), C_YELLOW)
	B.box(h, Vector3(2.5, 0.3, 8.8), Vector3(0, 2.95, 0), C_SNOW)
	for z in [-3.0, 3.0]:
		for sx in [-1.25, 1.25]:
			B.add(h, B.cyl_mesh(0.5, 0.5, 0.35, 14), B.mat(Color("222222")), Vector3(sx, 0.5, z), Vector3(0, 0, 90))
	B.add(h, B.sphere_mesh(0.15, 8), B.mat(Color("fff6cc"), 0.3, {"emit": 2.0}), Vector3(-0.9, 1.0, -4.52))
	B.add(h, B.sphere_mesh(0.15, 8), B.mat(Color("fff6cc"), 0.3, {"emit": 2.0}), Vector3(0.9, 1.0, -4.52))
	var l := B.label3d(self, "OKUL TAŞITI", p + Vector3(-1.33, 1.45, 0), 70, Color("2b2b2b"))
	l.rotation_degrees.y = -90


func _house(p: Vector3, col: Color, yaw: float) -> void:
	var h := Node3D.new()
	h.position = p
	h.rotation_degrees.y = yaw
	static_root.add_child(h)
	B.box(h, Vector3(7, 4, 6), Vector3(0, 2, 0), col)
	B.add(h, B.prism_mesh(Vector3(7.6, 2.6, 6.6)), B.mat(C_ROOF), Vector3(0, 5.3, 0))
	B.add(h, B.prism_mesh(Vector3(7.4, 2.4, 6.4)), B.mat(C_SNOW, 0.95), Vector3(0, 5.45, 0))
	B.box(h, Vector3(1.2, 2.0, 0.1), Vector3(0, 1.0, 3.02), C_WOOD)
	for sx in [-2.2, 2.2]:
		B.add(h, B.box_mesh(Vector3(1.2, 1.1, 0.1)), B.mat(C_GLASS_LIT, 0.3, {"emit": 0.8}), Vector3(sx, 2.2, 3.02))
	B.box(h, Vector3(0.8, 1.6, 0.8), Vector3(2.0, 5.6, -1), C_BRICK_DARK)

# ================================================================== doğma noktaları

func _build_spawn_points() -> void:
	# Bahçe kenarları boyunca (çitin içinde)
	for x in [-26.0, -16.0, -6.0, 6.0, 16.0, 26.0]:
		spawn_points.append(Vector3(x, 0, HALF_D - 2.5))
	for z in [-14.0, -4.0, 6.0, 16.0]:
		spawn_points.append(Vector3(-HALF_W + 2.5, 0, z))
		spawn_points.append(Vector3(HALF_W - 2.5, 0, z))
	# Okul kapısından çıkanlar
	spawn_points.append(Vector3(0, 0, -21.5))
	spawn_points.append(Vector3(-15, 0, -20))
	spawn_points.append(Vector3(17, 0, -20))
