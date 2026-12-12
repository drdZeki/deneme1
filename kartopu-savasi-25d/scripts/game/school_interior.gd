class_name SchoolInterior
extends GameMap
## Okulun içi: koridor, beş sınıf (1-A, Müzik, Kütüphane, Resim, Kantin), giriş holü
## ve spor salonu. Buz Profesörü okulu dondurmuştur: her oda kurtarıldıkça buzlar erir,
## ışıklar yanar. Beş oda kurtarılınca spor salonunun buz kapısı kırılır ve
## Profesör'le son kapışma başlar.
## Oyuncak ev (kesit) görünümü: güneydeki duvarlar alçak + cam, kuzey duvarları yüksek ve süslü.

const X0 := -28.0
const X1 := 26.0
const Z0 := -16.0
const Z1 := 16.0
const CZ0 := -3.0
const CZ1 := 3.0
const GX := -13.0
const T := 0.3
const H_TALL := 4.6
const H_PART := 2.6
const H_LOW := 1.0
const H_GLASS := 2.35
const COL_H := 2.7
const CAP := Color("4b3f5c")
const TRIM := Color("f7f4ee")
const BRICK := [Color("c9694c"), Color("a8523b")]
const CORR := [Color("f6ead2"), Color("3a8dde")]
const FIGHT_ROOMS := ["1a", "muzik", "kutup", "resim", "kantin"]
const NOTE_NAMES := ["Do", "Re", "Mi", "Fa", "Sol", "La", "Si", "Do"]
const NOTE_STEPS := [0, 2, 4, 5, 7, 9, 11, 12]

var rooms: Array[Dictionary] = []
var corridor_rect := Rect2(GX, CZ0, X1 - GX, CZ1 - CZ0)
var exit_point := Vector3(3, 0, 15.2)
var player_start := Vector3(3, 0, 12.6)
var boss_beaten := false
var active_room: Dictionary = {}

var static_root: Node3D
var dynamic_root: Node3D
var collider_root: Node3D
var frost_root: Node3D
var labels_root: Node3D
var props: Array[SchoolProp] = []

var _level := 0
var _cleared_init: Array[String] = []
var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _corridor_mat: ShaderMaterial
var _hall_mat: ShaderMaterial
var _gym_lock: Node3D
var _gym_lock_label: Label3D
var _gym_open := false
var _guide: Node3D
var _guide_pos := Vector3.ZERO
var _patrol_t := 7.0
var _patrol_left := 8
var _exit_armed := false
var _exiting := false
var _exit_doors: Array[Node3D] = []
var _xylo_i := 0
var _spawning_group := false
var _cocoa_light: MeshInstance3D
var _steam: CPUParticles3D
## Hikâye: Buz Profesörü'nün dondurduğu Müdür Bey (holde, çay içerken) ve Ayşe Öğretmen
## (1-A'da, ona kızarken). 1-A kurtarılınca öğretmen, Profesör yenilince müdür buzdan çıkar.
var principal: IceStatue
var teacher: IceStatue
var board_label: Label3D

const BOARD_PROF := "KAR TATİLİ\nYOK!\n- Prof. Buz"
const BOARD_CLASS := "KIŞ\nMEVSİMİ"
const PRINCIPAL_CFG := {"coat_color": Color("5a6275"), "scarf_color": Color("f4f4f4"), "mitten_color": Color("ffd2b0"),
	"hair_color": Color("9aa0a8"), "hair_style": "kel", "mustache": Color("6b6f78"), "tie": Color("c0392b"),
	"hat_type": "yok", "pants_color": Color("3d4250"), "boot_color": Color("2a2a33")}
const TEACHER_CFG := {"coat_color": Color("3fa7a0"), "scarf_color": Color("ffc93c"), "mitten_color": Color("ffd2b0"),
	"hair_color": Color("6b3e26"), "hair_style": "topuz", "glasses": true, "hat_type": "yok",
	"pants_color": Color("7b4f8f"), "boot_color": Color("5a3a2a")}


## Okula girmeden önce çağrılır: daha önce kurtarılan odalar ve zorluk seviyesi
func setup(g: Game, cleared: Array[String], level: int) -> SchoolInterior:
	game = g
	_cleared_init = cleared.duplicate()
	_level = level
	return self


func _ready() -> void:
	_rng.seed = 7311 + _level * 97
	play_rect = Rect2(X0, Z0, X1 - X0, Z1 - Z0)
	camera_bounds = Rect2(-19, -10, 36, 22)
	static_root = _node("Static")
	dynamic_root = _node("Dynamic")
	collider_root = _node("Colliders")
	frost_root = _node("Frost")
	labels_root = _node("Labels")
	_define_rooms()
	_build_environment()
	_build_ground()
	_build_floors()
	_build_walls()
	_build_room_1a(rooms[0])
	_build_room_music(rooms[1])
	_build_room_library(rooms[2])
	_build_room_art(rooms[3])
	_build_room_canteen(rooms[4])
	_build_gym(rooms[5])
	_build_hall(rooms[6])
	_build_corridor()
	_build_outside()
	for r in rooms:
		_build_sign(r)
	_build_gym_lock()
	_build_guide()
	B.batch(static_root)
	for r in rooms:
		B.batch(r.frost_node)
	# Vurulabilir eşyalar: her biri kendi içinde birleştirilir (bütün olarak canlanırlar)
	for p in props:
		B.batch(p.visual, 1000.0)
		B.batch(p, 1000.0)
		if p.kind == "locker" or p.kind == "paint":
			# Küçük eşyaların gölgesi görünmez: gölge çizimini atla
			for c in p.find_children("*", "MeshInstance3D", true, false):
				(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_apply_initial_progress()


func _node(n: String) -> Node3D:
	var x := Node3D.new()
	x.name = n
	add_child(x)
	return x

# ================================================================== odalar

func _define_rooms() -> void:
	rooms = [
		_room("1a", "1-A SINIFI", "Sıraların arkasında saklanıyorlar!", Rect2(GX, Z0, 13, 13), Vector3(-6.5, 0, CZ0), Vector3(0, 0, -1), 3.2,
			[Color("ffeaa8"), Color("3fa7a0")], [0, Color("dcaa6e"), Color("c58f55")]),
		_room("muzik", "MÜZİK SINIFI", "Davula vur: BUM! Hepsi sersemler!", Rect2(0, Z0, 13, 13), Vector3(6.5, 0, CZ0), Vector3(0, 0, -1), 3.2,
			[Color("ddd2ff"), Color("7b5cd6")], [3, Color("6f5bd6"), Color("9a8cf0")]),
		_room("kutup", "KÜTÜPHANE", "Şşşt! Kitaplığa vur, yıldız düşsün!", Rect2(13, Z0, 13, 13), Vector3(19.5, 0, CZ0), Vector3(0, 0, -1), 3.2,
			[Color("cdeed8"), Color("8a5a3c")], [0, Color("b8794a"), Color("a0663c")]),
		_room("resim", "RESİM ATÖLYESİ", "Boya kovalarına vur: renk patlaması!", Rect2(GX, CZ1, 12, 13), Vector3(-7, 0, CZ1), Vector3(0, 0, 1), 3.2,
			[Color("ffd9c2"), Color("ff8a3d")], [2, Color("f4f1ea"), Color("ffd36b")]),
		_room("kantin", "KANTİN", "Kakao makinesine vur: canın dolsun!", Rect2(7, CZ1, 19, 13), Vector3(16.5, 0, CZ1), Vector3(0, 0, 1), 3.2,
			[Color("cfe6ff"), Color("e84a4a")], [1, Color("f6f0e6"), Color("ef8a8a")]),
		_room("spor", "SPOR SALONU", "Son ders: kartopu savaşı!", Rect2(X0, Z0, GX - X0, Z1 - Z0), Vector3(GX, 0, 0), Vector3(-1, 0, 0), 3.6,
			[Color("e2e8f3"), Color("2e4f8f")], [0, Color("eccb94"), Color("dfba80")]),
		_room("hol", "GİRİŞ HOLÜ", "", Rect2(-1, CZ1, 8, Z1 - CZ1), Vector3(3, 0, CZ1), Vector3(0, 0, 1), 8.0,
			CORR, [2, Color("dce8f7"), Color("3a8dde")]),
	]
	rooms[6].fight = false


func _room(id: String, title: String, sub: String, rect: Rect2, door: Vector3, normal: Vector3, door_w: float, cols: Array, floor: Array) -> Dictionary:
	return {"id": id, "title": title, "sub": sub, "rect": rect, "door": door, "normal": normal, "door_w": door_w,
		"cols": cols, "floor": floor, "fight": true, "cleared": false, "spawns": [], "alive": [], "pending": [],
		"next_t": 0.0, "barrier": null, "mat": null, "frost_mat": null, "lamp_mat": null, "star": null,
		"frost_node": null}


func room_by_id(id: String) -> Dictionary:
	for r in rooms:
		if r.id == id:
			return r
	return {}


func cleared_ids() -> Array[String]:
	var out: Array[String] = []
	for r in rooms:
		if r.fight and r.cleared and r.id != "spor":
			out.append(r.id)
	return out


func cleared_count() -> int:
	return cleared_ids().size()


func _all_rooms_cleared() -> bool:
	return cleared_count() >= FIGHT_ROOMS.size()


## Odaya girince gelecek düşman grupları (seviye arttıkça kalabalıklaşır)
func _groups_for(id: String) -> Array:
	var g: Array = []
	match id:
		"1a":
			g = [["snowman", "snowman", "mini", "mini"], ["snowman", "kid", "snowman", "mini"]]
		"muzik":
			g = [["kid", "kid", "snowman"], ["snowman", "penguin", "kid", "snowman"]]
		"kutup":
			g = [["penguin", "penguin", "snowman"], ["buz", "penguin", "kid"]]
		"resim":
			g = [["kid", "lobber", "snowman"], ["kid", "kid", "lobber", "snowman"]]
		"kantin":
			g = [["snowman", "snowman", "kid", "mini", "mini"], ["lobber", "kid", "buz", "snowman"], ["penguin", "penguin", "kid"]]
		"spor":
			return [["profesor"]]
	var extra := ["snowman", "kid", "penguin", "buz", "lobber"]
	for i in g.size():
		var grp: Array = g[i]
		for k in mini(_level, 3):
			grp.append(extra[(i + k + _level) % extra.size()])
		if GameState.easy and grp.size() > 2:
			grp.pop_back()
	if _level >= 1:
		g.append(["buz", "kid", "snowman", "penguin"].slice(0, 2 + mini(_level, 2)))
	return g


func _apply_initial_progress() -> void:
	boss_beaten = "spor" in _cleared_init # (yalnız test için)
	for r in rooms:
		if r.id in _cleared_init:
			r.cleared = true
			_set_room_thawed(r, true)
	if not boss_beaten:
		principal.freeze()
	if not room_by_id("1a").cleared:
		teacher.freeze()
	else:
		teacher.model.raise = 0.0
	_update_shared_frost(true)
	if _all_rooms_cleared():
		_open_gym(true)
	_gym_lock_label.text = "%d / %d" % [cleared_count(), FIGHT_ROOMS.size()]

# ================================================================== GameMap: yol bulma ve sınırlar

func zone_of(p: Vector3) -> int:
	var q := Vector2(p.x, p.z)
	for i in rooms.size():
		if (rooms[i].rect as Rect2).has_point(q):
			return i + 1
	return 0


## Hol ile koridor birbirini görür (geniş açıklık), ama yürürken holün kapısından geçilir.
func can_see(a: Vector3, b: Vector3) -> bool:
	var za := zone_of(a)
	var zb := zone_of(b)
	if za == zb:
		return true
	var hall := rooms.size()
	return (za == 0 and zb == hall) or (za == hall and zb == 0)


func nav_target(from: Vector3, to: Vector3) -> Vector3:
	var zf := zone_of(from)
	var zt := zone_of(to)
	if zf == zt:
		return to
	if zf != 0:
		return _door_step(rooms[zf - 1], from, false)
	return _door_step(rooms[zt - 1], from, true)


## Kapının hizasındaysan karşıya geç; değilsen önce kapının önüne gel.
func _door_step(r: Dictionary, from: Vector3, entering: bool) -> Vector3:
	var door: Vector3 = r.door
	var n: Vector3 = r.normal
	var rel := from - door
	rel.y = 0
	var lateral := (rel - n * rel.dot(n)).length()
	var aligned := lateral < float(r.door_w) * 0.5 - 0.45
	var inside := door + n * 1.6
	var outside := door - n * 1.6
	if entering:
		return inside if aligned else outside
	return outside if aligned else inside


func clamp_to_yard(p: Vector3, margin := 1.0) -> Vector3:
	var q := Vector2(p.x, p.z)
	var best := q
	var bd := INF
	var rects: Array[Rect2] = [corridor_rect]
	for r in rooms:
		rects.append(r.rect)
	for rr in rects:
		var m := minf(margin, minf(rr.size.x, rr.size.y) * 0.45)
		var g := rr.grow(-m)
		var c := Vector2(clampf(q.x, g.position.x, g.end.x), clampf(q.y, g.position.y, g.end.y))
		var d := c.distance_squared_to(q)
		if d < bd:
			bd = d
			best = c
			if d < 0.0001:
				break
	return Vector3(best.x, p.y, best.y)


func goal_point() -> Variant:
	if not active_room.is_empty() or _exiting:
		return null
	if boss_beaten:
		return exit_point
	# Hedef, kapının biraz içi: oraya varan oyuncu odaya girmiş olur
	if _all_rooms_cleared():
		var gr := room_by_id("spor")
		return (gr.door as Vector3) + (gr.normal as Vector3) * 1.3
	var pp := game.player.global_position
	var best: Variant = null
	var bd := INF
	for r in rooms:
		if r.fight and not r.cleared and r.id != "spor":
			var d := (r.door as Vector3).distance_to(pp)
			if d < bd:
				bd = d
				best = (r.door as Vector3) + (r.normal as Vector3) * 1.3
	return best

# ================================================================== ortam

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("c9dcf2")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cfd6ee")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.tonemap_exposure = 0.95
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	we.add_to_group("gfx_env")
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -24, 0)
	sun.light_color = Color("fff1dc")
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.5
	sun.shadow_opacity = 0.7
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42.0
	sun.add_to_group("gfx_sun")
	add_child(sun)


