class_name SchoolProps
extends RefCounted
## Okulun içindeki eşyalar (hepsi kodla): sıra ve sandalye, kara tahta, pencere,
## piyano, ksilofon, davul seti, kitaplık, şövale, boya kovası, kantin masası,
## kakao makinesi, dolaplar, basket potası, kupa dolabı, saksı...
## Statik parçalar "root"a eklenir (sonra birleştirilir), hareketli parçalar ayrı tutulur.

const WOOD := Color("d6a46a")
const WOOD_D := Color("9a6a44")
const METAL := Color("7a8296")
const WHITE := Color("f7f4ee")
const DARK := Color("2a2a33")
const RAINBOW: Array[Color] = [Color("e84a4a"), Color("ff8a3d"), Color("ffc93c"), Color("4cc37a"),
	Color("2fc4a4"), Color("3a8dde"), Color("7b5cd6"), Color("ff6fae")]


static func pivot(root: Node3D, p: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = p
	n.rotation_degrees.y = yaw
	root.add_child(n)
	return n

# ------------------------------------------------------------------ sınıf

## Öğrenci sırası + arkasında sandalye (öğrenci kuzeye, tahtaya bakar)
static func desk(root: Node3D, p: Vector3, chair_col: Color, rng: RandomNumberGenerator) -> void:
	var n := pivot(root, p)
	B.box(n, Vector3(1.2, 0.07, 0.62), Vector3(0, 0.74, 0), WOOD)
	B.box(n, Vector3(1.14, 0.3, 0.04), Vector3(0, 0.55, -0.28), WOOD_D)
	for sx in [-0.55, 0.55]:
		for sz in [-0.26, 0.26]:
			B.box(n, Vector3(0.05, 0.71, 0.05), Vector3(sx, 0.355, sz), METAL)
	# Defter, kalem, bazen elma
	B.box(n, Vector3(0.34, 0.02, 0.25), Vector3(-0.22, 0.785, 0.04), RAINBOW[rng.randi() % RAINBOW.size()], Vector3(0, rng.randf_range(-25, 25), 0))
	B.add(n, B.cyl_mesh(0.018, 0.018, 0.24, 6), B.mat(Color("ffc93c")), Vector3(0.22, 0.795, 0.05), Vector3(0, rng.randf_range(-40, 40), 90))
	if rng.randf() < 0.3:
		B.add(n, B.sphere_mesh(0.07, 10), B.mat(Color("e84a4a"), 0.4), Vector3(0.38, 0.84, -0.15))
	chair(n, Vector3(0, 0, 0.62), chair_col)


static func chair(root: Node3D, p: Vector3, col: Color, yaw := 0.0) -> void:
	var n := pivot(root, p, yaw)
	B.box(n, Vector3(0.46, 0.06, 0.42), Vector3(0, 0.45, 0), col)
	B.box(n, Vector3(0.46, 0.36, 0.05), Vector3(0, 0.74, 0.2), col)
	for sx in [-0.2, 0.2]:
		for sz in [-0.18, 0.18]:
			B.box(n, Vector3(0.04, 0.45, 0.04), Vector3(sx, 0.225, sz), METAL)


static func teacher_desk(root: Node3D, p: Vector3) -> void:
	var n := pivot(root, p)
	B.box(n, Vector3(2.3, 0.08, 0.95), Vector3(0, 0.8, 0), WOOD_D)
	B.box(n, Vector3(2.2, 0.72, 0.06), Vector3(0, 0.4, 0.42), WOOD)
	for sx in [-1.05, 1.05]:
		B.box(n, Vector3(0.1, 0.78, 0.85), Vector3(sx, 0.39, 0), WOOD)
	# Kitap yığını, elma, kalemlik
	for i in 3:
		B.box(n, Vector3(0.42, 0.08, 0.3), Vector3(-0.7, 0.88 + i * 0.085, 0), RAINBOW[(i * 3) % RAINBOW.size()], Vector3(0, i * 9.0, 0))
	B.add(n, B.sphere_mesh(0.1, 12), B.mat(Color("e84a4a"), 0.35), Vector3(0.1, 0.94, 0.05))
	B.add(n, B.cyl_mesh(0.012, 0.012, 0.06, 4), B.mat(Color("6b4429")), Vector3(0.1, 1.05, 0.05))
	B.add(n, B.cyl_mesh(0.08, 0.08, 0.18, 10), B.mat(Color("3a8dde")), Vector3(0.75, 0.93, -0.1))
	for i in 3:
		B.add(n, B.cyl_mesh(0.014, 0.014, 0.26, 6), B.mat(RAINBOW[i * 2]), Vector3(0.72 + i * 0.03, 1.05, -0.1), Vector3(0, 0, -8 + i * 8))
	chair(n, Vector3(0, 0, -0.85), Color("2e4f8f"), 180)


## Kara tahta: tebeşir yazısı ve kardan adam çizimi (Buz Profesörü'nün işi!)
static func blackboard(root: Node3D, labels_root: Node3D, cx: float, z_face: float, text: String) -> Label3D:
	var y := 2.15
	B.box(root, Vector3(5.8, 2.3, 0.1), Vector3(cx, y, z_face + 0.05), WOOD_D)
	B.add(root, B.box_mesh(Vector3(5.5, 2.0, 0.04)), B.mat(Color("2f5d4a"), 0.95), Vector3(cx, y, z_face + 0.12))
	B.box(root, Vector3(5.6, 0.06, 0.16), Vector3(cx, y - 1.08, z_face + 0.15), WOOD)
	for i in 3:
		B.box(root, Vector3(0.12, 0.035, 0.035), Vector3(cx - 2.0 + i * 0.3, y - 1.03, z_face + 0.18), [WHITE, Color("ffd6e7"), Color("ffe9a0")][i])
	B.box(root, Vector3(0.3, 0.08, 0.1), Vector3(cx + 2.2, y - 1.02, z_face + 0.18), Color("3b4252"))
	var chalk := B.mat(Color("eef3f0"), 0.9, {"unshaded": true})
	# Tebeşirle çizilmiş kardan adam
	var sx := cx + 1.75
	for k in 3:
		var r: float = [0.34, 0.26, 0.19][k]
		var yy: float = y - 0.55 + [0.0, 0.52, 0.93][k]
		B.add(root, B.torus_mesh(r - 0.025, r, 24, 3), chalk, Vector3(sx, yy, z_face + 0.145), Vector3(90, 0, 0), Vector3.ONE, false)
	var l := B.label3d(labels_root, text, Vector3(cx - 0.55, y + 0.15, z_face + 0.15), 64, Color("f2f7f4"))
	l.width = 380
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.shaded = false
	return l


## Kuzey duvarındaki büyük pencere: dışarıda kar ve çam ağaçları görünür.
## Buz kaplaması "frost_root"a gider (oda kurtarılınca erir).
static func window(root: Node3D, frost_root: Node3D, frost_mat: Material, cx: float, y: float, z_face: float, w := 2.2, h := 1.8) -> void:
	B.box(root, Vector3(w + 0.3, h + 0.3, 0.12), Vector3(cx, y, z_face + 0.04), WHITE)
	B.add(root, B.box_mesh(Vector3(w, h, 0.04)), B.mat(Color("cfe8ff"), 0.2, {"emit": 0.55}), Vector3(cx, y, z_face + 0.1))
	# Dışarıdaki karlı tepe ve çamlar (camın üstünde yalancı manzara)
	B.add(root, B.box_mesh(Vector3(w, h * 0.32, 0.02)), B.mat(Color("ffffff"), 0.5, {"emit": 0.75}), Vector3(cx, y - h * 0.34, z_face + 0.125), Vector3.ZERO, Vector3.ONE, false)
	for k in 3:
		var tx := cx - w * 0.3 + k * w * 0.3
		B.add(root, B.prism_mesh(Vector3(0.42, 0.62 + k % 2 * 0.2, 0.02)), B.mat(Color("2f6b4f"), 0.8, {"emit": 0.25}), Vector3(tx, y - h * 0.05, z_face + 0.13), Vector3.ZERO, Vector3.ONE, false)
	B.box(root, Vector3(0.08, h, 0.06), Vector3(cx, y, z_face + 0.15), WHITE)
	B.box(root, Vector3(w, 0.08, 0.06), Vector3(cx, y + h * 0.15, z_face + 0.15), WHITE)
	B.box(root, Vector3(w + 0.5, 0.1, 0.32), Vector3(cx, y - h * 0.5 - 0.16, z_face + 0.16), WHITE)
	radiator(root, Vector3(cx, 0, z_face + 0.18))
	# Köşelerde buz çiçekleri
	for sxy in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var fp := Vector3(cx + sxy.x * (w * 0.5 - 0.25), y + sxy.y * (h * 0.5 - 0.22), z_face + 0.16)
		B.add(frost_root, B.sphere_mesh(0.32, 10), frost_mat, fp, Vector3(0, 0, 45), Vector3(1.5, 1.0, 0.15), false)


static func radiator(root: Node3D, p: Vector3) -> void:
	B.box(root, Vector3(1.6, 0.6, 0.14), p + Vector3(0, 0.55, 0.0), WHITE)
	for i in 8:
		B.box(root, Vector3(0.1, 0.62, 0.18), p + Vector3(-0.7 + i * 0.2, 0.55, 0.02), Color("e8e4dc"))


static func clock(root: Node3D, p: Vector3) -> void:
	B.add(root, B.cyl_mesh(0.42, 0.42, 0.08, 24), B.mat(Color("3a8dde")), p, Vector3(90, 0, 0))
	B.add(root, B.cyl_mesh(0.35, 0.35, 0.1, 24), B.mat(Color.WHITE, 0.5), p + Vector3(0, 0, 0.01), Vector3(90, 0, 0))
	B.add(root, B.box_mesh(Vector3(0.04, 0.24, 0.02)), B.mat(DARK), p + Vector3(0, 0.1, 0.07))
	B.add(root, B.box_mesh(Vector3(0.035, 0.3, 0.02)), B.mat(Color("e84a4a")), p + Vector3(0.1, -0.05, 0.075), Vector3(0, 0, -115))


## Çocuk resmi: renkli kağıt üstünde güneş + ev ya da gökkuşağı
static func drawing(root: Node3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	var paper: Color = [Color("fffbe8"), Color("e8f6ff"), Color("ffeef5")][rng.randi() % 3]
	B.add(root, B.box_mesh(Vector3(0.8, 0.6, 0.02)), B.mat(paper), p, Vector3(0, 0, rng.randf_range(-6, 6)), Vector3.ONE, false)
	var z := p.z + 0.015
	if rng.randf() < 0.5:
		B.add(root, B.cyl_mesh(0.09, 0.09, 0.01, 10), B.mat(Color("ffc93c")), Vector3(p.x + 0.24, p.y + 0.15, z), Vector3(90, 0, 0), Vector3.ONE, false)
		B.add(root, B.box_mesh(Vector3(0.3, 0.2, 0.01)), B.mat(Color("e84a4a")), Vector3(p.x - 0.1, p.y - 0.12, z), Vector3.ZERO, Vector3.ONE, false)
		B.add(root, B.prism_mesh(Vector3(0.38, 0.16, 0.01)), B.mat(Color("3a8dde")), Vector3(p.x - 0.1, p.y + 0.06, z), Vector3.ZERO, Vector3.ONE, false)
	else:
		for k in 4:
			B.add(root, B.box_mesh(Vector3(0.6, 0.06, 0.01)), B.mat(RAINBOW[k * 2 % RAINBOW.size()]), Vector3(p.x, p.y + 0.12 - k * 0.07, z), Vector3.ZERO, Vector3.ONE, false)


## Duvar lambası: ampulün malzemesi odaya özeldir (oda kurtarılınca sıcak sarı yanar)
static func sconce(root: Node3D, p: Vector3, bulb_mat: Material) -> void:
	B.box(root, Vector3(0.3, 0.12, 0.2), p + Vector3(0, -0.1, 0.1), Color("c0a060"))
	B.add(root, B.sphere_mesh(0.17, 12, true, 4), bulb_mat, p + Vector3(0, -0.02, 0.17), Vector3(180, 0, 0), Vector3.ONE, false)

# ------------------------------------------------------------------ müzik

static func piano(root: Node3D, p: Vector3) -> void:
	var n := pivot(root, p)
	var black := Color("23232c")
	B.add(n, B.box_mesh(Vector3(2.0, 1.35, 0.6)), B.mat(black, 0.25, {"spec": 0.8}), Vector3(0, 0.68, 0))
	B.box(n, Vector3(2.08, 0.08, 0.68), Vector3(0, 1.39, 0), black)
	B.box(n, Vector3(1.9, 0.12, 0.36), Vector3(0, 0.8, 0.45), black)
	B.box(n, Vector3(1.8, 0.05, 0.2), Vector3(0, 0.88, 0.5), WHITE)
	for i in 12:
		if i % 7 == 2 or i % 7 == 6:
			continue
		B.box(n, Vector3(0.06, 0.04, 0.11), Vector3(-0.8 + i * 0.145, 0.92, 0.46), DARK)
	for sx in [-0.9, 0.9]:
		B.box(n, Vector3(0.1, 0.8, 0.1), Vector3(sx, 0.4, 0.55), black)
	# Nota kağıdı ve metronom
	B.add(n, B.box_mesh(Vector3(0.5, 0.36, 0.02)), B.mat(WHITE), Vector3(-0.2, 1.15, 0.32), Vector3(-15, 0, 0), Vector3.ONE, false)
	B.add(n, B.prism_mesh(Vector3(0.18, 0.3, 0.14)), B.mat(Color("8a5a3c")), Vector3(0.7, 1.58, 0.0))
	# Tabure
	B.box(n, Vector3(0.8, 0.1, 0.4), Vector3(0, 0.5, 1.05), Color("7b5cd6"))
	for sx in [-0.32, 0.32]:
		B.box(n, Vector3(0.06, 0.5, 0.3), Vector3(sx, 0.25, 1.05), black)


static func xylophone(root: Node3D, p: Vector3) -> void:
	var n := pivot(root, p)
	B.box(n, Vector3(1.9, 0.08, 0.7), Vector3(0, 0.72, 0), WOOD_D)
	for sx in [-0.85, 0.85]:
		B.box(n, Vector3(0.08, 0.7, 0.08), Vector3(sx, 0.35, -0.25), WOOD_D)
		B.box(n, Vector3(0.08, 0.7, 0.08), Vector3(sx, 0.35, 0.25), WOOD_D)
	for i in 8:
		var l := 0.68 - i * 0.045
		B.add(n, B.box_mesh(Vector3(0.17, 0.06, l)), B.mat(RAINBOW[i], 0.35, {"spec": 0.7}), Vector3(-0.77 + i * 0.22, 0.8, 0))
	# Tokmaklar
	for k in 2:
		B.add(n, B.cyl_mesh(0.012, 0.012, 0.36, 5), B.mat(WOOD), Vector3(0.2 + k * 0.15, 0.85, 0.42), Vector3(0, 30 * k, 90))
		B.add(n, B.sphere_mesh(0.035, 8), B.mat(Color("e84a4a")), Vector3(0.02 + k * 0.15, 0.85, 0.42))


## Davul seti: büyük davul (vurulunca "BUM!" eder), trampet, zil
static func drum_kit(root: Node3D, bass: Node3D, p: Vector3) -> void:
	var n := pivot(root, p)
	# Trampet ve zil statik
	B.add(n, B.cyl_mesh(0.3, 0.3, 0.22, 16), B.mat(Color("e84a4a"), 0.4), Vector3(-0.85, 0.72, 0.2))
	B.add(n, B.cyl_mesh(0.29, 0.29, 0.02, 16), B.mat(WHITE), Vector3(-0.85, 0.84, 0.2))
	B.box(n, Vector3(0.04, 0.62, 0.04), Vector3(-0.85, 0.31, 0.2), METAL)
	B.box(n, Vector3(0.04, 1.4, 0.04), Vector3(0.85, 0.7, 0.1), METAL)
	B.add(n, B.cyl_mesh(0.42, 0.06, 0.05, 18), B.mat(Color("ffcf3f"), 0.3, {"metal": 0.7}), Vector3(0.85, 1.42, 0.1), Vector3(-12, 0, 0))
	B.add(n, B.cyl_mesh(0.22, 0.22, 0.45, 12), B.mat(DARK), Vector3(0, 0.23, -0.8))
	# Büyük davul (hareketli)
	B.add(bass, B.cyl_mesh(0.6, 0.6, 0.5, 22), B.mat(Color("e84a4a"), 0.35, {"spec": 0.7}), Vector3(0, 0.62, 0), Vector3(90, 0, 0))
	B.add(bass, B.cyl_mesh(0.56, 0.56, 0.52, 22), B.mat(WHITE, 0.7), Vector3(0, 0.62, 0), Vector3(90, 0, 0))
	B.add(bass, B.torus_mesh(0.55, 0.62, 22, 4), B.mat(Color("ffcf3f"), 0.3, {"metal": 0.6}), Vector3(0, 0.62, 0.26), Vector3(90, 0, 0))
	var star := B.add(bass, Pickup.star_mesh(), B.mat(Color("ffcf3f"), 0.4, {"emit": 0.3}), Vector3(0, 0.62, 0.28))
	star.scale = Vector3.ONE * 1.3


static func music_note(root: Node3D, p: Vector3, col: Color, s := 1.0) -> void:
	B.add(root, B.sphere_mesh(0.16 * s, 12), B.mat(col), p, Vector3(0, 0, 25), Vector3(1.3, 0.9, 0.35), false)
	B.add(root, B.box_mesh(Vector3(0.05, 0.7, 0.04) * s), B.mat(col), p + Vector3(0.16, 0.35, 0) * s, Vector3.ZERO, Vector3.ONE, false)
	B.add(root, B.box_mesh(Vector3(0.24, 0.08, 0.04) * s), B.mat(col), p + Vector3(0.26, 0.64, 0) * s, Vector3(0, 0, -30), Vector3.ONE, false)


static func guitar(root: Node3D, p: Vector3, yaw: float) -> void:
	var n := pivot(root, p, yaw)
	B.add(n, B.sphere_mesh(0.3, 14), B.mat(Color("ff8a3d"), 0.3), Vector3(0, 0.45, 0), Vector3(-15, 0, 0), Vector3(1, 1, 0.35))
	B.add(n, B.sphere_mesh(0.23, 14), B.mat(Color("ff8a3d"), 0.3), Vector3(0, 0.82, -0.1), Vector3(-15, 0, 0), Vector3(1, 1, 0.35))
	B.add(n, B.cyl_mesh(0.07, 0.07, 0.02, 12), B.mat(DARK), Vector3(0, 0.6, 0.12), Vector3(75, 0, 0))
	B.add(n, B.box_mesh(Vector3(0.08, 0.8, 0.04)), B.mat(WOOD_D), Vector3(0, 1.35, -0.25), Vector3(-15, 0, 0))
	B.box(n, Vector3(0.5, 0.06, 0.4), Vector3(0, 0.03, 0), DARK)

# ------------------------------------------------------------------ kütüphane

static func bookshelf(root: Node3D, p: Vector3, rng: RandomNumberGenerator, w := 3.4, h := 2.6) -> void:
	var n := pivot(root, p)
	var d := 0.5
	B.box(n, Vector3(w, h, 0.06), Vector3(0, h * 0.5, -d * 0.5 + 0.03), WOOD_D)
	for sx in [-w * 0.5, w * 0.5]:
		B.box(n, Vector3(0.08, h, d), Vector3(sx, h * 0.5, 0), WOOD_D)
	var shelves := 4
	for i in shelves + 1:
		B.box(n, Vector3(w, 0.06, d), Vector3(0, 0.05 + i * (h - 0.1) / shelves, 0), WOOD)
	for i in shelves:
		var y0 := 0.08 + i * (h - 0.1) / shelves
		var x := -w * 0.5 + 0.12
		while x < w * 0.5 - 0.2:
			var bw := rng.randf_range(0.07, 0.14)
			var bh := rng.randf_range(0.36, 0.55)
			if rng.randf() < 0.1:
				x += 0.15
				continue
			var tilt := rng.randf_range(-12, 0) if rng.randf() < 0.12 else 0.0
			B.add(n, B.box_mesh(Vector3(bw, bh, 0.36)), B.mat(RAINBOW[rng.randi() % RAINBOW.size()].darkened(rng.randf_range(0.0, 0.3)), 0.8),
				Vector3(x + bw * 0.5, y0 + bh * 0.5, 0.02), Vector3(0, 0, tilt), Vector3.ONE, false)
			x += bw + 0.01


static func round_table(root: Node3D, p: Vector3) -> void:
	var n := pivot(root, p)
	B.add(n, B.cyl_mesh(0.95, 0.95, 0.07, 22), B.mat(WOOD), Vector3(0, 0.72, 0))
	B.add(n, B.cyl_mesh(0.08, 0.1, 0.7, 8), B.mat(WOOD_D), Vector3(0, 0.36, 0))
	B.add(n, B.cyl_mesh(0.4, 0.45, 0.05, 14), B.mat(WOOD_D), Vector3(0, 0.03, 0))
	# Okuma lambası (yeşil kubbe) + açık kitap
	B.add(n, B.cyl_mesh(0.02, 0.02, 0.4, 6), B.mat(Color("c0a060"), 0.3, {"metal": 0.6}), Vector3(-0.4, 0.95, -0.2))
	B.add(n, B.sphere_mesh(0.18, 12, true), B.mat(Color("2f8f5f"), 0.3), Vector3(-0.4, 1.12, -0.2))
	B.add(n, B.sphere_mesh(0.08, 8), B.mat(Color("fff0b0"), 0.4, {"emit": 2.0}), Vector3(-0.4, 1.1, -0.2), Vector3.ZERO, Vector3.ONE, false)
	B.add(n, B.box_mesh(Vector3(0.28, 0.02, 0.36)), B.mat(WHITE), Vector3(0.2, 0.77, 0.1), Vector3(0, 0, 8), Vector3.ONE, false)
	B.add(n, B.box_mesh(Vector3(0.28, 0.02, 0.36)), B.mat(Color("fff7e0")), Vector3(0.47, 0.77, 0.1), Vector3(0, 0, -8), Vector3.ONE, false)


## Müdür Bey'in çay sehpası: çift katlı çaydanlık, şekerlik, ince belli bardaklar
static func tea_table(root: Node3D, p: Vector3) -> void:
	var n := pivot(root, p)
	B.add(n, B.cyl_mesh(0.42, 0.42, 0.05, 18), B.mat(WOOD), Vector3(0, 0.72, 0))
	B.add(n, B.cyl_mesh(0.05, 0.06, 0.7, 8), B.mat(WOOD_D), Vector3(0, 0.36, 0))
	B.add(n, B.cyl_mesh(0.24, 0.28, 0.04, 12), B.mat(WOOD_D), Vector3(0, 0.02, 0))
	# Dantel örtü
	B.add(n, B.cyl_mesh(0.3, 0.3, 0.01, 16), B.mat(WHITE), Vector3(0, 0.75, 0), Vector3.ZERO, Vector3.ONE, false)
	# Çaydanlık: altta kaynayan büyük demlik, üstte küçük porselen demlik
	var silver := B.mat(Color("c9ced8"), 0.25, {"metal": 0.8})
	var tp := Vector3(-0.08, 0.76, -0.02)
	B.add(n, B.cyl_mesh(0.13, 0.16, 0.2, 14), silver, tp + Vector3(0, 0.1, 0))
	B.add(n, B.cyl_mesh(0.025, 0.03, 0.14, 6), silver, tp + Vector3(0.17, 0.13, 0), Vector3(0, 0, -55))
	B.add(n, B.torus_mesh(0.06, 0.08, 12, 4), silver, tp + Vector3(-0.15, 0.14, 0), Vector3(90, 0, 0))
	B.add(n, B.cyl_mesh(0.09, 0.1, 0.13, 14), B.mat(WHITE, 0.4), tp + Vector3(0, 0.27, 0))
	B.add(n, B.cyl_mesh(0.092, 0.092, 0.03, 14), B.mat(Color("e84a4a"), 0.4), tp + Vector3(0, 0.27, 0))
	B.add(n, B.sphere_mesh(0.045, 8), B.mat(WHITE, 0.4), tp + Vector3(0, 0.37, 0))
	B.add(n, B.cyl_mesh(0.015, 0.02, 0.1, 6), B.mat(WHITE, 0.4), tp + Vector3(0.11, 0.29, 0), Vector3(0, 0, -50))
	# Şekerlik ve dolu bir bardak
	B.add(n, B.cyl_mesh(0.07, 0.06, 0.07, 10), B.mat(Color("3a8dde"), 0.4), Vector3(0.2, 0.79, 0.15))
	for i in 3:
		B.add(n, B.box_mesh(Vector3(0.035, 0.035, 0.035)), B.mat(Color.WHITE), Vector3(0.18 + i * 0.03, 0.835, 0.14 + (i % 2) * 0.02), Vector3.ZERO, Vector3.ONE, false)
	tea_glass(n, Vector3(0.18, 0.755, -0.16))


## İnce belli çay bardağı (tabağıyla); içinde tavşan kanı çay
static func tea_glass(parent: Node3D, p: Vector3, scl := 1.0) -> Node3D:
	var g := Node3D.new()
	g.position = p
	g.scale = Vector3.ONE * scl
	parent.add_child(g)
	B.add(g, B.cyl_mesh(0.075, 0.075, 0.012, 14), B.mat(WHITE, 0.4), Vector3(0, 0.006, 0), Vector3.ZERO, Vector3.ONE, false)
	var glass := B.mat(Color(0.9, 0.95, 1.0, 0.35), 0.05, {"alpha": 0.35, "spec": 1.0})
	var tea := B.mat(Color("b0381c"), 0.2, {"alpha": 0.85})
	B.add(g, B.cyl_mesh(0.028, 0.04, 0.06, 12), tea, Vector3(0, 0.042, 0), Vector3.ZERO, Vector3.ONE, false)
	B.add(g, B.cyl_mesh(0.042, 0.028, 0.05, 12), tea, Vector3(0, 0.097, 0), Vector3.ZERO, Vector3.ONE, false)
	B.add(g, B.cyl_mesh(0.032, 0.045, 0.065, 12), glass, Vector3(0, 0.044, 0), Vector3.ZERO, Vector3.ONE, false)
	B.add(g, B.cyl_mesh(0.05, 0.032, 0.07, 12), glass, Vector3(0, 0.11, 0), Vector3.ZERO, Vector3.ONE, false)
	return g


static func beanbag(root: Node3D, p: Vector3, col: Color) -> void:
	B.add(root, B.sphere_mesh(0.55, 14), B.mat(col, 0.95), p + Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	B.add(root, B.sphere_mesh(0.4, 12), B.mat(col.darkened(0.1), 0.95), p + Vector3(0, 0.55, -0.25), Vector3.ZERO, Vector3(1.1, 0.8, 0.6))


## Dev kalem (bank olarak)
static func giant_pencil(root: Node3D, p: Vector3, length: float, yaw: float) -> void:
	var n := pivot(root, p, yaw)
	B.add(n, B.cyl_mesh(0.35, 0.35, length, 6), B.mat(Color("ffc93c"), 0.5), Vector3(0, 0.35, 0), Vector3(90, 0, 0))
	B.add(n, B.cyl_mesh(0.37, 0.37, 0.3, 8), B.mat(Color("c0c6d0"), 0.3, {"metal": 0.6}), Vector3(0, 0.35, length * 0.5 + 0.15), Vector3(90, 0, 0))
	B.add(n, B.cyl_mesh(0.35, 0.35, 0.4, 8), B.mat(Color("ff8fb0")), Vector3(0, 0.35, length * 0.5 + 0.5), Vector3(90, 0, 0))
	B.add(n, B.cyl_mesh(0.0, 0.35, 0.8, 6), B.mat(Color("f2d2a0")), Vector3(0, 0.35, -length * 0.5 - 0.4), Vector3(-90, 0, 0))
	B.add(n, B.cyl_mesh(0.0, 0.1, 0.24, 6), B.mat(DARK), Vector3(0, 0.35, -length * 0.5 - 0.68), Vector3(-90, 0, 0))

# ------------------------------------------------------------------ resim

static func easel(root: Node3D, p: Vector3, yaw: float, art: int) -> void:
	var n := pivot(root, p, yaw)
	B.rod(n, Vector3(-0.45, 0, 0.25), Vector3(-0.1, 1.9, 0), 0.035, WOOD_D, 6)
	B.rod(n, Vector3(0.45, 0, 0.25), Vector3(0.1, 1.9, 0), 0.035, WOOD_D, 6)
	B.rod(n, Vector3(0, 0, -0.5), Vector3(0, 1.8, -0.05), 0.03, WOOD_D, 6)
	B.box(n, Vector3(1.1, 0.05, 0.14), Vector3(0, 0.75, 0.2), WOOD)
	var c := pivot(n, Vector3(0, 1.3, 0.16))
	c.rotation_degrees.x = -10
	B.box(c, Vector3(1.0, 0.8, 0.04), Vector3.ZERO, WHITE)
	var z := 0.03
	match art:
		0:  # güneşli ev
			B.add(c, B.box_mesh(Vector3(0.92, 0.3, 0.01)), B.mat(Color("8fd6ff")), Vector3(0, 0.22, z), Vector3.ZERO, Vector3.ONE, false)
			B.add(c, B.cyl_mesh(0.1, 0.1, 0.01, 12), B.mat(Color("ffc93c")), Vector3(0.3, 0.22, z + 0.005), Vector3(90, 0, 0), Vector3.ONE, false)
			B.add(c, B.box_mesh(Vector3(0.3, 0.24, 0.01)), B.mat(Color("e84a4a")), Vector3(-0.15, -0.16, z), Vector3.ZERO, Vector3.ONE, false)
			B.add(c, B.prism_mesh(Vector3(0.4, 0.18, 0.01)), B.mat(Color("7b5cd6")), Vector3(-0.15, 0.05, z), Vector3.ZERO, Vector3.ONE, false)
			B.add(c, B.box_mesh(Vector3(0.92, 0.1, 0.01)), B.mat(Color("4cc37a")), Vector3(0, -0.33, z), Vector3.ZERO, Vector3.ONE, false)
		1:  # gökkuşağı
			for k in 5:
				B.add(c, B.torus_mesh(0.34 - k * 0.055, 0.39 - k * 0.055, 24, 3), B.mat(RAINBOW[k]), Vector3(0, -0.3, z), Vector3(90, 0, 0), Vector3(1, 1, 1), false)
			B.add(c, B.box_mesh(Vector3(0.95, 0.12, 0.02)), B.mat(WHITE), Vector3(0, -0.36, z + 0.01), Vector3.ZERO, Vector3.ONE, false)
		_:  # kardan adam
			B.add(c, B.box_mesh(Vector3(0.92, 0.72, 0.01)), B.mat(Color("3a5f9e")), Vector3(0, 0, z), Vector3.ZERO, Vector3.ONE, false)
			B.add(c, B.cyl_mesh(0.16, 0.16, 0.01, 14), B.mat(WHITE), Vector3(0, -0.17, z + 0.005), Vector3(90, 0, 0), Vector3.ONE, false)
			B.add(c, B.cyl_mesh(0.11, 0.11, 0.01, 14), B.mat(WHITE), Vector3(0, 0.08, z + 0.005), Vector3(90, 0, 0), Vector3.ONE, false)
			B.add(c, B.box_mesh(Vector3(0.06, 0.02, 0.01)), B.mat(Color("ff8a3d")), Vector3(0.04, 0.08, z + 0.01), Vector3.ZERO, Vector3.ONE, false)


## Boya kovası (hareketli kısım "vis"e): vurulunca devrilip renk saçar
static func paint_bucket(vis: Node3D, col: Color) -> void:
	B.add(vis, B.cyl_mesh(0.3, 0.26, 0.55, 14), B.mat(Color("e8edf5"), 0.4, {"metal": 0.4}), Vector3(0, 0.275, 0))
	B.add(vis, B.cyl_mesh(0.28, 0.28, 0.03, 14), B.mat(col, 0.3), Vector3(0, 0.54, 0))
	B.add(vis, B.box_mesh(Vector3(0.12, 0.3, 0.02)), B.mat(col, 0.3), Vector3(0.1, 0.42, 0.29), Vector3(0, 0, 0))
	B.add(vis, B.torus_mesh(0.27, 0.3, 16, 4), B.mat(METAL), Vector3(0, 0.56, 0))


static func art_table(root: Node3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	var n := pivot(root, p)
	B.box(n, Vector3(3.0, 0.08, 1.4), Vector3(0, 0.72, 0), Color("f2efe6"))
	for sx in [-1.4, 1.4]:
		for sz in [-0.6, 0.6]:
			B.box(n, Vector3(0.08, 0.7, 0.08), Vector3(sx, 0.35, sz), Color("ff8a3d"))
	for i in 5:
		var pc := RAINBOW[rng.randi() % RAINBOW.size()].lightened(0.35)
		B.add(n, B.box_mesh(Vector3(0.42, 0.01, 0.3)), B.mat(pc), Vector3(-1.1 + i * 0.55, 0.77, rng.randf_range(-0.35, 0.35)), Vector3(0, rng.randf_range(-30, 30), 0), Vector3.ONE, false)
	for i in 8:
		B.add(n, B.cyl_mesh(0.02, 0.02, 0.16, 6), B.mat(RAINBOW[i]), Vector3(rng.randf_range(-1.3, 1.3), 0.79, rng.randf_range(-0.55, 0.55)), Vector3(0, rng.randf_range(0, 180), 90), Vector3.ONE, false)
	# Tabureler
	for k in 4:
		var sx2: float = [-1.0, 1.0][k % 2]
		var sz2: float = [-1.05, 1.05][k / 2]
		B.add(n, B.cyl_mesh(0.22, 0.22, 0.06, 12), B.mat(RAINBOW[k * 2]), Vector3(sx2, 0.45, sz2))
		B.add(n, B.cyl_mesh(0.05, 0.06, 0.42, 6), B.mat(METAL), Vector3(sx2, 0.21, sz2))


static func sink(root: Node3D, p: Vector3) -> void:
	B.box(root, Vector3(1.4, 0.85, 0.6), p + Vector3(0, 0.425, 0), Color("cfd6e2"))
	B.box(root, Vector3(1.0, 0.06, 0.42), p + Vector3(0, 0.86, 0.02), Color("9aa6ba"))
	B.add(root, B.cyl_mesh(0.03, 0.03, 0.3, 6), B.mat(METAL, 0.3, {"metal": 0.7}), p + Vector3(0, 1.0, -0.2))
	B.add(root, B.cyl_mesh(0.025, 0.025, 0.2, 6), B.mat(METAL, 0.3, {"metal": 0.7}), p + Vector3(0, 1.12, -0.12), Vector3(90, 0, 0))

# ------------------------------------------------------------------ kantin

static func lunch_table(root: Node3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	var n := pivot(root, p)
	B.box(n, Vector3(4.0, 0.08, 1.0), Vector3(0, 0.72, 0), Color("f2efe6"))
	B.box(n, Vector3(4.0, 0.06, 1.02), Vector3(0, 0.67, 0), Color("3a8dde"))
	for sx in [-1.7, 1.7]:
		B.box(n, Vector3(0.1, 0.68, 0.6), Vector3(sx, 0.34, 0), METAL)
	for sz in [-0.9, 0.9]:
		B.box(n, Vector3(3.8, 0.07, 0.34), Vector3(0, 0.44, sz), Color("e84a4a"))
		for sx in [-1.6, 1.6]:
			B.box(n, Vector3(0.07, 0.42, 0.07), Vector3(sx, 0.21, sz), METAL)
	# Tepsiler ve yemekler
	for i in 4:
		var tx := -1.45 + i * 0.95
		var tz := (-0.22 if i % 2 == 0 else 0.22)
		B.box(n, Vector3(0.5, 0.03, 0.34), Vector3(tx, 0.775, tz), [Color("ff8a3d"), Color("4cc37a"), Color("ffc93c"), Color("2fc4a4")][i])
		match rng.randi() % 3:
			0:
				B.add(n, B.sphere_mesh(0.08, 10), B.mat(Color("e84a4a"), 0.35), Vector3(tx - 0.12, 0.86, tz))
				B.box(n, Vector3(0.1, 0.18, 0.1), Vector3(tx + 0.12, 0.88, tz), WHITE)
			1:
				B.box(n, Vector3(0.22, 0.05, 0.16), Vector3(tx, 0.82, tz), Color("e8c48a"))
				B.box(n, Vector3(0.22, 0.03, 0.16), Vector3(tx, 0.86, tz), Color("4cc37a"))
				B.box(n, Vector3(0.22, 0.05, 0.16), Vector3(tx, 0.9, tz), Color("e8c48a"))
			_:
				B.add(n, B.cyl_mesh(0.12, 0.09, 0.08, 12), B.mat(WHITE), Vector3(tx, 0.83, tz))
				B.add(n, B.cyl_mesh(0.1, 0.1, 0.01, 12), B.mat(Color("ff8a3d")), Vector3(tx, 0.87, tz))


static func counter(root: Node3D, p: Vector3, length: float) -> void:
	var n := pivot(root, p)
	B.box(n, Vector3(length, 0.95, 0.7), Vector3(0, 0.475, 0), Color("cfd6e2"))
	B.box(n, Vector3(length + 0.05, 0.06, 0.75), Vector3(0, 0.98, 0), Color("9aa6ba"))
	B.box(n, Vector3(length, 0.3, 0.04), Vector3(0, 0.3, 0.36), Color("3a8dde"))
	B.add(n, B.box_mesh(Vector3(length, 0.4, 0.03)), B.mat(Color("cfeeff"), 0.05, {"alpha": 0.3, "spec": 0.9}), Vector3(0, 1.35, 0.1), Vector3(-15, 0, 0), Vector3.ONE, false)
	var foods := [Color("ffc93c"), Color("e84a4a"), Color("4cc37a"), Color("ff8a3d"), Color("e8c48a")]
	var k := 0
	var x := -length * 0.5 + 0.45
	while x < length * 0.5 - 0.3:
		B.add(n, B.cyl_mesh(0.22, 0.16, 0.12, 12), B.mat(WHITE), Vector3(x, 1.07, 0))
		B.add(n, B.sphere_mesh(0.18, 10, true, 3), B.mat(foods[k % foods.size()], 0.8), Vector3(x, 1.12, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
		x += 0.6
		k += 1


## Kakao makinesi: vurunca sıcak kakao verir (ışığı yeşilse hazırdır)
static func cocoa_machine(root: Node3D, p: Vector3, labels_root: Node3D) -> void:
	var n := pivot(root, p)
	B.add(n, B.box_mesh(Vector3(1.3, 2.1, 0.8)), B.mat(Color("d8433f"), 0.35, {"spec": 0.6}), Vector3(0, 1.05, 0))
	B.box(n, Vector3(1.1, 0.7, 0.05), Vector3(0, 1.55, 0.41), Color("6b3a1f"))
	# Fincan ikonu
	B.add(n, B.cyl_mesh(0.17, 0.14, 0.3, 12), B.mat(WHITE), Vector3(-0.05, 1.5, 0.46), Vector3(90, 0, 0), Vector3(1, 0.3, 1))
	B.add(n, B.torus_mesh(0.07, 0.11, 12, 4), B.mat(WHITE), Vector3(0.18, 1.52, 0.45), Vector3(90, 0, 0))
	# Musluk bölmesi
	B.box(n, Vector3(0.55, 0.6, 0.1), Vector3(0, 0.62, 0.38), Color("2a2a33"))
	B.box(n, Vector3(0.08, 0.14, 0.12), Vector3(0, 0.86, 0.38), METAL)
	B.box(n, Vector3(0.5, 0.05, 0.25), Vector3(0, 0.35, 0.48), METAL)
	B.add(n, B.cyl_mesh(0.09, 0.075, 0.18, 10), B.mat(Color("e84a4a")), Vector3(0, 0.46, 0.44))
	# Yan tarafta kupa kulesi
	for i in 4:
		B.add(n, B.cyl_mesh(0.08, 0.065, 0.14, 10), B.mat(WHITE), Vector3(0.85, 1.0 + i * 0.07, 0.1))
	B.box(n, Vector3(0.4, 0.95, 0.4), Vector3(0.85, 0.475, 0.1), Color("9aa6ba"))
	var l := B.label3d(labels_root, "SICAK KAKAO", p + Vector3(0, 2.32, 0.2), 54, Color("fff3e0"), Color("8a2a1f"))
	l.shaded = false


static func fridge(root: Node3D, p: Vector3) -> void:
	B.box(root, Vector3(1.0, 2.0, 0.7), p + Vector3(0, 1.0, 0), Color("e8f0fa"))
	B.add(root, B.box_mesh(Vector3(0.85, 1.3, 0.03)), B.mat(Color("bfe6ff"), 0.05, {"alpha": 0.5, "spec": 0.9}), p + Vector3(0, 1.2, 0.36), Vector3.ZERO, Vector3.ONE, false)
	for i in 3:
		for k in 4:
			B.box(root, Vector3(0.12, 0.25, 0.12), p + Vector3(-0.3 + k * 0.2, 0.72 + i * 0.42, 0.15), [Color("e84a4a"), Color("ffc93c"), Color("4cc37a"), Color("3a8dde")][(i + k) % 4])
	B.box(root, Vector3(0.06, 0.5, 0.06), p + Vector3(0.38, 1.2, 0.4), METAL)

# ------------------------------------------------------------------ koridor / hol

## Dolap sırası: gövdeler statik; "doors" içindeki dolapların kapağı ayrıca kurulur
static func locker_bank(root: Node3D, x0: float, x1: float, z_back: float, skip: Array) -> Array[float]:
	var w := 0.62
	var count := int((x1 - x0) / w)
	var start := (x0 + x1) * 0.5 - count * w * 0.5
	var centers: Array[float] = []
	for i in count:
		var cx := start + w * (i + 0.5)
		var col := RAINBOW[(i * 3 + int(absf(x0))) % RAINBOW.size()]
		B.box(root, Vector3(w - 0.02, 1.35, 0.45), Vector3(cx, 0.675, z_back + 0.225), col.darkened(0.25))
		B.box(root, Vector3(w - 0.02, 0.12, 0.47), Vector3(cx, 1.4, z_back + 0.235), Color("c0c6d0"))
		if i in skip:
			centers.append(cx)
			continue
		B.box(root, Vector3(w - 0.1, 1.15, 0.04), Vector3(cx, 0.65, z_back + 0.465), col)
		B.add(root, B.box_mesh(Vector3(0.05, 0.14, 0.04)), B.mat(Color("c0c6d0"), 0.3, {"metal": 0.6}), Vector3(cx + 0.18, 0.7, z_back + 0.5), Vector3.ZERO, Vector3.ONE, false)
		centers.append(cx)
	return centers


## Vurulabilir dolabın kapağı (menteşesi solda); üstünde sarı yıldız çıkartması
static func locker_door(vis: Node3D, col: Color) -> void:
	B.add(vis, B.box_mesh(Vector3(0.52, 1.15, 0.05)), B.mat(col), Vector3(0.26, 0.65, 0))
	B.add(vis, B.box_mesh(Vector3(0.05, 0.14, 0.04)), B.mat(Color("c0c6d0"), 0.3, {"metal": 0.6}), Vector3(0.44, 0.7, 0.04))
	var st := B.add(vis, Pickup.star_mesh(), B.mat(Color("ffd84d"), 0.4, {"emit": 0.6}), Vector3(0.26, 1.02, 0.04))
	st.scale = Vector3.ONE * 0.55


static func bench(root: Node3D, p: Vector3, yaw: float, col: Color) -> void:
	var n := pivot(root, p, yaw)
	B.box(n, Vector3(1.8, 0.08, 0.45), Vector3(0, 0.45, 0), col)
	for sx in [-0.75, 0.75]:
		B.box(n, Vector3(0.08, 0.45, 0.4), Vector3(sx, 0.225, 0), METAL)


static func plant(root: Node3D, p: Vector3, s := 1.0) -> void:
	B.add(root, B.cyl_mesh(0.32 * s, 0.24 * s, 0.5 * s, 12), B.mat(Color("d9774f")), p + Vector3(0, 0.25 * s, 0))
	B.add(root, B.cyl_mesh(0.3 * s, 0.3 * s, 0.04, 12), B.mat(Color("5a3a24")), p + Vector3(0, 0.49 * s, 0))
	for k in 5:
		var a := k * TAU / 5.0
		B.add(root, B.sphere_mesh(0.3 * s, 10), B.mat(Color("3d8a5f") if k % 2 else Color("4cc37a")), p + Vector3(cos(a) * 0.22 * s, (0.85 + (k % 2) * 0.25) * s, sin(a) * 0.22 * s))
	B.add(root, B.sphere_mesh(0.3 * s, 10), B.mat(Color("4cc37a")), p + Vector3(0, 1.3 * s, 0))


static func trophy_case(root: Node3D, p: Vector3, yaw: float) -> void:
	var n := pivot(root, p, yaw)
	B.box(n, Vector3(2.4, 0.5, 0.6), Vector3(0, 0.25, 0), WOOD_D)
	B.box(n, Vector3(2.4, 0.08, 0.6), Vector3(0, 1.85, 0), WOOD_D)
	B.add(n, B.box_mesh(Vector3(2.36, 1.3, 0.56)), B.mat(Color("cfeeff"), 0.05, {"alpha": 0.22, "spec": 1.0}), Vector3(0, 1.17, 0), Vector3.ZERO, Vector3.ONE, false)
	var gold := B.mat(Color("ffcf3f"), 0.25, {"metal": 0.8, "emit": 0.15})
	for i in 4:
		var x := -0.85 + i * 0.57
		var s := 0.8 + (i % 2) * 0.35
		B.add(n, B.cyl_mesh(0.1 * s, 0.13 * s, 0.1, 10), B.mat(DARK), Vector3(x, 0.56, 0))
		B.add(n, B.cyl_mesh(0.03, 0.03, 0.2 * s, 6), gold, Vector3(x, 0.7, 0))
		B.add(n, B.cyl_mesh(0.18 * s, 0.07 * s, 0.3 * s, 12), gold, Vector3(x, 0.8 + 0.15 * s, 0))
		for side in [-1, 1]:
			B.add(n, B.torus_mesh(0.05, 0.075, 10, 4), gold, Vector3(x + side * 0.18 * s, 0.85 + 0.15 * s, 0), Vector3(0, 0, 90))


static func water_fountain(root: Node3D, p: Vector3) -> void:
	B.box(root, Vector3(0.6, 0.9, 0.45), p + Vector3(0, 0.45, 0), Color("c0c6d0"))
	B.box(root, Vector3(0.62, 0.12, 0.5), p + Vector3(0, 0.96, 0.02), Color("9aa6ba"))
	B.add(root, B.cyl_mesh(0.03, 0.03, 0.1, 6), B.mat(METAL, 0.3, {"metal": 0.7}), p + Vector3(0.1, 1.07, 0.02))


static func wet_floor_sign(root: Node3D, labels_root: Node3D, p: Vector3) -> void:
	var n := pivot(root, p)
	for side in [-1, 1]:
		B.add(n, B.box_mesh(Vector3(0.5, 0.8, 0.03)), B.mat(Color("ffc93c"), 0.5), Vector3(0, 0.4, 0.14 * side), Vector3(-12 * side, 0, 0))
	B.add(n, B.prism_mesh(Vector3(0.26, 0.24, 0.02)), B.mat(Color("2a2a33")), Vector3(0, 0.55, 0.19), Vector3(-12, 0, 0), Vector3.ONE, false)
	var l := B.label3d(labels_root, "ISLAK\nZEMİN", p + Vector3(0, 0.3, 0.2), 30, Color("2a2a33"))
	l.rotation_degrees.x = -12
	l.shaded = false


## Kar küveti: cephane dolum noktası (okula rüzgârla kar dolmuş!)
static func snow_tub(root: Node3D, p: Vector3) -> void:
	B.add(root, B.cyl_mesh(0.62, 0.52, 0.55, 16), B.mat(Color("8fa3c0"), 0.35, {"metal": 0.5}), p + Vector3(0, 0.275, 0))
	B.add(root, B.torus_mesh(0.58, 0.66, 18, 4), B.mat(Color("6b7f9e"), 0.3, {"metal": 0.6}), p + Vector3(0, 0.55, 0))
	B.add(root, B.sphere_mesh(0.62, 14, true, 4), B.mat(Color("f4f8ff"), 0.95), p + Vector3(0, 0.5, 0), Vector3.ZERO, Vector3(1, 0.75, 1))
	for k in 3:
		var a := k * 2.1
		B.snow_lump(root, p + Vector3(cos(a) * 0.3, 0.75, sin(a) * 0.3), 0.25, 0.8)
	# Kürek
	B.rod(root, p + Vector3(0.3, 0.6, -0.1), p + Vector3(0.75, 1.45, -0.25), 0.035, WOOD_D, 6)
	B.add(root, B.box_mesh(Vector3(0.32, 0.04, 0.4)), B.mat(Color("e84a4a")), p + Vector3(0.22, 0.62, 0.02), Vector3(-25, 30, 0))

# ------------------------------------------------------------------ spor salonu

static func bleachers(root: Node3D, x: float, z0: float, z1: float) -> void:
	var len := z1 - z0
	var cz := (z0 + z1) * 0.5
	for i in 3:
		var h := 0.45 + i * 0.45
		B.box(root, Vector3(0.75, h, len), Vector3(x - i * 0.75, h * 0.5, cz), [Color("3a8dde"), Color("2e6fbf"), Color("2a5a9e")][i])
		B.box(root, Vector3(0.75, 0.06, len), Vector3(x - i * 0.75, h + 0.03, cz), Color("ffc93c") if i % 2 == 0 else Color("f7f4ee"))


static func ball_cart(root: Node3D, p: Vector3) -> void:
	B.box(root, Vector3(1.2, 0.08, 0.8), p + Vector3(0, 0.3, 0), METAL)
	for sx in [-0.55, 0.55]:
		for sz in [-0.35, 0.35]:
			B.box(root, Vector3(0.04, 0.9, 0.04), p + Vector3(sx, 0.55, sz), METAL)
	var cols := [Color("ff8a3d"), Color("e84a4a"), Color("3a8dde"), Color("ffc93c"), Color("4cc37a"), Color("ff8a3d")]
	for i in 6:
		B.add(root, B.sphere_mesh(0.22, 12), B.mat(cols[i], 0.6), p + Vector3(-0.32 + (i % 3) * 0.32, 0.55 + (i / 3) * 0.3, -0.12 + (i / 3) * 0.2))


static func gym_mat(root: Node3D, p: Vector3, yaw: float) -> void:
	B.add(root, B.box_mesh(Vector3(2.0, 0.16, 1.2)), B.mat(Color("2e6fbf"), 0.9), p + Vector3(0, 0.08, 0), Vector3(0, yaw, 0))
	B.add(root, B.box_mesh(Vector3(2.02, 0.03, 0.05)), B.mat(Color("ffc93c")), p + Vector3(0, 0.15, 0), Vector3(0, yaw, 0), Vector3.ONE, false)


static func cone(root: Node3D, p: Vector3) -> void:
	B.add(root, B.cyl_mesh(0.03, 0.2, 0.5, 10), B.mat(Color("ff8a3d")), p + Vector3(0, 0.28, 0))
	B.add(root, B.cyl_mesh(0.11, 0.15, 0.08, 10), B.mat(Color.WHITE), p + Vector3(0, 0.3, 0))
	B.box(root, Vector3(0.45, 0.04, 0.45), p + Vector3(0, 0.02, 0), Color("ff8a3d"))


## Basket potası panosu (duvarda); filesi ve çemberi "vis"te (sallanır)
static func hoop(root: Node3D, vis: Node3D, p: Vector3) -> void:
	B.box(root, Vector3(1.9, 1.15, 0.08), p + Vector3(0, 0.0, 0), WHITE)
	B.add(root, B.box_mesh(Vector3(0.7, 0.5, 0.02)), B.mat(Color("e84a4a")), p + Vector3(0, -0.15, 0.05), Vector3.ZERO, Vector3.ONE, false)
	B.add(root, B.box_mesh(Vector3(0.6, 0.4, 0.025)), B.mat(WHITE), p + Vector3(0, -0.15, 0.055), Vector3.ZERO, Vector3.ONE, false)
	B.box(root, Vector3(0.1, 0.1, 0.4), p + Vector3(0, -0.5, 0.22), Color("ff6a1f"))
	B.add(vis, B.torus_mesh(0.24, 0.29, 20, 4), B.mat(Color("ff6a1f"), 0.4, {"metal": 0.4}), Vector3(0, 0, 0))
	B.add(vis, B.cyl_mesh(0.24, 0.15, 0.4, 12), B.mat(Color(1, 1, 1, 1), 0.8, {"alpha": 0.6, "cull_off": true}), Vector3(0, -0.2, 0))