func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(170, 170)
	var g := B.add(self, plane, B.shader_mat("res://shaders/snow_ground.gdshader"), Vector3(0, -0.03, 0))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	B.solid_box(collider_root, Vector3(240, 1, 240), Vector3(0, -0.5, 0))


func _floor_mat(spec: Array, frost: float) -> ShaderMaterial:
	return B.shader_mat("res://shaders/school_floor.gdshader", {
		"pattern": spec[0], "color_a": spec[1], "color_b": spec[2], "tile": 1.0, "frost": frost})


func _floor_quad(rect: Rect2, mat: Material) -> void:
	var pm := PlaneMesh.new()
	pm.size = rect.size
	var mi := B.add(self, pm, mat, Vector3(rect.get_center().x, 0.0, rect.get_center().y))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_floors() -> void:
	for r in rooms:
		var m := _floor_mat(r.floor, 1.0 if r.fight else 0.6)
		r.mat = m
		_floor_quad(r.rect, m)
		if r.id == "hol":
			_hall_mat = m
		# Odanın buz süsleri (eriyince kaybolur) ve lamba malzemesi
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(0.86, 0.95, 1.0, 0.9)
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.roughness = 0.1
		fm.metallic_specular = 0.9
		fm.emission_enabled = true
		fm.emission = Color("8fd0ff")
		fm.emission_energy_multiplier = 0.35
		r.frost_mat = fm
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color("9fb6d6")
		lm.emission_enabled = true
		lm.emission = Color("6f9ccf")
		lm.emission_energy_multiplier = 0.25
		r.lamp_mat = lm
		var fn := Node3D.new()
		frost_root.add_child(fn)
		r.frost_node = fn
	_corridor_mat = _floor_mat([1, Color("f3ead8"), Color("bcd3ee")], 0.6)
	_floor_quad(corridor_rect, _corridor_mat)

# ================================================================== duvarlar

func _segments(a: float, b: float, openings: Array) -> Array:
	var cuts: Array = []
	for o in openings:
		var ov: Vector2 = o
		cuts.append([ov.x - ov.y * 0.5, ov.x + ov.y * 0.5])
	cuts.sort_custom(func(p, q): return p[0] < q[0])
	var out: Array = []
	var cur := a
	for c in cuts:
		if c[0] > cur:
			out.append([cur, c[0]])
		cur = maxf(cur, c[1])
	if cur < b:
		out.append([cur, b])
	return out


## Doğu-batı yönünde duvar. cn: kuzey yüzü renkleri, cs: güney yüzü renkleri [duvar, lambri]
func _wall_ew(xa: float, xb: float, z: float, kind: String, cn: Array, cs: Array, openings: Array = []) -> void:
	for seg in _segments(xa, xb, openings):
		_wall_piece(Vector3((seg[0] + seg[1]) * 0.5, 0, z), seg[1] - seg[0], false, kind, cn, cs)
	for o in openings:
		var ov: Vector2 = o
		for e in [ov.x - ov.y * 0.5, ov.x + ov.y * 0.5]:
			_door_post(Vector3(e, 0, z), false, kind)


## Kuzey-güney yönünde duvar. cw: batı yüzü, ce: doğu yüzü
func _wall_ns(za: float, zb: float, x: float, kind: String, cw: Array, ce: Array, openings: Array = []) -> void:
	for seg in _segments(za, zb, openings):
		_wall_piece(Vector3(x, 0, (seg[0] + seg[1]) * 0.5), seg[1] - seg[0], true, kind, cw, ce)
	for o in openings:
		var ov: Vector2 = o
		for e in [ov.x - ov.y * 0.5, ov.x + ov.y * 0.5]:
			_door_post(Vector3(x, 0, e), true, kind)


func _wall_piece(c: Vector3, length: float, ns: bool, kind: String, ca: Array, cb: Array) -> void:
	var h := H_TALL if kind == "tall" else (H_PART if kind == "part" else H_GLASS)
	var solid_h := H_LOW if kind == "glass" else h
	var along := Vector3(0, 0, 1) if ns else Vector3(1, 0, 0)
	var across := Vector3(1, 0, 0) if ns else Vector3(0, 0, 1)
	var sz := func(l: float, hh: float, th: float) -> Vector3:
		return Vector3(th, hh, l) if ns else Vector3(l, hh, th)
	for side in [-1.0, 1.0]:
		var cols: Array = ca if side < 0.0 else cb
		var off: Vector3 = across * side * T * 0.25
		B.box(static_root, sz.call(length, H_LOW, T * 0.5), c + off + Vector3(0, H_LOW * 0.5, 0), cols[1])
		if solid_h > H_LOW:
			B.box(static_root, sz.call(length, solid_h - H_LOW, T * 0.5), c + off + Vector3(0, H_LOW + (solid_h - H_LOW) * 0.5, 0), cols[0])
		B.add(static_root, B.box_mesh(sz.call(length, 0.08, 0.05)), B.mat(TRIM), c + across * side * (T * 0.5 + 0.02) + Vector3(0, H_LOW, 0), Vector3.ZERO, Vector3.ONE, false)
		B.add(static_root, B.box_mesh(sz.call(length, 0.12, 0.04)), B.mat(Color(cols[1]).darkened(0.3)), c + across * side * (T * 0.5 + 0.02) + Vector3(0, 0.06, 0), Vector3.ZERO, Vector3.ONE, false)
	if kind == "glass":
		var gh := H_GLASS - H_LOW
		B.add(static_root, B.box_mesh(sz.call(length, gh, 0.05)), B.mat(Color("d6f0ff"), 0.05, {"alpha": 0.2, "spec": 0.9}), c + Vector3(0, H_LOW + gh * 0.5, 0), Vector3.ZERO, Vector3.ONE, false)
		var n := maxi(1, int(round(length / 1.6)))
		for i in range(1, n):
			var p := c + along * (-length * 0.5 + length * i / n)
			B.box(static_root, sz.call(0.07, gh, 0.12), p + Vector3(0, H_LOW + gh * 0.5, 0), TRIM)
	B.box(static_root, sz.call(length + 0.02, 0.1, T + 0.08), c + Vector3(0, h + 0.05, 0), CAP)
	var colh := H_TALL if kind == "tall" else COL_H
	var sb := B.solid_box(collider_root, sz.call(length, colh, T), c + Vector3(0, colh * 0.5, 0))
	sb.set_meta("wall", true)


func _door_post(p: Vector3, ns: bool, kind: String) -> void:
	var h := 3.25 if kind != "tall" else H_TALL
	var s := Vector3(T + 0.12, h, 0.16) if ns else Vector3(0.16, h, T + 0.12)
	B.box(static_root, s, p + Vector3(0, h * 0.5, 0), TRIM)
	B.box(static_root, s * Vector3(1.05, 0, 1.05) + Vector3(0, 0.1, 0), p + Vector3(0, h + 0.05, 0), CAP)


func _build_walls() -> void:
	var r1a: Array = rooms[0].cols
	var rmu: Array = rooms[1].cols
	var rku: Array = rooms[2].cols
	var rre: Array = rooms[3].cols
	var rka: Array = rooms[4].cols
	var rsp: Array = rooms[5].cols
	# Kuzey dış duvar (yüksek, süslü)
	_wall_ew(X0, GX, Z0, "tall", BRICK, rsp)
	_wall_ew(GX, 0, Z0, "tall", BRICK, r1a)
	_wall_ew(0, 13, Z0, "tall", BRICK, rmu)
	_wall_ew(13, X1, Z0, "tall", BRICK, rku)
	# Güney dış duvar (alçak + cam; çıkış kapısı holde)
	_wall_ew(X0, GX, Z1, "glass", rsp, BRICK)
	_wall_ew(GX, -1, Z1, "glass", rre, BRICK)
	_wall_ew(-1, 7, Z1, "glass", CORR, BRICK, [Vector2(exit_point.x, 2.6)])
	_wall_ew(7, X1, Z1, "glass", rka, BRICK)
	# Yan dış duvarlar (kuzey yarısı yüksek, güney yarısı alçak)
	_wall_ns(Z0, CZ1, X0, "tall", BRICK, rsp)
	_wall_ns(CZ1, Z1, X0, "glass", BRICK, rsp)
	_wall_ns(Z0, CZ0, X1, "tall", rku, BRICK)
	_wall_ns(CZ0, CZ1, X1, "tall", CORR, BRICK)
	_wall_ns(CZ1, Z1, X1, "glass", rka, BRICK)
	# Koridor duvarları (camlı)
	_wall_ew(GX, 0, CZ0, "glass", r1a, CORR, [Vector2(-6.5, 3.2)])
	_wall_ew(0, 13, CZ0, "glass", rmu, CORR, [Vector2(6.5, 3.2)])
	_wall_ew(13, X1, CZ0, "glass", rku, CORR, [Vector2(19.5, 3.2)])
	_wall_ew(GX, -1, CZ1, "glass", CORR, rre, [Vector2(-7, 3.2)])
	_wall_ew(7, X1, CZ1, "glass", CORR, rka, [Vector2(16.5, 3.2)])
	# Bölme duvarlar
	_wall_ns(Z0, CZ0, 0, "part", r1a, rmu)
	_wall_ns(Z0, CZ0, 13, "part", rmu, rku)
	_wall_ns(CZ1, Z1, -1, "part", rre, CORR)
	_wall_ns(CZ1, Z1, 7, "part", CORR, rka)
	_wall_ns(Z0, CZ0, GX, "part", rsp, r1a)
	_wall_ns(CZ0, CZ1, GX, "part", rsp, CORR, [Vector2(0, 3.6)])
	_wall_ns(CZ1, Z1, GX, "part", rsp, rre)
	# Holün koridora açılan ağzı: süslü kemer direkleri
	for x in [-1.0, 7.0]:
		_door_post(Vector3(x, 0, CZ1), false, "glass")


## Odanın görünen duvarında süs ışıkları (donukken sönük, kurtarılınca yanar) ve buz sarkıtları
func _room_lights_and_ice(r: Dictionary, x0: float, x1: float, z_face: float, top: float) -> void:
	var count := int((x1 - x0) / 1.1)
	var prev := Vector3.ZERO
	for i in count + 1:
		var x := x0 + (x1 - x0) * i / count
		var sag := sin(float(i % 4) / 4.0 * PI) * 0.22
		var p := Vector3(x, top - 0.18 - sag, z_face + 0.12)
		if i > 0:
			B.rod(static_root, prev, p, 0.012, Color("3b4252"), 4)
		B.add(static_root, B.sphere_mesh(0.075, 8), r.lamp_mat, p + Vector3(0, -0.07, 0.02), Vector3.ZERO, Vector3(1, 1.3, 1), false)
		prev = p
	# Buz sarkıtları
	var fn: Node3D = r.frost_node
	var x2 := x0 + 0.2
	while x2 < x1 - 0.2:
		var l := _rng.randf_range(0.25, 0.75)
		B.add(fn, B.cyl_mesh(0.07, 0.0, l, 6), r.frost_mat, Vector3(x2, top - l * 0.5 - 0.02, z_face + 0.08), Vector3.ZERO, Vector3.ONE, false)
		x2 += _rng.randf_range(0.3, 0.9)


## Yerde buz kristali kümesi (oda kurtarılınca erir)
func _crystals(r: Dictionary, p: Vector3, n := 4) -> void:
	var fn: Node3D = r.frost_node
	for i in n:
		var a := _rng.randf() * TAU
		var off := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.0, 0.45)
		var s := _rng.randf_range(0.18, 0.34)
		var mi := B.add(fn, B.sphere_mesh(s, 4), r.frost_mat, p + off + Vector3(0, s * 0.9, 0), Vector3(_rng.randf_range(-20, 20), _rng.randf_range(0, 90), _rng.randf_range(-20, 20)), Vector3(0.7, 1.6, 0.7))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ================================================================== 1-A sınıfı

func _build_room_1a(r: Dictionary) -> void:
	var zf := Z0 + T * 0.5
	board_label = SchoolProps.blackboard(static_root, labels_root, -6.5, zf, BOARD_PROF)
	# Alfabe kartları: tek yazı (tek çizim çağrısı), kartlar harflerin altına hizalanır
	var letters := ["A", "B", "C", "Ç", "D", "E", "F", "G"]
	var txt := "  ".join(letters)
	var font: Font = load("res://assets/fonts/Baloo2-800.ttf")
	var fs := 44
	var px := 0.01
	var total := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * px
	for i in letters.size():
		var pre := font.get_string_size(txt.substr(0, i * 3), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * px
		var w := font.get_string_size(letters[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * px
		var lx := -6.5 - total * 0.5 + pre + w * 0.5
		B.box(static_root, Vector3(0.44, 0.48, 0.04), Vector3(lx, 3.75, zf + 0.04), SchoolProps.RAINBOW[i % 8])
	var al := B.label3d(labels_root, txt, Vector3(-6.5, 3.73, zf + 0.07), fs, Color.WHITE)
	al.shaded = false
	SchoolProps.window(static_root, r.frost_node, r.frost_mat, -11.2, 2.15, zf)
	SchoolProps.window(static_root, r.frost_node, r.frost_mat, -1.8, 2.15, zf)
	SchoolProps.clock(static_root, Vector3(-11.2, 3.75, zf + 0.06))
	for k in 2:
		SchoolProps.drawing(static_root, Vector3(-0.9 if k == 0 else -12.4, 3.6, zf + 0.03), _rng)
	_room_lights_and_ice(r, GX + 0.3, -0.3, zf, H_TALL)
	SchoolProps.teacher_desk(static_root, Vector3(-6.5, 0, -13.4))
	B.solid_box(collider_root, Vector3(2.4, 1.0, 1.0), Vector3(-6.5, 0.5, -13.4))
	# Sıralar: ortada kapıdan tahtaya uzanan geniş koridor
	var chair_cols := SchoolProps.RAINBOW
	var k2 := 0
	for z in [-11.0, -8.4, -5.8]:
		for x in [-11.0, -8.7, -4.3, -2.0]:
			SchoolProps.desk(static_root, Vector3(x, 0, z), chair_cols[k2 % chair_cols.size()], _rng)
			B.solid_box(collider_root, Vector3(1.25, 0.95, 1.35), Vector3(x, 0.475, z + 0.33))
			k2 += 3
	# Akvaryum (sınıfın balığı!)
	var tank := Vector3(-1.2, 0, -14.9)
	B.box(static_root, Vector3(1.3, 0.8, 0.6), tank + Vector3(0, 0.4, 0), SchoolProps.WOOD_D)
	B.add(static_root, B.box_mesh(Vector3(1.1, 0.6, 0.45)), B.mat(Color("5ec8f0"), 0.05, {"alpha": 0.55, "spec": 1.0}), tank + Vector3(0, 1.1, 0), Vector3.ZERO, Vector3.ONE, false)
	B.add(static_root, B.sphere_mesh(0.09, 8), B.mat(Color("ff8a3d"), 0.4, {"emit": 0.3}), tank + Vector3(-0.15, 1.15, 0.05), Vector3.ZERO, Vector3(1.4, 1, 0.7))
	B.add(static_root, B.sphere_mesh(0.07, 8), B.mat(Color("ffc93c"), 0.4, {"emit": 0.3}), tank + Vector3(0.25, 0.98, -0.05), Vector3.ZERO, Vector3(1.4, 1, 0.7))
	B.solid_box(collider_root, Vector3(1.3, 1.4, 0.7), tank + Vector3(0, 0.7, 0))
	# Dünya küresi (vurunca döner)
	var gp := SchoolProp.new().setup("globe", Vector3(-11.3, 0, -13.8), Vector3(0.8, 1.6, 0.8), 1.2)
	B.add(gp, B.cyl_mesh(0.3, 0.35, 0.08, 14), B.mat(SchoolProps.WOOD_D), Vector3(0, 0.04, 0))
	B.add(gp, B.cyl_mesh(0.04, 0.04, 0.8, 6), B.mat(Color("c0a060"), 0.3, {"metal": 0.6}), Vector3(0, 0.45, 0))
	B.add(gp, B.torus_mesh(0.44, 0.48, 24, 4), B.mat(Color("c0a060"), 0.3, {"metal": 0.6}), Vector3(0, 1.2, 0), Vector3(0, 0, 90))
	gp.visual.position.y = 1.2
	gp.visual.rotation_degrees.z = 23
	B.add(gp.visual, B.sphere_mesh(0.4, 18), B.mat(Color("3a8dde"), 0.35), Vector3.ZERO)
	for i in 5:
		var a := i * 1.3
		B.add(gp.visual, B.sphere_mesh(0.16, 8), B.mat(Color("4cc37a"), 0.6), Vector3(cos(a) * 0.33, sin(i * 2.1) * 0.2, sin(a) * 0.33), Vector3.ZERO, Vector3(1.3, 0.8, 0.6))
	_add_prop(gp)
	_crystals(r, Vector3(-12.2, 0, -4.2))
	_crystals(r, Vector3(-0.8, 0, -9.0))
	_crystals(r, Vector3(-9.8, 0, -14.6), 3)
	SchoolProps.snow_tub(static_root, Vector3(-0.9, 0, -4.0))
	snow_piles.append(Vector3(-0.9, 0, -4.0))
	_build_teacher()
	r.spawns = [Vector3(-12.2, 0, -12.5), Vector3(-0.8, 0, -12.5), Vector3(-9.85, 0, -9.4), Vector3(-3.15, 0, -9.4),
		Vector3(-12.2, 0, -6.85), Vector3(-0.8, 0, -6.85), Vector3(-6.5, 0, -11.6), Vector3(-9.85, 0, -12.4)]

# ================================================================== müzik sınıfı

func _build_room_music(r: Dictionary) -> void:
	var zf := Z0 + T * 0.5
	SchoolProps.window(static_root, r.frost_node, r.frost_mat, 1.8, 2.15, zf)
	SchoolProps.window(static_root, r.frost_node, r.frost_mat, 11.2, 2.15, zf)
	# Dev nota çizgisi ve notalar
	for i in 5:
		B.add(static_root, B.box_mesh(Vector3(5.6, 0.04, 0.02)), B.mat(Color("3b2f6b")), Vector3(6.5, 2.45 + i * 0.2, zf + 0.03), Vector3.ZERO, Vector3.ONE, false)
	var nc := [Color("e84a4a"), Color("ffc93c"), Color("4cc37a"), Color("3a8dde"), Color("ff6fae")]
	for i in 5:
		SchoolProps.music_note(static_root, Vector3(4.3 + i * 1.05, 2.45 + [0.1, 0.4, 0.25, 0.55, 0.2][i], zf + 0.06), nc[i], 0.9)
	SchoolProps.sconce(static_root, Vector3(3.4, 3.4, zf), r.lamp_mat)
	SchoolProps.sconce(static_root, Vector3(9.6, 3.4, zf), r.lamp_mat)
	_room_lights_and_ice(r, 0.3, 12.7, zf, H_TALL)
	# Piyano (vurunca nota çalar)
	SchoolProps.piano(static_root, Vector3(6.5, 0, -15.2))
	_add_prop(SchoolProp.new().setup("piano", Vector3(6.5, 0, -14.85), Vector3(2.1, 1.45, 1.4), 1.0))
	# Ksilofon (sırayla Do-Re-Mi...)
	SchoolProps.xylophone(static_root, Vector3(2.6, 0, -11.0))
	_add_prop(SchoolProp.new().setup("xylo", Vector3(2.6, 0, -11.0), Vector3(1.95, 0.95, 0.8), 0.8))
	# Davul seti: büyük davul "BUM!" ile etraftakileri sersemletir
	var dp := SchoolProp.new().setup("drum", Vector3(10.4, 0, -11.8), Vector3(2.0, 1.3, 1.6), 0.7)
	SchoolProps.drum_kit(static_root, dp.visual, Vector3(10.4, 0, -11.8))
	_add_prop(dp)
	# Sandalyeler yay şeklinde piyanoya bakar
	for i in 5:
		var a := deg_to_rad(-52.0 + i * 26.0)
		var cp := Vector3(6.5 + sin(a) * 3.3, 0, -10.6 + cos(a) * 3.3)
		SchoolProps.chair(static_root, cp, SchoolProps.RAINBOW[i + 1], rad_to_deg(a))
		B.solid_box(collider_root, Vector3(0.5, 0.9, 0.5), cp + Vector3(0, 0.45, 0))
	SchoolProps.guitar(static_root, Vector3(12.3, 0, -6.4), -70)
	_crystals(r, Vector3(0.8, 0, -4.4))
	_crystals(r, Vector3(12.2, 0, -14.6), 3)
	_crystals(r, Vector3(6.5, 0, -6.4), 3)
	SchoolProps.snow_tub(static_root, Vector3(12.1, 0, -4.1))
	snow_piles.append(Vector3(12.1, 0, -4.1))
	r.spawns = [Vector3(1.2, 0, -14.4), Vector3(11.8, 0, -14.6), Vector3(4.4, 0, -13.2), Vector3(8.8, 0, -13.2),
		Vector3(1.0, 0, -7.0), Vector3(12.0, 0, -8.5), Vector3(6.5, 0, -12.2)]

# ================================================================== kütüphane

func _build_room_library(r: Dictionary) -> void:
	var zf := Z0 + T * 0.5
	for x in [15.3, 19.5, 23.7]:
		SchoolProps.bookshelf(static_root, Vector3(x, 0, zf + 0.3), _rng)
		_add_prop(SchoolProp.new().setup("books", Vector3(x, 0, zf + 0.33), Vector3(3.5, 2.7, 0.62), 1.4))
	var bl := B.label3d(labels_root, "KÜTÜPHANE", Vector3(17.4, 3.75, zf + 0.05), 80, Color("2f6b4f"), Color.WHITE)
	bl.shaded = false
	var sh := B.label3d(labels_root, "ŞŞŞT!", Vector3(23.4, 3.7, zf + 0.05), 90, Color("e84a4a"), Color.WHITE)
	sh.shaded = false
	sh.rotation_degrees.z = -8
	SchoolProps.sconce(static_root, Vector3(13.8, 3.3, zf), r.lamp_mat)
	SchoolProps.sconce(static_root, Vector3(25.2, 3.3, zf), r.lamp_mat)
	_room_lights_and_ice(r, 13.3, X1 - 0.3, zf, H_TALL)
	for x in [16.2, 22.8]:
		SchoolProps.round_table(static_root, Vector3(x, 0, -10.5))
		B.solid_cyl(collider_root, 1.0, 0.9, Vector3(x, 0, -10.5))
		for side in [-1.0, 1.0]:
			var cp := Vector3(x + side * 1.4, 0, -10.5)
			SchoolProps.chair(static_root, cp, Color("4cc37a") if side < 0 else Color("ff8a3d"), -90.0 * side)
			B.solid_box(collider_root, Vector3(0.5, 0.9, 0.5), cp + Vector3(0, 0.45, 0))
	# Yeni cilalanmış kaygan parke (penguenler bayılır!)
	var ice_c := Vector3(19.5, 0, -7.0)
	ice_zones.append({"center": Vector2(ice_c.x, ice_c.z), "radii": Vector2(3.2, 1.9)})
	_gloss(ice_c, Vector2(3.2, 1.9))
	SchoolProps.wet_floor_sign(static_root, labels_root, Vector3(23.4, 0, -5.4))
	SchoolProps.giant_pencil(static_root, Vector3(25.1, 0, -10.2), 4.4, 180)
	B.solid_box(collider_root, Vector3(0.8, 0.8, 6.0), Vector3(25.1, 0.4, -10.2))
	SchoolProps.beanbag(static_root, Vector3(14.3, 0, -5.4), Color("ff6fae"))
	SchoolProps.beanbag(static_root, Vector3(15.9, 0, -4.3), Color("3a8dde"))
	B.solid_cyl(collider_root, 0.5, 0.7, Vector3(14.3, 0, -5.4))
	B.solid_cyl(collider_root, 0.5, 0.7, Vector3(15.9, 0, -4.3))
	_crystals(r, Vector3(13.8, 0, -13.6))
	_crystals(r, Vector3(24.6, 0, -14.2), 3)
	_crystals(r, Vector3(21.5, 0, -4.2), 3)
	SchoolProps.snow_tub(static_root, Vector3(24.8, 0, -4.1))
	snow_piles.append(Vector3(24.8, 0, -4.1))
	r.spawns = [Vector3(14.2, 0, -13.8), Vector3(24.0, 0, -13.8), Vector3(19.5, 0, -13.6), Vector3(14.2, 0, -8.4),
		Vector3(19.5, 0, -11.8), Vector3(23.8, 0, -6.6)]


## Parlak kaygan zemin (koridordaki ıslak zemin, kütüphanedeki cila)
func _gloss(c: Vector3, radii: Vector2) -> void:
	var m := B.mat(Color("e8f6ff"), 0.02, {"alpha": 0.42, "spec": 1.0})
	B.add(static_root, B.cyl_mesh(1.0, 1.0, 0.01, 28), m, c + Vector3(0, 0.012, 0), Vector3.ZERO, Vector3(radii.x, 1, radii.y), false)
	B.add(static_root, B.cyl_mesh(1.0, 1.0, 0.01, 28), B.mat(Color.WHITE, 0.02, {"alpha": 0.35, "spec": 1.0}), c + Vector3(-radii.x * 0.25, 0.016, -radii.y * 0.2), Vector3(0, 20, 0), Vector3(radii.x * 0.35, 1, radii.y * 0.12), false)

# ================================================================== resim atölyesi

func _build_room_art(r: Dictionary) -> void:
	var zf := CZ1 + T * 0.5
	# Koridor camına asılı resimler (ip ve mandallarla)
	for x in [-11.9, -10.0, -4.2, -2.2]:
		SchoolProps.drawing(static_root, Vector3(x, 1.62, zf + 0.06), _rng)
	B.add(static_root, B.box_mesh(Vector3(4.3, 0.02, 0.02)), B.mat(Color("8a5a3c")), Vector3(-10.85, 1.98, zf + 0.06), Vector3.ZERO, Vector3.ONE, false)
	B.add(static_root, B.box_mesh(Vector3(4.0, 0.02, 0.02)), B.mat(Color("8a5a3c")), Vector3(-3.2, 1.98, zf + 0.06), Vector3.ZERO, Vector3.ONE, false)
	_room_lights_and_ice(r, GX + 0.3, -8.8, zf, H_GLASS + 0.1)
	_room_lights_and_ice(r, -5.2, -1.3, zf, H_GLASS + 0.1)
	SchoolProps.easel(static_root, Vector3(-11.3, 0, 6.0), 25, 0)
	SchoolProps.easel(static_root, Vector3(-2.7, 0, 6.0), -25, 1)
	SchoolProps.easel(static_root, Vector3(-11.4, 0, 13.4), 15, 2)
	for p in [Vector3(-11.3, 0, 6.0), Vector3(-2.7, 0, 6.0), Vector3(-11.4, 0, 13.4)]:
		B.solid_box(collider_root, Vector3(1.0, 2.0, 0.8), p + Vector3(0, 1.0, 0))
	SchoolProps.art_table(static_root, Vector3(-6.0, 0, 10.0), _rng)
	B.solid_box(collider_root, Vector3(3.2, 0.95, 2.6), Vector3(-6.0, 0.475, 10.0))
	SchoolProps.sink(static_root, Vector3(-11.9, 0, 3.55))
	B.solid_box(collider_root, Vector3(1.4, 1.0, 0.6), Vector3(-11.9, 0.5, 3.55))
	# Palet şeklinde halı
	B.add(static_root, B.cyl_mesh(1.6, 1.6, 0.03, 24), B.mat(Color("f2d9b0"), 0.95), Vector3(-6.0, 0.015, 13.9), Vector3.ZERO, Vector3(1.3, 1, 0.8), false)
	for i in 6:
		var a := -2.6 + i * 0.75
		B.add(static_root, B.cyl_mesh(0.28, 0.28, 0.035, 14), B.mat(SchoolProps.RAINBOW[i]), Vector3(-6.0 + cos(a) * 1.4, 0.02, 13.9 + sin(a) * 0.8), Vector3.ZERO, Vector3.ONE, false)
	# Yerde boya lekeleri
	for i in 9:
		var sp := Vector3(_rng.randf_range(-12.5, -1.5), 0.014, _rng.randf_range(4.0, 15.5))
		B.add(static_root, B.cyl_mesh(0.2, 0.2, 0.01, 10), B.mat(SchoolProps.RAINBOW[_rng.randi() % 8]), sp, Vector3.ZERO, Vector3(_rng.randf_range(0.8, 1.8), 1, _rng.randf_range(0.6, 1.4)), false)
	# Boya kovaları (vurunca devrilip renk patlaması: etraftakiler sersemler)
	var bc := [Color("e84a4a"), Color("3a8dde"), Color("ffc93c"), Color("4cc37a")]
	var bp := [Vector3(-12.1, 0, 8.9), Vector3(-12.1, 0, 10.6), Vector3(-1.9, 0, 8.9), Vector3(-1.9, 0, 10.6)]
	for i in 4:
		var pp := SchoolProp.new().setup("paint", bp[i], Vector3(0.7, 0.6, 0.7), 0.4)
		SchoolProps.paint_bucket(pp.visual, bc[i])
		pp.data["color"] = bc[i]
		_add_prop(pp)
	_crystals(r, Vector3(-12.3, 0, 15.2))
	_crystals(r, Vector3(-1.7, 0, 15.2), 3)
	_crystals(r, Vector3(-9.0, 0, 4.0), 3)
	SchoolProps.snow_tub(static_root, Vector3(-1.8, 0, 13.3))
	snow_piles.append(Vector3(-1.8, 0, 13.3))
	r.spawns = [Vector3(-12.2, 0, 4.3), Vector3(-1.8, 0, 4.3), Vector3(-9.5, 0, 7.8), Vector3(-2.8, 0, 7.8),
		Vector3(-6.0, 0, 12.4), Vector3(-12.0, 0, 15.0), Vector3(-3.6, 0, 15.0), Vector3(-9.0, 0, 12.6)]

# ================================================================== kantin

func _build_room_canteen(r: Dictionary) -> void:
	var zf := CZ1 + T * 0.5
	_room_lights_and_ice(r, 7.3, 14.6, zf, H_GLASS + 0.1)
	SchoolProps.counter(static_root, Vector3(21.4, 0, 3.6), 5.8)
	B.solid_box(collider_root, Vector3(5.9, 1.1, 0.8), Vector3(21.4, 0.55, 3.6))
	# Menü panosu
	B.box(static_root, Vector3(2.6, 0.8, 0.06), Vector3(21.4, 1.8, 3.22), Color("2f3a4f"))
	var ml := B.label3d(labels_root, "MENÜ\nÇorba • Elma • Kakao", Vector3(21.4, 1.8, 3.27), 34, Color("fff3c4"))
	ml.shaded = false
	# Kakao makinesi (vurunca sıcak kakao verir)
	SchoolProps.cocoa_machine(static_root, Vector3(8.4, 0, 3.75), labels_root)
	var cp := SchoolProp.new().setup("cocoa", Vector3(8.6, 0, 3.8), Vector3(2.0, 2.2, 0.9), 1.4)
	_cocoa_light = B.add(cp.visual, B.sphere_mesh(0.09, 10), B.mat(Color("4cff7a"), 0.3, {"emit": 2.5}), Vector3(-0.6, 1.95, 0.43))
	_cocoa_light.set_meta("nobatch", true)
	_add_prop(cp)
	_steam = CPUParticles3D.new()
	_steam.amount = 6
	_steam.lifetime = 1.6
	_steam.direction = Vector3.UP
	_steam.spread = 15.0
	_steam.initial_velocity_min = 0.4
	_steam.initial_velocity_max = 0.7
	_steam.gravity = Vector3(0, 0.2, 0)
	_steam.scale_amount_min = 0.6
	_steam.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.35, 0.35)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.albedo_color = Color(1, 1, 1, 0.35)
	var gt := GradientTexture2D.new()
	var gg := Gradient.new()
	gg.set_color(0, Color(1, 1, 1, 1))
	gg.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gg
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	sm.albedo_texture = gt
	q.material = sm
	_steam.mesh = q
	_steam.position = Vector3(8.4, 0.75, 4.25)
	dynamic_root.add_child(_steam)
	for p in [Vector3(11.5, 0, 7.6), Vector3(21.0, 0, 7.6), Vector3(11.5, 0, 12.2), Vector3(21.0, 0, 12.2)]:
		SchoolProps.lunch_table(static_root, p, _rng)
		B.solid_box(collider_root, Vector3(4.1, 0.95, 2.2), p + Vector3(0, 0.475, 0))
	SchoolProps.fridge(static_root, Vector3(25.25, 0, 3.6))
	B.solid_box(collider_root, Vector3(1.0, 2.0, 0.7), Vector3(25.25, 1.0, 3.6))
	SchoolProps.plant(static_root, Vector3(14.3, 0, 15.2))
	SchoolProps.plant(static_root, Vector3(18.7, 0, 15.2))
	_crystals(r, Vector3(7.8, 0, 15.2))
	_crystals(r, Vector3(25.2, 0, 15.2), 3)
	_crystals(r, Vector3(16.5, 0, 9.8), 3)
	SchoolProps.snow_tub(static_root, Vector3(25.0, 0, 10.0))
	snow_piles.append(Vector3(25.0, 0, 10.0))
	r.spawns = [Vector3(8.6, 0, 5.8), Vector3(24.9, 0, 6.0), Vector3(8.6, 0, 14.6), Vector3(24.9, 0, 14.6),
		Vector3(16.5, 0, 10.0), Vector3(16.5, 0, 14.6), Vector3(14.6, 0, 6.6), Vector3(18.7, 0, 12.6)]

# ================================================================== spor salonu

func _build_gym(r: Dictionary) -> void:
	var zf := Z0 + T * 0.5
	var cx := (X0 + GX) * 0.5
	# Saha çizgileri
	var line := B.mat(Color("ffffff"), 0.6)
	var yl := B.mat(Color("ffc93c"), 0.6)
	var y := 0.012
	for z in [Z0 + 0.9, Z1 - 0.9]:
		B.add(static_root, B.box_mesh(Vector3(GX - X0 - 1.8, 0.005, 0.1)), line, Vector3(cx, y, z), Vector3.ZERO, Vector3.ONE, false)
	for x in [X0 + 0.9, GX - 0.9]:
		B.add(static_root, B.box_mesh(Vector3(0.1, 0.005, Z1 - Z0 - 1.8)), line, Vector3(x, y, 0), Vector3.ZERO, Vector3.ONE, false)
	B.add(static_root, B.box_mesh(Vector3(GX - X0 - 1.8, 0.005, 0.1)), line, Vector3(cx, y, 0), Vector3.ZERO, Vector3.ONE, false)
	B.add(static_root, B.torus_mesh(1.75, 1.85, 40, 3), line, Vector3(cx, y, 0), Vector3.ZERO, Vector3(1, 0.02, 1), false)
	B.add(static_root, B.cyl_mesh(1.75, 1.75, 0.004, 32), B.mat(Color("e84a4a"), 0.6), Vector3(cx, y - 0.003, 0), Vector3.ZERO, Vector3.ONE, false)
	for zz in [Z0 + 0.9, Z1 - 0.9]:
		var dir := 1.0 if zz < 0 else -1.0
		B.add(static_root, B.box_mesh(Vector3(3.6, 0.004, 4.4)), B.mat(Color("3a8dde"), 0.6), Vector3(cx, y - 0.002, zz + dir * 2.2), Vector3.ZERO, Vector3.ONE, false)
		B.add(static_root, B.torus_mesh(1.7, 1.8, 32, 3), yl, Vector3(cx, y, zz + dir * 4.4), Vector3.ZERO, Vector3(1, 0.02, 1), false)
	# Duvar: skor tabelası, pota, pankart
	B.box(static_root, Vector3(2.6, 1.15, 0.12), Vector3(-25.0, 3.4, zf + 0.06), Color("1d2433"))
	var sl := B.label3d(labels_root, "EV  00 : 00  KONUK", Vector3(-25.0, 3.42, zf + 0.14), 44, Color("ff6a3d"))
	sl.shaded = false
	sl.modulate = Color(1.6, 0.6, 0.3)
	var hp := SchoolProp.new().setup("hoop", Vector3(-20.5, 2.75, zf + 0.42), Vector3(1.9, 1.45, 0.75), 0.35)
	SchoolProps.hoop(static_root, hp.visual, Vector3(-20.5, 3.55, zf + 0.08))
	hp.visual.position = Vector3(0, 0.3, 0.12)
	_add_prop(hp)
	B.box(static_root, Vector3(3.2, 0.8, 0.08), Vector3(-15.8, 3.5, zf + 0.05), Color("2e4f8f"))
	var gl := B.label3d(labels_root, "SPOR SALONU", Vector3(-15.8, 3.5, zf + 0.1), 56, Color("ffc93c"))
	gl.shaded = false
	SchoolProps.sconce(static_root, Vector3(-27.0, 3.6, zf), r.lamp_mat)
	SchoolProps.sconce(static_root, Vector3(-18.2, 3.6, zf), r.lamp_mat)
	_room_lights_and_ice(r, X0 + 0.3, GX - 0.3, zf, H_TALL)
	SchoolProps.bleachers(static_root, -26.0, -9.0, 9.0)
	B.solid_box(collider_root, Vector3(2.3, 1.4, 18.0), Vector3(-26.75, 0.7, 0))
	SchoolProps.gym_mat(static_root, Vector3(-15.4, 0, 14.6), 0)
	SchoolProps.gym_mat(static_root, Vector3(-17.6, 0, 14.6), 0)
	SchoolProps.ball_cart(static_root, Vector3(-14.6, 0, -14.3))
	B.solid_box(collider_root, Vector3(1.3, 1.2, 0.9), Vector3(-14.6, 0.6, -14.3))
	for p in [Vector3(-24.0, 0, 11.5), Vector3(-17.0, 0, 11.5), Vector3(-24.0, 0, -11.5)]:
		SchoolProps.cone(static_root, p)
	_crystals(r, Vector3(-27.0, 0, -14.8))
	_crystals(r, Vector3(-14.2, 0, 15.0))
	_crystals(r, Vector3(-27.0, 0, 14.8), 3)
	_crystals(r, Vector3(-17.5, 0, -6.0), 3)
	for p in [Vector3(-14.2, 0, -6.0), Vector3(-14.2, 0, 6.5)]:
		SchoolProps.snow_tub(static_root, p)
		snow_piles.append(p)
	r.spawns = [Vector3(-21.0, 0, -3.2), Vector3(-23.0, 0, -12.0), Vector3(-17.5, 0, -12.0), Vector3(-23.0, 0, 6.0), Vector3(-17.5, 0, 6.0)]

# ================================================================== giriş holü

func _build_hall(_r: Dictionary) -> void:
	# Kardelen amblemli yuvarlak halı
	var c := Vector3(3, 0, 9.5)
	B.add(static_root, B.cyl_mesh(2.5, 2.5, 0.03, 32), B.mat(Color("2e4f8f"), 0.95), c + Vector3(0, 0.015, 0), Vector3.ZERO, Vector3.ONE, false)
	B.add(static_root, B.cyl_mesh(2.2, 2.2, 0.035, 32), B.mat(Color("f4f8ff"), 0.95), c + Vector3(0, 0.017, 0), Vector3.ZERO, Vector3.ONE, false)
	B.rod(static_root, c + Vector3(0.0, 0.04, 1.3), c + Vector3(0.1, 0.04, -0.6), 0.06, Color("4cc37a"), 6)
	B.add(static_root, B.sphere_mesh(0.3, 10), B.mat(Color("4cc37a")), c + Vector3(-0.35, 0.04, 0.6), Vector3(0, 30, 0), Vector3(1.6, 0.1, 0.5), false)
	B.add(static_root, B.sphere_mesh(0.3, 10), B.mat(Color("4cc37a")), c + Vector3(0.4, 0.04, 0.3), Vector3(0, -30, 0), Vector3(1.6, 0.1, 0.5), false)
	for k in 3:
		var a := deg_to_rad(-40.0 + k * 40.0)
		B.add(static_root, B.sphere_mesh(0.3, 12), B.mat(Color.WHITE, 0.6), c + Vector3(0.1 + sin(a) * 0.35, 0.05, -0.65 - cos(a) * 0.35), Vector3(0, rad_to_deg(a), 0), Vector3(0.6, 0.12, 1.3), false)
	var kl := B.label3d(labels_root, "KARDELEN İLKOKULU", c + Vector3(0, 0.06, 1.75), 48, Color("2e4f8f"))
	kl.rotation_degrees.x = -90
	kl.shaded = false
	SchoolProps.trophy_case(static_root, Vector3(-0.42, 0, 8.8), 90)
	B.solid_box(collider_root, Vector3(0.7, 1.9, 2.5), Vector3(-0.42, 0.95, 8.8))
	SchoolProps.bench(static_root, Vector3(6.45, 0, 9.0), 90, Color("3a8dde"))
	B.solid_box(collider_root, Vector3(0.5, 0.5, 1.9), Vector3(6.45, 0.25, 9.0))
	for p in [Vector3(-0.35, 0, 15.3), Vector3(6.35, 0, 15.3), Vector3(-0.4, 0, 3.75), Vector3(6.4, 0, 3.75)]:
		SchoolProps.plant(static_root, p, 0.85)
		B.solid_cyl(collider_root, 0.35, 1.0, p)
	# Okul zili (vurunca çalar)
	var bp := SchoolProp.new().setup("bell", Vector3(5.6, 0, 13.4), Vector3(0.7, 1.6, 0.7), 1.3)
	B.add(bp, B.cyl_mesh(0.12, 0.2, 1.0, 10), B.mat(SchoolProps.WOOD_D), Vector3(0, 0.5, 0))
	B.add(bp, B.box_mesh(Vector3(0.7, 0.08, 0.1)), B.mat(SchoolProps.WOOD_D), Vector3(0, 1.62, 0))
	bp.visual.position = Vector3(0, 1.58, 0)
	B.add(bp.visual, B.cyl_mesh(0.1, 0.3, 0.38, 14), B.mat(Color("ffcf3f"), 0.25, {"metal": 0.8}), Vector3(0, -0.2, 0))
	B.add(bp.visual, B.sphere_mesh(0.06, 8), B.mat(Color("8a5a00")), Vector3(0, -0.42, 0))
	_add_prop(bp)
	# Kapıdan içeri savrulan kar + paspas
	for p in [Vector3(1.2, 0, 15.3), Vector3(4.9, 0, 15.4), Vector3(0.4, 0, 14.6)]:
		B.snow_lump(static_root, p, _rng.randf_range(0.4, 0.6), 0.35)
	B.box(static_root, Vector3(2.2, 0.03, 1.0), Vector3(exit_point.x, 0.015, 14.9), Color("8a5a3c"))
	# Çıkış kapısı (iki kanat) ve "ÇIKIŞ" tabelası
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var hinge := Node3D.new()
		hinge.position = Vector3(exit_point.x + side * 1.28, 0, Z1)
		dynamic_root.add_child(hinge)
		B.box(hinge, Vector3(1.25, 2.3, 0.12), Vector3(-side * 0.63, 1.15, 0), Color("2e6fbf"))
		B.add(hinge, B.box_mesh(Vector3(0.8, 1.0, 0.03)), B.mat(Color("bfe6ff"), 0.1, {"emit": 0.4}), Vector3(-side * 0.63, 1.55, 0.07))
		_exit_doors.append(hinge)
	B.solid_box(collider_root, Vector3(2.6, COL_H, 0.3), Vector3(exit_point.x, COL_H * 0.5, Z1))
	B.box(static_root, Vector3(1.6, 0.5, 0.12), Vector3(exit_point.x, 2.95, Z1), Color("1f8a4c"))
	var el := B.label3d(labels_root, "ÇIKIŞ", Vector3(exit_point.x, 2.95, Z1 + 0.08), 60, Color.WHITE)
	el.shaded = false
	el.modulate = Color(1.4, 1.4, 1.4)
	SchoolProps.snow_tub(static_root, Vector3(0.35, 0, 13.0))
	snow_piles.append(Vector3(0.35, 0, 13.0))
	_build_principal()

# ================================================================== koridor

func _build_corridor() -> void:
	var zb := CZ0 + T * 0.5
	var banks := [[GX + 0.4, -8.5], [-4.5, 4.5], [8.5, 17.5], [21.5, X1 - 0.4]]
	var lockers_total := 0
	for bk in banks:
		var x0: float = bk[0]
		var x1: float = bk[1]
		var count := int((x1 - x0) / 0.62)
		var skip: Array = []
		var want := 2 if count < 10 else 3
		while skip.size() < want:
			var i := _rng.randi_range(0, count - 1)
			if not i in skip:
				skip.append(i)
		var centers := SchoolProps.locker_bank(static_root, x0, x1, zb, skip)
		B.solid_box(collider_root, Vector3(x1 - x0, 1.45, 0.4), Vector3((x0 + x1) * 0.5, 0.725, zb + 0.2))
		for i in skip:
			var cx: float = centers[i]
			var col := SchoolProps.RAINBOW[(i * 3 + int(absf(x0))) % SchoolProps.RAINBOW.size()]
			var lp := SchoolProp.new().setup("locker", Vector3(cx, 0, zb + 0.25), Vector3(0.6, 1.4, 0.52), 0.8)
			lp.visual.position = Vector3(-0.26, 0, 0.24)
			SchoolProps.locker_door(lp.visual, col)
			_add_prop(lp)
			lockers_total += 1
	# Islak zemin (kayarsın!)
	var wc := Vector3(12.0, 0, 0.3)
	ice_zones.append({"center": Vector2(wc.x, wc.z), "radii": Vector2(2.8, 1.9)})
	_gloss(wc, Vector2(2.8, 1.9))
	SchoolProps.wet_floor_sign(static_root, labels_root, Vector3(8.9, 0, -1.7))
	SchoolProps.wet_floor_sign(static_root, labels_root, Vector3(15.2, 0, 2.2))
	for p in [Vector3(-11.0, 0, 2.55), Vector3(10.5, 0, 2.55), Vector3(23.4, 0, 2.55)]:
		SchoolProps.bench(static_root, p, 0, Color("e84a4a"))
		B.solid_box(collider_root, Vector3(1.8, 0.5, 0.45), p + Vector3(0, 0.25, 0))
	SchoolProps.water_fountain(static_root, Vector3(-2.6, 0, 2.6))
	B.solid_box(collider_root, Vector3(0.6, 1.0, 0.45), Vector3(-2.6, 0.5, 2.6))
	SchoolProps.plant(static_root, Vector3(25.3, 0, 2.3), 0.85)
	B.solid_cyl(collider_root, 0.35, 1.0, Vector3(25.3, 0, 2.3))
	# Koridorun iki ucunda kar küveti, kapı önlerinde savrulmuş kar
	for p in [Vector3(-11.6, 0, 1.6), Vector3(24.5, 0, -0.9)]:
		SchoolProps.snow_tub(static_root, p)
		snow_piles.append(p)
	for p in [Vector3(-12.3, 0, -1.6), Vector3(2.0, 0, -1.9), Vector3(20.6, 0, 1.8)]:
		B.snow_lump(static_root, p, _rng.randf_range(0.35, 0.55), 0.3)
	spawn_points = [Vector3(-10.5, 0, -0.5), Vector3(24.0, 0, 0.5), Vector3(6.5, 0, -1.4), Vector3(-6.5, 0, -1.4),
		Vector3(19.5, 0, -1.4), Vector3(-7.0, 0, 1.4), Vector3(16.5, 0, 1.4)]

# ================================================================== dışarısı

func _build_outside() -> void:
	# Duvar diplerinde kar, çevrede çam ağaçları (pencerelerden ve kesitten görünür)
	var x := X0 - 0.6
	while x < X1 + 0.6:
		if absf(x - exit_point.x) > 2.2:
			B.snow_lump(static_root, Vector3(x, 0, Z1 + 0.55), _rng.randf_range(0.45, 0.7), 0.45)
		B.snow_lump(static_root, Vector3(x, 0, Z0 - 0.6), _rng.randf_range(0.5, 0.8), 0.5)
		x += _rng.randf_range(1.1, 1.8)
	var z := Z0
	while z < Z1:
		B.snow_lump(static_root, Vector3(X0 - 0.6, 0, z), _rng.randf_range(0.5, 0.7), 0.45)
		B.snow_lump(static_root, Vector3(X1 + 0.6, 0, z), _rng.randf_range(0.5, 0.7), 0.45)
		z += _rng.randf_range(1.2, 1.9)
	for p in [Vector3(-24, 0, -21), Vector3(-15, 0, -22.5), Vector3(-5, 0, -20.5), Vector3(5, 0, -22), Vector3(15, 0, -20.8), Vector3(23, 0, -22),
			Vector3(-23, 0, 20), Vector3(-11, 0, 21), Vector3(12, 0, 20.5), Vector3(22, 0, 19.5),
			Vector3(-32, 0, -8), Vector3(-32.5, 0, 7), Vector3(30, 0, -7), Vector3(30.5, 0, 8)]:
		_pine(p, _rng.randf_range(1.0, 1.35))
	# Çıkış kapısının önünde kürenmiş yol ve basamak
	B.box(static_root, Vector3(3.6, 0.04, 9.0), Vector3(exit_point.x, 0.0, Z1 + 4.6), SchoolYard.C_PAVE)
	B.box(static_root, Vector3(3.4, 0.2, 0.9), Vector3(exit_point.x, 0.1, Z1 + 0.6), Color("b7b4bb"))
	for side in [-1.0, 1.0]:
		B.snow_bank_line(static_root, Vector3(exit_point.x + side * 2.2, 0, Z1 + 1.4), Vector3(exit_point.x + side * 2.2, 0, Z1 + 9.0), _rng, 0.4, 0.6, 0.4)


func _pine(p: Vector3, s: float) -> void:
	B.cyl(static_root, 0.18 * s, 0.26 * s, 1.4 * s, p + Vector3(0, 0.7 * s, 0), SchoolYard.C_WOOD_DARK)
	var y := 0.9 * s
	for i in 4:
		var t := float(i) / 4.0
		var rr := lerpf(2.0, 0.7, t) * s
		var h := lerpf(2.0, 1.4, t) * s
		B.add(static_root, B.cyl_mesh(0.0, rr, h, 10), B.mat(SchoolYard.C_PINE if i % 2 == 0 else SchoolYard.C_PINE_LIGHT), p + Vector3(0, y + h * 0.5, 0), Vector3(0, i * 17, 0))
		B.add(static_root, B.cyl_mesh(0.0, rr * 0.82, h * 0.62, 10), B.mat(SchoolYard.C_SNOW, 0.95), p + Vector3(0, y + h * 0.69 + 0.04, 0), Vector3(0, i * 17 + 9, 0))
		y += h * 0.55

# ================================================================== tabelalar, kilit, rehber ok

func _build_sign(r: Dictionary) -> void:
	if not r.fight:
		return
	var door: Vector3 = r.door
	var n := Node3D.new()
	dynamic_root.add_child(n)
	if r.id == "spor":
		n.position = Vector3(door.x - 0.2, 3.25, door.z + 2.15)
	else:
		n.position = Vector3(door.x, 2.88, door.z + 0.02)
	var w := 3.4
	var cols: Array = r.cols
	B.add(n, B.box_mesh(Vector3(w, 0.62, 0.1)), B.mat(cols[1]), Vector3.ZERO)
	B.add(n, B.box_mesh(Vector3(w - 0.12, 0.5, 0.11)), B.mat(Color("fffaf0")), Vector3.ZERO)
	var l := B.label3d(n, r.title, Vector3(-0.25, 0.0, 0.07), 46, Color(cols[1]).darkened(0.3))
	l.shaded = false
	var st := B.add(n, Pickup.star_mesh(), B.mat(Color("9aa6ba"), 0.5), Vector3(w * 0.5 - 0.35, 0, 0.08))
	st.scale = Vector3.ONE * 0.85
	r.star = st


func _build_gym_lock() -> void:
	var r := room_by_id("spor")
	_gym_lock = _ice_wall(r.door, true, 3.6)
	var l := B.label3d(_gym_lock, "", Vector3(0, 1.3, 0.3), 72, Color.WHITE, Color("1d4f9a"))
	l.rotation_degrees.y = 90
	l.position = Vector3(0.3, 1.25, 0)
	l.no_depth_test = true
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_gym_lock_label = l


## Kapı aralığına buz duvarı (oda savaşında kapanır, kurtarılınca kırılır)
func _ice_wall(center: Vector3, ns: bool, width: float) -> Node3D:
	var n := Node3D.new()
	n.position = center
	n.rotation_degrees.y = 90.0 if ns else 0.0
	dynamic_root.add_child(n)
	var ice := B.mat(Color("bfefff"), 0.05, {"alpha": 0.6, "emit": 0.35, "spec": 1.0})
	var mi := B.add(n, B.box_mesh(Vector3(width, 2.4, 0.3)), ice, Vector3(0, 1.2, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 5:
		var s := 0.22 + (i % 2) * 0.12
		var sp := B.add(n, B.sphere_mesh(s, 4), ice, Vector3(-width * 0.4 + i * width * 0.2, 2.45 + s * 0.6, 0), Vector3(0, 45, 0), Vector3(0.7, 1.8, 0.7))
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flake := B.mat(Color.WHITE, 0.4, {"emit": 1.2})
	for k in 3:
		for side in [-1.0, 1.0]:
			B.add(n, B.box_mesh(Vector3(0.9, 0.08, 0.04)), flake, Vector3(0, 1.3, 0.17 * side), Vector3(0, 0, k * 60.0), Vector3.ONE, false)
	var sb := StaticBody3D.new()
	sb.collision_layer = B.LAYER_WORLD
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(width, COL_H, 0.4)
	cs.shape = sh
	cs.position.y = COL_H * 0.5
	sb.add_child(cs)
	n.add_child(sb)
	n.scale = Vector3(1, 0.05, 1)
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return n


func _shatter(n: Node3D, width: float) -> void:
	if n == null or not is_instance_valid(n):
		return
	var c := n.global_position
	var basis := n.global_transform.basis
	n.queue_free()
	var ice := B.mat(Color("bfefff"), 0.1, {"emit": 0.3})
	for i in 10:
		var chunk := MeshInstance3D.new()
		chunk.mesh = B.box_mesh(Vector3(0.35, 0.35, 0.2))
		chunk.material_override = ice
		chunk.scale = Vector3.ONE * randf_range(0.6, 1.4)
		var along := basis.x * randf_range(-width * 0.5, width * 0.5)
		var out := basis.z * (1.0 if randf() < 0.5 else -1.0)
		game.fx.debris(chunk, c + along + Vector3(0, randf_range(0.3, 2.2), 0), out * randf_range(2, 5) + Vector3(0, randf_range(3, 7), 0), 1.6, 0.1)
	game.fx.poof(c + Vector3(0, 1.2, 0), Color("cfefff"), 1.8)
	game.fx.sparkle(c + Vector3(0, 1.4, 0), Color("9fe8ff"), 16)
	Sfx.play("ice_break")
	game.shake(0.35)


func _build_guide() -> void:
	_guide = Node3D.new()
	dynamic_root.add_child(_guide)
	var gold := B.mat(Color("ffd84d"), 0.4, {"emit": 1.0})
	B.add(_guide, B.cyl_mesh(0.0, 0.5, 0.75, 4), gold, Vector3(0, 0, 0), Vector3(180, 45, 0), Vector3.ONE, false)
	B.add(_guide, B.box_mesh(Vector3(0.32, 0.7, 0.32)), gold, Vector3(0, 0.7, 0), Vector3(0, 45, 0), Vector3.ONE, false)
	_guide.visible = false

# ================================================================== oyun akışı

func _process(delta: float) -> void:
	_time += delta
	if game == null or game.player == null:
		return
	_update_guide(delta)
	_update_cocoa()
	if game.state != "school" or not game.player.alive:
		return
	var pp := game.player.global_position
	if active_room.is_empty():
		_check_room_enter(pp)
		_update_patrol(delta, pp)
		_check_exit(pp)
	else:
		_update_fight(delta)


func _update_guide(delta: float) -> void:
	var g: Variant = goal_point() if game.state != "cutscene" else null
	_guide.visible = g != null
	if g == null:
		return
	var gp: Vector3 = g
	var target := gp + Vector3(0, 3.5 + sin(_time * 5.0) * 0.3, 0)
	if _guide_pos == Vector3.ZERO or _guide_pos.distance_to(target) > 8.0:
		_guide_pos = target
	_guide_pos = _guide_pos.lerp(target, 1.0 - exp(-8.0 * delta))
	_guide.position = _guide_pos
	_guide.rotation.y += delta * 2.0


func _update_cocoa() -> void:
	if _cocoa_light == null:
		return
	var p: SchoolProp = _cocoa_light.get_parent().get_parent()
	var ready := p.cooldown <= 0.0
	_cocoa_light.material_override = B.mat(Color("4cff7a") if ready else Color("ff4d4d"), 0.3, {"emit": 2.5 if ready else 1.2})
	_steam.emitting = ready


func _check_room_enter(pp: Vector3) -> void:
	for r in rooms:
		if not r.fight or r.cleared:
			continue
		if r.id == "spor" and not _gym_open:
			continue
		if (r.rect as Rect2).grow(-1.1).has_point(Vector2(pp.x, pp.z)):
			if r.id == "spor" and game.wants_story("spor"):
				_gym_story(r)
			else:
				_start_fight(r)
			return


func _start_fight(r: Dictionary) -> void:
	active_room = r
	r.pending = _groups_for(r.id)
	r.alive = []
	r.next_t = 1.0 if r.id != "spor" else 1.6
	var total := 0
	for g in r.pending:
		total += (g as Array).size()
	game.wave_total = total
	game.wave_killed = 0
	game.hud.set_title(r.title)
	# Kapıda duran düşmanları dışarı it, sonra kapıyı buzla kapat
	var door: Vector3 = r.door
	var n: Vector3 = r.normal
	for e in game.enemies:
		if is_instance_valid(e) and e.global_position.distance_to(door) < float(r.door_w) * 0.5 + 0.8:
			e.global_position = door - n * 1.8
	r.barrier = _ice_wall(door, absf(n.x) > 0.5, r.door_w)
	Sfx.play("freeze")
	if r.id == "spor":
		game.hud.banner("BUZ PROFESÖRÜ!", "Son ders: kartopu savaşı!", Color("cfeeff"), 2.2)
		Sfx.play("boss_horn")
		game.shake(0.5)
	else:
		game.hud.banner(r.title, r.sub, Color("fff6a0"), 1.8)
		game.fx.float_text(door + n * 1.2 + Vector3(0, 2.6, 0), "Kapı dondu!", Color("9fe8ff"), 48)


func _update_fight(delta: float) -> void:
	var r := active_room
	var alive: Array = []
	for e in r.alive:
		if is_instance_valid(e) and (e as Enemy).alive:
			alive.append(e)
	r.alive = alive
	var pending: Array = r.pending
	if not pending.is_empty():
		if alive.size() <= 1:
			r.next_t -= delta
			if r.next_t <= 0.0:
				var first := float(game.wave_killed) == 0.0 and alive.is_empty()
				_spawn_group(r, pending.pop_front())
				r.next_t = 1.4
				if not first:
					game.fx.float_text(game.player.global_position + Vector3(0, 2.6, 0), ["Daha fazlası!", "Bir grup daha!", "Saklananlar çıktı!"].pick_random(), Color("ffd6a0"), 50)
	elif alive.is_empty():
		_clear_room(r)


func _spawn_group(r: Dictionary, group: Array) -> void:
	var pp := game.player.global_position
	var spots: Array = (r.spawns as Array).duplicate()
	spots.shuffle()
	spots.sort_custom(func(a, b): return (a as Vector3).distance_to(pp) > (b as Vector3).distance_to(pp))
	_spawning_group = true
	for i in group.size():
		var kind: String = group[i]
		var pos: Vector3 = spots[i % spots.size()]
		if kind == "profesor":
			pos = r.spawns[0]
		pos += Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
		var e := game.spawn_enemy_at(kind, pos)
		if kind == "profesor":
			e.facing = Vector3(0, 0, 1)
	_spawning_group = false


func on_enemy_spawned(e: Node3D) -> void:
	if active_room.is_empty():
		return
	(active_room.alive as Array).append(e)
	if not _spawning_group:
		game.wave_total += 1


func on_enemy_killed(e: Node3D) -> void:
	if active_room.is_empty():
		return
	(active_room.alive as Array).erase(e)
	if e is BossEnemy and active_room.id == "spor":
		_melt_minions.call_deferred()


## Profesör yenilince kalan minik kardan adamlar da erir
func _melt_minions() -> void:
	for e in game.enemies.duplicate():
		if is_instance_valid(e) and e.alive:
			(e as Enemy).die(Vector3.UP)


func _clear_room(r: Dictionary) -> void:
	r.cleared = true
	active_room = {}
	game.hud.set_title("OKUL MACERASI")
	_shatter(r.barrier, r.door_w)
	r.barrier = null
	if r.id == "spor" and game.wants_story("spor_son"):
		_gym_end_story(r)
		return
	_set_room_thawed(r, false)
	_update_shared_frost(false)
	if is_instance_valid(_gym_lock_label):
		_gym_lock_label.text = "%d / %d" % [cleared_count(), FIGHT_ROOMS.size()]
	var c: Rect2 = r.rect
	var center := Vector3(c.get_center().x, 0, c.get_center().y)
	if r.id == "spor":
		_school_saved(center)
		return
	if r.id == "1a":
		teacher.thaw()
	var bonus := 6 + _level * 2
	game.stars_run += bonus
	game.hud.stars_changed()
	game.hud.banner("%s KURTARILDI!" % r.title, "Buzlar eridi! +%d yıldız" % bonus, Color("ffe27a"), 2.0)
	Sfx.play("win")
	Sfx.play("magic", 0.0, -3.0)
	game.fx.confetti(game.player.global_position + Vector3(0, 1.0, 0), 70)
	# Ödül: yıldız yağmuru + bir güçlendirme (canı azsa kakao)
	var drop := clamp_to_yard(center.lerp(game.player.global_position, 0.5), 1.5)
	for i in 5:
		var a := randf() * TAU
		game.spawn_pickup("star", drop + Vector3(0, 0.6, 0), Vector3(cos(a) * 2.5, 6.5, sin(a) * 2.5))
	game.spawn_pickup(Pickup.POWERUPS.pick_random(), drop, Vector3(0, 6, 0))
	if game.player.hp < game.player.max_hp:
		game.spawn_pickup("cocoa", clamp_to_yard(drop + Vector3(1.5, 0, 0), 1.5), Vector3(0, 6, 0))
	game.bank_progress()
	if _all_rooms_cleared():
		get_tree().create_timer(2.4, false).timeout.connect(func():
			if is_instance_valid(self):
				_open_gym(false))


func _open_gym(instant: bool) -> void:
	if _gym_open:
		return
	_gym_open = true
	if instant:
		_gym_lock.queue_free()
		return
	_shatter(_gym_lock, 3.6)
	game.hud.banner("SPOR SALONU AÇILDI!", "Buz Profesörü seni bekliyor!", Color("cfeeff"), 2.2)
	Sfx.play("boss_horn")


func _school_saved(center: Vector3) -> void:
	boss_beaten = true
	principal.thaw()
	_update_shared_frost(false)
	game.fx.confetti(game.player.global_position + Vector3(0, 1.0, 0), 140)
	game.on_school_saved(center)


## Oda buzunun erimesi: zemin buzu, sarkıtlar, pencere buzu; ışıklar yanar, tabelaya yıldız
func _set_room_thawed(r: Dictionary, instant: bool) -> void:
	var m: ShaderMaterial = r.mat
	var fm: StandardMaterial3D = r.frost_mat
	var lm: StandardMaterial3D = r.lamp_mat
	var fn: Node3D = r.frost_node
	var warm := Color("ffd27a")
	if instant:
		m.set_shader_parameter("frost", 0.0)
		fn.visible = false
		lm.emission = warm
		lm.emission_energy_multiplier = 2.4
		lm.albedo_color = Color("fff1c4")
	else:
		var tw := create_tween()
		tw.tween_method(func(v: float): m.set_shader_parameter("frost", v), 1.0, 0.0, 2.2).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(fm, "albedo_color:a", 0.0, 1.8)
		tw.parallel().tween_property(lm, "emission", warm, 1.2)
		tw.parallel().tween_property(lm, "emission_energy_multiplier", 2.4, 1.2)
		tw.parallel().tween_property(lm, "albedo_color", Color("fff1c4"), 1.2)
		tw.tween_callback(func(): fn.visible = false)
	var st: MeshInstance3D = r.star
	if st != null:
		st.material_override = B.mat(Color("ffcf3f"), 0.3, {"metal": 0.5, "emit": 0.8})
		if not instant:
			st.scale = Vector3.ONE * 0.2
			st.create_tween().tween_property(st, "scale", Vector3.ONE * 1.1, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Koridor ve holün buzu, kurtarılan oda sayısıyla azalır
func _update_shared_frost(instant: bool) -> void:
	var target := 0.0 if boss_beaten else 0.75 * (1.0 - float(cleared_count()) / FIGHT_ROOMS.size())
	for m in [_corridor_mat, _hall_mat]:
		var sm: ShaderMaterial = m
		if instant:
			sm.set_shader_parameter("frost", target)
		else:
			var from: float = sm.get_shader_parameter("frost")
			create_tween().tween_method(func(v: float): sm.set_shader_parameter("frost", v), from, target, 1.8)


## Koridorda arada bir sınıflardan kaçan kardan adamlar dolaşır
func _update_patrol(delta: float, pp: Vector3) -> void:
	if boss_beaten or _patrol_left <= 0 or zone_of(pp) != 0:
		return
	_patrol_t -= delta
	if _patrol_t > 0.0:
		return
	_patrol_t = randf_range(9.0, 13.0)
	if game.enemies.size() >= 2 + mini(_level, 2):
		return
	var candidates: Array[Vector3] = []
	for r in rooms:
		if r.fight and not r.cleared and r.id != "spor":
			candidates.append((r.door as Vector3) - (r.normal as Vector3) * 1.4)
	candidates.append_array(spawn_points)
	var far: Array[Vector3] = []
	for c in candidates:
		if c.distance_to(pp) > 9.0 and zone_of(c) == 0:
			far.append(c)
	if far.is_empty():
		return
	var n := 1 if randf() < 0.6 else 2
	for i in mini(n, _patrol_left):
		var sp: Vector3 = far.pick_random()
		var e := game.spawn_enemy_at(["snowman", "kid", "mini", "snowman"].pick_random(), sp)
		_patrol_left -= 1
		if i == 0:
			game.fx.float_text(e.global_position + Vector3(0, 2.4, 0), "Sınıftan kaçtı!", Color("ffd6a0"), 44)


func _check_exit(pp: Vector3) -> void:
	if _exiting:
		return
	if not _exit_armed:
		if pp.distance_to(exit_point) > 3.0:
			_exit_armed = true
		return
	if absf(pp.x - exit_point.x) < 1.5 and pp.z > Z1 - 1.25:
		_exiting = true
		for i in _exit_doors.size():
			var d := _exit_doors[i]
			d.create_tween().tween_property(d, "rotation:y", deg_to_rad(100.0 if i == 0 else -100.0), 0.4).set_trans(Tween.TRANS_BACK)
		Sfx.play("door")
		game.exit_school()

# ================================================================== vurulabilir eşyalar

func _add_prop(p: SchoolProp) -> void:
	dynamic_root.add_child(p)
	props.append(p)


func find_prop_target(from: Vector3, dir: Vector3, max_d: float) -> Node3D:
	var best: Node3D = null
	var bs := INF
	for p in props:
		if not p.is_targetable():
			continue
		var to := p.global_position - from
		to.y = 0
		var d := to.length()
		if d > max_d or d < 0.3:
			continue
		var ang := dir.angle_to(to / d)
		if ang > 0.6 or not can_see(from, p.global_position + (from - p.global_position).normalized() * 0.6):
			continue
		var s := d * (1.0 + ang)
		if s < bs:
			bs = s
			best = p
	return best


func on_prop_hit(body: Node, pos: Vector3, from_player: bool) -> void:
	if not from_player or not (body is SchoolProp):
		return
	var p: SchoolProp = body
	if not p.is_targetable():
		if p.kind in ["piano", "xylo"]:
			_play_note(p, pos, randi() % 8)
		return
	match p.kind:
		"locker":
			_open_locker(p)
		"piano":
			_play_note(p, pos, randi() % 8)
			p.cooldown = 0.12
		"xylo":
			_play_note(p, pos, _xylo_i % 8)
			_xylo_i += 1
			p.cooldown = 0.12
			if _xylo_i == 8:
				game.fx.float_text(p.global_position + Vector3(0, 2.4, 0), "MÜZİK USTASI!", Color("ff9ff0"), 60)
				_pop_stars(p.global_position + Vector3(0, 1.0, 0), 4)
				Sfx.play("praise")
		"drum":
			_drum_boom(p)
		"paint":
			_paint_burst(p)
		"books":
			_books_fall(p)
		"globe":
			_spin_globe(p)
		"cocoa":
			_cocoa(p)
		"hoop":
			_hoop_score(p)
		"bell":
			_ring_bell(p)


func _pop_stars(pos: Vector3, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		game.spawn_pickup("star", pos, Vector3(cos(a) * 2.2, 5.5, sin(a) * 2.2))


func _open_locker(p: SchoolProp) -> void:
	p.used = true
	var d := p.visual
	d.create_tween().tween_property(d, "rotation:y", deg_to_rad(-115.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("locker", 0.1)
	var front := p.global_position + Vector3(0, 0.8, 0.9)
	var r := randf()
	if r < 0.16 and game.enemies.size() < 9:
		game.spawn_enemy_at("mini", clamp_to_yard(p.global_position + Vector3(0, 0, 1.3), 0.8))
		game.fx.float_text(front + Vector3(0, 1.4, 0), "Sürpriz!", Color("ff9f9f"), 54)
	elif r < 0.34:
		game.spawn_pickup(Pickup.POWERUPS.pick_random(), clamp_to_yard(front + Vector3(0, -0.8, 0.4), 0.8), Vector3(0, 5, 2))
		game.fx.float_text(front + Vector3(0, 1.4, 0), "Hazine!", Color("ffe27a"), 52)
	elif r < 0.5 and game.player.hp < game.player.max_hp:
		game.spawn_pickup("cocoa", clamp_to_yard(front + Vector3(0, -0.8, 0.4), 0.8), Vector3(0, 5, 2))
	else:
		_pop_stars(front, 3)
		game.fx.float_text(front + Vector3(0, 1.4, 0), "Yıldızlar!", Color("ffe27a"), 48)
	game.fx.sparkle(front, Color("ffe27a"), 10)


func _play_note(p: SchoolProp, pos: Vector3, i: int) -> void:
	var pitch := pow(2.0, NOTE_STEPS[i] / 12.0)
	Sfx.play_pitch("note", pitch, -2.0)
	var col: Color = SchoolProps.RAINBOW[i % 8]
	game.fx.float_text(pos + Vector3(randf_range(-0.3, 0.3), 1.2, 0), NOTE_NAMES[i] + "!", col.lightened(0.2), 54, 0.8)
	game.fx.sparkle(pos + Vector3(0, 0.4, 0), col, 6)
	game.fx.confetti(pos + Vector3(0, 0.6, 0), 6)
	if p.kind == "piano" and randf() < 0.2:
		_pop_stars(p.global_position + Vector3(0, 1.4, 0.8), 1)


func _drum_boom(p: SchoolProp) -> void:
	p.cooldown = 5.0
	Sfx.play("drum")
	game.shake(0.6)
	var v := p.visual
	v.scale = Vector3.ONE * 1.25
	v.create_tween().tween_property(v, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var c := p.global_position
	game.fx.float_text(c + Vector3(0, 2.2, 0), "BUM!", Color("ff6a3d"), 90)
	_shockwave(c, 6.0, Color("ff8a3d"))
	var n := 0
	for e in game.enemies:
		if is_instance_valid(e) and e.alive and e.global_position.distance_to(c) < 6.5 and same_zone(e.global_position, c):
			var en := e as Enemy
			if en.kind != "boss":
				en.stun(2.2)
				var away := en.global_position - c
				away.y = 0
				en._knock += away.normalized() * 6.0
				n += 1
	if n >= 2:
		game.fx.float_text(c + Vector3(0, 3.0, 0), "Hepsi sersemledi!", Color("ffe27a"), 50)


## Yerde genişleyen halka (davul, boya)
func _shockwave(c: Vector3, r: float, col: Color) -> void:
	var ring := B.add(dynamic_root, B.torus_mesh(0.85, 1.0, 40, 4), B.mat(col, 0.5, {"unshaded": true, "alpha": 0.8}), Vector3(c.x, 0.08, c.z), Vector3.ZERO, Vector3(0.3, 0.05, 0.3), false)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(r, 0.05, r), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ring.queue_free)


func _paint_burst(p: SchoolProp) -> void:
	p.used = true
	var col: Color = p.data.get("color", Color("e84a4a"))
	var v := p.visual
	v.create_tween().tween_property(v, "rotation:x", deg_to_rad(80.0), 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var c := p.global_position
	Sfx.play("paint")
	game.shake(0.3)
	game.fx.poof(c + Vector3(0, 0.6, 0), col, 2.2)
	game.fx.sparkle(c + Vector3(0, 0.8, 0), col.lightened(0.3), 18)
	game.fx.float_text(c + Vector3(0, 2.0, 0), "RENK PATLAMASI!", col.lightened(0.25), 60)
	_shockwave(c, 4.0, col)
	# Yerde kalıcı boya gölü
	for i in 6:
		var a := randf() * TAU
		var d := randf_range(0.3, 2.2)
		var s := randf_range(0.35, 0.8)
		var sp := clamp_to_yard(c + Vector3(cos(a) * d, 0, sin(a) * d), 0.3)
		var mi := B.add(dynamic_root, B.cyl_mesh(1.0, 1.0, 0.01, 14), B.mat(col, 0.3, {"spec": 0.7}), sp + Vector3(0, 0.018 + i * 0.001, 0), Vector3.ZERO, Vector3(s * randf_range(0.8, 1.4), 1, s), false)
		mi.scale = Vector3(0.05, 1, 0.05)
		mi.create_tween().tween_property(mi, "scale", Vector3(s * 1.2, 1, s), 0.3).set_delay(i * 0.04)
	for e in game.enemies.duplicate():
		if is_instance_valid(e) and e.alive and e.global_position.distance_to(c) < 4.2:
			var en := e as Enemy
			if en.kind != "boss":
				en.stun(2.6)
				en.take_hit(1, (en.global_position - c).normalized(), {})
				if is_instance_valid(en) and en.alive:
					game.fx.float_text(en.global_position + Vector3(0, en.height + 0.6, 0), "Boyandı!", col.lightened(0.3), 44)


func _books_fall(p: SchoolProp) -> void:
	p.used = true
	Sfx.play("books")
	var c := p.global_position
	for i in 7:
		var book := MeshInstance3D.new()
		book.mesh = B.box_mesh(Vector3(0.12, 0.45, 0.34))
		book.material_override = B.mat(SchoolProps.RAINBOW[randi() % 8])
		game.fx.debris(book, c + Vector3(randf_range(-1.4, 1.4), randf_range(1.0, 2.3), 0.35), Vector3(randf_range(-1.5, 1.5), randf_range(1, 3), randf_range(2.0, 4.0)), 2.4, 0.06)
	_pop_stars(c + Vector3(0, 1.2, 0.8), 3)
	game.fx.float_text(c + Vector3(0, 2.8, 0.6), "Kitap yağmuru!", Color("bff7c9"), 54)


func _spin_globe(p: SchoolProp) -> void:
	p.used = true
	var v := p.visual
	v.create_tween().tween_property(v, "rotation:y", v.rotation.y + TAU * 5.0, 2.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	game.fx.float_text(p.global_position + Vector3(0, 2.2, 0), "Dünya dönüyor!", Color("9fe8ff"), 50)
	_pop_stars(p.global_position + Vector3(0, 1.2, 0.6), 2)
	Sfx.play("powerup", 0.05, -4.0)


func _cocoa(p: SchoolProp) -> void:
	p.cooldown = 18.0
	var c := p.global_position
	game.spawn_pickup("cocoa", clamp_to_yard(c + Vector3(-0.2, 0, 1.4), 0.6), Vector3(0, 4, 2.0))
	game.fx.float_text(c + Vector3(0, 2.6, 0.4), "Sıcak kakao!", Color("ffb38a"), 54)
	game.fx.sparkle(c + Vector3(0, 0.8, 0.5), Color("ffd6a0"), 10)
	Sfx.play("powerup", 0.05, -2.0)


func _hoop_score(p: SchoolProp) -> void:
	p.cooldown = 2.5
	var v := p.visual
	v.rotation_degrees.x = -25
	v.create_tween().tween_property(v, "rotation_degrees:x", 0.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	game.fx.float_text(p.global_position + Vector3(0, 1.8, 0.8), "SAYI! +2", Color("ffcf3f"), 64)
	game.fx.confetti(p.global_position + Vector3(0, 0.4, 0.6), 30)
	_pop_stars(p.global_position + Vector3(0, -1.0, 1.2), 2)
	game.score += 20
	Sfx.play("praise")


func _ring_bell(p: SchoolProp) -> void:
	p.cooldown = 20.0
	var v := p.visual
	var tw := v.create_tween()
	for k in 4:
		tw.tween_property(v, "rotation_degrees:z", 25.0 if k % 2 == 0 else -25.0, 0.1)
	tw.tween_property(v, "rotation_degrees:z", 0.0, 0.15)
	Sfx.play("bell")
	game.fx.float_text(p.global_position + Vector3(0, 2.4, 0), "DIRIIIN!", Color("fff3a0"), 60)
	_pop_stars(p.global_position + Vector3(0, 1.2, 0.6), 1)

# ================================================================== hikâye: Müdür Bey ve Ayşe Öğretmen

## Ayşe Öğretmen: tahtanın sağında, sınıfa dönük; elinde tebeşir. Donukken parmağı havada (kızıyor!)
func _build_teacher() -> void:
	var pos := Vector3(-2.9, 0, -14.2)
	teacher = IceStatue.new().setup(game, TEACHER_CFG, pos, Cutscene.yaw_to(pos, Vector3(-4.8, 0, -8.0)))
	dynamic_root.add_child(teacher)
	B.add(teacher.model.arm_r, B.cyl_mesh(0.02, 0.02, 0.13, 6), B.mat(Color("fbfbf4"), 0.9), Vector3(0, -0.53, -0.07), Vector3(90, 0, 0))
	teacher.model.raise = 1.0
	teacher.line_color = Color("bfffe8")
	teacher.thaw_lines = ["...söz alınmaz! Aaa, buzlar erimiş!", "Aferin çocuklar! Hepinize 100 puan!"]
	teacher.set_greeting(["Koridorda koşmak yok... ama kartopu serbest!"])
	teacher.rest_pose = {"raise": 0.0}


## Müdür Bey: holde, çay sehpasının yanında; ince belli bardaktan çay yudumlarken donmuş
func _build_principal() -> void:
	SchoolProps.tea_table(static_root, Vector3(6.25, 0, 6.0))
	B.solid_cyl(collider_root, 0.45, 1.0, Vector3(6.25, 0, 6.0))
	var pos := Vector3(5.0, 0, 6.6)
	principal = IceStatue.new().setup(game, PRINCIPAL_CFG, pos, Cutscene.yaw_to(pos, Vector3(2.4, 0, 10.6)))
	dynamic_root.add_child(principal)
	principal.model.sip = 1.0
	var glass := SchoolProps.tea_glass(principal.model.arm_r, Vector3(0, -0.56, -0.08), 1.1)
	principal.held = glass
	# Çayın buharı (donunca durur) ve buz kesmiş buhar kıvrımı (donukken görünür)
	var steam := CPUParticles3D.new()
	steam.amount = 10
	steam.lifetime = 1.4
	steam.local_coords = false
	steam.direction = Vector3.UP
	steam.spread = 12.0
	steam.gravity = Vector3(0, 0.35, 0)
	steam.initial_velocity_min = 0.15
	steam.initial_velocity_max = 0.3
	steam.scale_amount_min = 0.25
	steam.scale_amount_max = 0.45
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.albedo_color = Color(1, 1, 1, 0.45)
	q.material = sm
	steam.mesh = q
	steam.position = Vector3(0, 0.16, 0)
	glass.add_child(steam)
	var curl := Node3D.new()
	curl.position = Vector3(0, 0.16, 0)
	glass.add_child(curl)
	var ice := B.mat(Color("d8f4ff"), 0.1, {"alpha": 0.75, "emit": 0.5, "spec": 1.0})
	for i in 6:
		var a := i * 1.3
		B.add(curl, B.sphere_mesh(0.035 - i * 0.003, 8), ice, Vector3(cos(a) * 0.04, i * 0.045, sin(a) * 0.04), Vector3.ZERO, Vector3.ONE, false)
	principal.warm_fx = [steam]
	principal.cold_fx = [curl]
	principal.thaw_lines = ["Brrr! Çayım buz kesmiş!", "Aferin evladım! Okulumuzu kurtardın!"]
	principal.set_greeting(["Bir çay içer misin? Kakao mu? Peki peki!"])
	principal.rest_pose = {"sip": 0.35}
	principal.idle_sip = true


## Hikâye ("Biraz önce..."): hol ve 1-A donmadan önceki haline döner; on=false ile bugüne döner.
func story_past(on: bool) -> void:
	var r := room_by_id("1a")
	if on:
		for m in [_corridor_mat, _hall_mat]:
			(m as ShaderMaterial).set_shader_parameter("frost", 0.0)
		_room_look(r, false, 0.0)
		principal.unfreeze_quiet()
		teacher.unfreeze_quiet()
		teacher.model.raise = 0.0
		principal.model.sip = 0.35
		board_label.text = BOARD_CLASS
	else:
		_update_shared_frost(true)
		_room_look(r, not r.cleared, 0.0)
		principal.model.sip = 1.0
		if not boss_beaten:
			principal.freeze()
		if not r.cleared:
			teacher.model.raise = 1.0
			teacher.freeze()
		board_label.text = BOARD_PROF


## Hikâye: hol ve koridor buz tutar
func story_freeze_hall(dur: float) -> void:
	var target := 0.75 * (1.0 - float(cleared_count()) / FIGHT_ROOMS.size())
	for m in [_corridor_mat, _hall_mat]:
		var sm: ShaderMaterial = m
		create_tween().tween_method(func(v: float): sm.set_shader_parameter("frost", v), 0.0, target, dur)


## Hikâye: bir sınıf buz tutar (zemin, sarkıtlar, pencereler; ışıklar söner)
func story_freeze_room(id: String, dur: float) -> void:
	_room_look(room_by_id(id), true, dur)


## Odanın donmuş ya da erimiş görünümüne geçer (dur > 0 ise yumuşakça)
func _room_look(r: Dictionary, frozen: bool, dur: float) -> void:
	var m: ShaderMaterial = r.mat
	var fm: StandardMaterial3D = r.frost_mat
	var lm: StandardMaterial3D = r.lamp_mat
	var fn: Node3D = r.frost_node
	var frost := 1.0 if frozen else 0.0
	var emit := Color("6f9ccf") if frozen else Color("ffd27a")
	var energy := 0.25 if frozen else 2.4
	var albedo := Color("9fb6d6") if frozen else Color("fff1c4")
	var alpha := 0.9 if frozen else 0.0
	if dur <= 0.0:
		m.set_shader_parameter("frost", frost)
		fm.albedo_color.a = alpha
		fn.visible = frozen
		lm.emission = emit
		lm.emission_energy_multiplier = energy
		lm.albedo_color = albedo
		return
	fn.visible = true
	var from: float = m.get_shader_parameter("frost")
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(v: float): m.set_shader_parameter("frost", v), from, frost, dur).set_trans(Tween.TRANS_SINE)
	tw.tween_property(fm, "albedo_color:a", alpha, dur)
	tw.tween_property(lm, "emission", emit, dur * 0.6)
	tw.tween_property(lm, "emission_energy_multiplier", energy, dur * 0.6)
	tw.tween_property(lm, "albedo_color", albedo, dur * 0.6)
	tw.chain().tween_callback(func(): fn.visible = frozen)


# ================================================================== hikâye: spor salonu

## Spor salonuna ilk girişte: Profesör ısınma hareketleri yapıyor (sahne), sonra kapışma başlar
func _gym_story(r: Dictionary) -> void:
	await game.play_story("spor")
	if is_instance_valid(self) and active_room.is_empty() and game.replay == "":
		_start_fight(r)


## Profesör yenilince: dondurucu fikri, okulu geri verir (sahne), sonra büyük ödül
func _gym_end_story(r: Dictionary) -> void:
	await game.play_story("spor_son")
	if not is_instance_valid(self) or game.replay != "":
		return
	var c: Rect2 = r.rect
	story_give_back()
	_school_saved(Vector3(c.get_center().x, 0, c.get_center().y))


## Hikâye: Profesör okulu geri verir; spor salonu, koridor ve hol erir, Müdür Bey çözülür
func story_give_back() -> void:
	var g := room_by_id("spor")
	if not boss_beaten:
		_set_room_thawed(g, false)
	boss_beaten = true
	_update_shared_frost(false)
	principal.thaw()


## Spor salonunun ortası ve Profesör'ün kapışmaya başladığı yer
func gym_center() -> Vector3:
	var c: Rect2 = room_by_id("spor").rect
	return Vector3(c.get_center().x, 0, c.get_center().y)
