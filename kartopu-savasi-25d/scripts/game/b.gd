class_name B
extends RefCounted
## Prosedürel geometri yardımcıları. Oyundaki tüm görseller bu fonksiyonlarla
## kodla üretilir; hazır model ya da doku dosyası kullanılmaz.

const LAYER_WORLD := 1

static var _mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _shader_cache: Dictionary = {}
static var _vc_mats: Dictionary = {}
static var _vc_meshes: Dictionary = {}

# ------------------------------------------------------------------ malzemeler

## Düz renkli malzeme. opts: emit (float), unshaded (bool), alpha (float),
## rim (float), metal (float), cull_off (bool), no_shadow (bool)
static func mat(color: Color, rough: float = 0.85, opts: Dictionary = {}) -> StandardMaterial3D:
	var key := "%s|%.2f|%s" % [color.to_html(), rough, str(opts)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = opts.get("metal", 0.0)
	m.metallic_specular = opts.get("spec", 0.35)
	if opts.get("unshaded", false):
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if opts.has("emit"):
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = opts["emit"]
	if opts.has("alpha"):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = opts["alpha"]
	if opts.has("rim"):
		m.rim_enabled = true
		m.rim = opts["rim"]
		m.rim_tint = 0.3
	if opts.get("cull_off", false):
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_cache[key] = m
	return m


static func shader_mat(path: String, params: Dictionary = {}) -> ShaderMaterial:
	if not _shader_cache.has(path):
		_shader_cache[path] = load(path)
	var m := ShaderMaterial.new()
	m.shader = _shader_cache[path]
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

# ------------------------------------------------------------------ meshler

static func sphere_mesh(r: float, seg: int = 16, hemi: bool = false, rings: int = -1) -> SphereMesh:
	var key := "s%.3f_%d_%s_%d" % [r, seg, hemi, rings]
	if not _mesh_cache.has(key):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * (1.0 if hemi else 2.0)
		m.radial_segments = seg
		m.rings = rings if rings > 0 else maxi(4, seg / 2)
		m.is_hemisphere = hemi
		_mesh_cache[key] = m
	return _mesh_cache[key]


static func box_mesh(size: Vector3) -> BoxMesh:
	var key := "b%s" % size
	if not _mesh_cache.has(key):
		var m := BoxMesh.new()
		m.size = size
		_mesh_cache[key] = m
	return _mesh_cache[key]


static func cyl_mesh(rt: float, rb: float, h: float, seg: int = 14) -> CylinderMesh:
	var key := "c%.3f_%.3f_%.3f_%d" % [rt, rb, h, seg]
	if not _mesh_cache.has(key):
		var m := CylinderMesh.new()
		m.top_radius = rt
		m.bottom_radius = rb
		m.height = h
		m.radial_segments = seg
		m.rings = 1
		_mesh_cache[key] = m
	return _mesh_cache[key]


static func capsule_mesh(r: float, h: float, seg: int = 14, rings: int = 6) -> CapsuleMesh:
	var key := "k%.3f_%.3f_%d_%d" % [r, h, seg, rings]
	if not _mesh_cache.has(key):
		var m := CapsuleMesh.new()
		m.radius = r
		m.height = maxf(h, r * 2.0)
		m.radial_segments = seg
		m.rings = rings
		_mesh_cache[key] = m
	return _mesh_cache[key]


static func torus_mesh(inner: float, outer: float, rings: int = 20, seg: int = 10) -> TorusMesh:
	var key := "t%.3f_%.3f_%d_%d" % [inner, outer, rings, seg]
	if not _mesh_cache.has(key):
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = rings
		m.ring_segments = seg
		_mesh_cache[key] = m
	return _mesh_cache[key]


static func prism_mesh(size: Vector3) -> PrismMesh:
	var key := "p%s" % size
	if not _mesh_cache.has(key):
		var m := PrismMesh.new()
		m.size = size
		_mesh_cache[key] = m
	return _mesh_cache[key]

# ------------------------------------------------------------------ yerleştirme

static func add(parent: Node, mesh: Mesh, material: Material, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func box(parent: Node, size: Vector3, pos: Vector3, color: Color, rot_deg := Vector3.ZERO, rough := 0.85) -> MeshInstance3D:
	return add(parent, box_mesh(size), mat(color, rough), pos, rot_deg)


static func sphere(parent: Node, r: float, pos: Vector3, color: Color, scl := Vector3.ONE, seg := 16) -> MeshInstance3D:
	return add(parent, sphere_mesh(r, seg), mat(color), pos, Vector3.ZERO, scl)


static func cyl(parent: Node, rt: float, rb: float, h: float, pos: Vector3, color: Color, rot_deg := Vector3.ZERO, seg := 14) -> MeshInstance3D:
	return add(parent, cyl_mesh(rt, rb, h, seg), mat(color), pos, rot_deg)


## İki nokta arasına silindir (çubuk) yerleştirir.
static func rod(parent: Node, a: Vector3, b: Vector3, r: float, color: Color, seg := 8) -> MeshInstance3D:
	var mid := (a + b) * 0.5
	var d := b - a
	var mi := add(parent, cyl_mesh(r, r, d.length(), seg), mat(color), mid)
	mi.basis = _basis_y_to(d.normalized())
	return mi


static func _basis_y_to(dir: Vector3) -> Basis:
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.999:
		return Basis.IDENTITY if dir.y > 0 else Basis(Vector3.RIGHT, PI)
	var axis := up.cross(dir).normalized()
	return Basis(axis, up.angle_to(dir))


## Kar yığını: yere oturan basık yarım küre (alt yarısı zeminin altında kalacağı için çizilmez).
static func snow_lump(parent: Node, pos: Vector3, r: float, flat := 0.45, color := Color("f4f8ff")) -> MeshInstance3D:
	return add(parent, sphere_mesh(r, 14, true, 4), mat(color, 0.95), pos, Vector3.ZERO, Vector3(1.0, flat, 1.0))


## Kürenmiş kar seti: iki nokta arasında yatan basık kapsül.
static func snow_bank(parent: Node, a: Vector3, b: Vector3, r: float, flat := 0.5, color := Color("f4f8ff")) -> MeshInstance3D:
	var d := b - a
	d.y = 0
	var length := d.length()
	var dir := d / length
	var side := Vector3(-dir.z, 0, dir.x)
	var mi := add(parent, capsule_mesh(r, length + 2.0 * r, 10, 2), mat(color, 0.95), (a + b) * 0.5)
	mi.basis = Basis(side, dir, Vector3.UP * flat)
	return mi


## Bir çizgi boyunca düzensiz kar seti dizisi.
static func snow_bank_line(parent: Node, a: Vector3, b: Vector3, rng: RandomNumberGenerator, rmin := 0.4, rmax := 0.6, flat := 0.5) -> void:
	var d := b - a
	var total := d.length()
	var dir := d / total
	var side := Vector3(-dir.z, 0, dir.x)
	var t := 0.0
	while t < total:
		var seg := rng.randf_range(2.0, 4.0)
		var e := minf(t + seg, total)
		var j1 := side * rng.randf_range(-0.15, 0.15)
		var j2 := side * rng.randf_range(-0.15, 0.15)
		snow_bank(parent, a + dir * t + j1, a + dir * e + j2, rng.randf_range(rmin, rmax), flat * rng.randf_range(0.8, 1.1))
		# Üstte düzensiz tümsekler (kütük görüntüsünü kırar)
		var bumps := int((e - t) / 1.4)
		for k in bumps:
			var bp := a + dir * rng.randf_range(t, e) + side * rng.randf_range(-0.2, 0.2)
			snow_lump(parent, bp + Vector3(0, rmin * flat * 0.6, 0), rng.randf_range(rmin * 0.6, rmax * 0.8), 0.4)
		t = e - rng.randf_range(0.3, 0.8)
		if e >= total:
			break


static func label3d(parent: Node, text: String, pos: Vector3, size := 64, color := Color.WHITE,
		outline := Color(0, 0, 0, 0), billboard := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = color
	l.outline_size = 12 if outline.a > 0.0 else 0
	l.outline_modulate = outline
	l.font = load("res://assets/fonts/Baloo2-800.ttf")
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.double_sided = false
	parent.add_child(l)
	return l

# ------------------------------------------------------------------ çarpışma

static func solid_box(parent: Node, size: Vector3, pos: Vector3, rot_y_deg := 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = LAYER_WORLD
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	sb.position = pos
	sb.rotation_degrees.y = rot_y_deg
	parent.add_child(sb)
	return sb


static func solid_cyl(parent: Node, radius: float, height: float, pos: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = LAYER_WORLD
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = height
	cs.shape = sh
	sb.add_child(cs)
	sb.position = pos + Vector3(0, height * 0.5, 0)
	parent.add_child(sb)
	return sb

# ------------------------------------------------------------------ gölge

static var _blob_mat: ShaderMaterial

static func blob_shadow(parent: Node, size: float, strength := 0.45) -> MeshInstance3D:
	if _blob_mat == null:
		_blob_mat = shader_mat("res://shaders/blob_shadow.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _blob_mat
	mi.rotation_degrees.x = -90
	mi.position.y = 0.03
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if strength != 0.45:
		var m := _blob_mat.duplicate() as ShaderMaterial
		m.set_shader_parameter("strength", strength)
		mi.material_override = m
	parent.add_child(mi)
	return mi

# ------------------------------------------------------------------ birleştirme

## Statik meshleri malzemeye göre birleştirerek çizim çağrısı sayısını azaltır
## (mobil performans için önemli).
## Statik meshleri malzemeye ve 22 m'lik bölgelere göre birleştirir: az çizim çağrısı,
## ama kameranın görmediği bölgeler yine de kırpılabilir (telefonda üçgen sayısı düşer).
static func batch(root: Node3D, cell := 22.0) -> void:
	# Sadece rengi farklı olan opak düz malzemeler tek malzemede birleşir: renk köşe
	# rengine (vertex color) yazılır. Böylece yüzlerce renkli eşya birkaç çizim çağrısına iner.
	var groups: Dictionary = {}
	var inv := root.global_transform.affine_inverse()
	var list: Array[MeshInstance3D] = []
	_collect(root, list)
	for mi in list:
		var m: Material = mi.material_override
		var mesh: Mesh = mi.mesh
		var vc := _vc_base(m)
		if vc != null:
			mesh = _vc_mesh(mi.mesh, (m as StandardMaterial3D).albedo_color)
			m = vc
		var gp := mi.global_position
		var key := [m, mi.cast_shadow, floori(gp.x / cell), floori(gp.z / cell)]
		if not groups.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[key] = st
		var xf := inv * mi.global_transform
		(groups[key] as SurfaceTool).append_from(mesh, 0, xf)
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	for key in groups:
		var st: SurfaceTool = groups[key]
		var out := MeshInstance3D.new()
		out.mesh = st.commit()
		out.material_override = key[0]
		out.cast_shadow = key[1]
		root.add_child(out)


## Renk dışında aynı olan malzemeler için ortak "köşe rengi" malzemesi (uygun değilse null)
static func _vc_base(m: Material) -> StandardMaterial3D:
	var sm := m as StandardMaterial3D
	if sm == null or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.emission_enabled \
			or sm.albedo_texture != null or sm.vertex_color_use_as_albedo or sm.albedo_color.a < 1.0:
		return null
	# Pürüzlülük ve metaliklik kabaca gruplanır: gözle fark edilmez, çizim çağrısı azalır
	var rough := snappedf(sm.roughness, 0.3)
	var metal := snappedf(sm.metallic, 0.5)
	var key := "%.2f|%.2f|%d|%s|%.2f|%d" % [rough, metal, sm.shading_mode, sm.rim_enabled, sm.rim, sm.cull_mode]
	if not _vc_mats.has(key):
		var v := sm.duplicate() as StandardMaterial3D
		v.roughness = clampf(rough, 0.05, 1.0)
		v.metallic = metal
		v.albedo_color = Color.WHITE
		v.vertex_color_use_as_albedo = true
		v.vertex_color_is_srgb = true
		_vc_mats[key] = v
	return _vc_mats[key]


static func _vc_mesh(mesh: Mesh, col: Color) -> Mesh:
	var key := "%d|%s" % [mesh.get_instance_id(), col.to_html()]
	if _vc_meshes.has(key):
		return _vc_meshes[key]
	var arr := mesh.surface_get_arrays(0)
	var n := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var cols := PackedColorArray()
	cols.resize(n)
	cols.fill(col)
	arr[Mesh.ARRAY_COLOR] = cols
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_vc_meshes[key] = am
	return am


static func _collect(n: Node, list: Array[MeshInstance3D]) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and not c.has_meta("nobatch") and (c as MeshInstance3D).mesh is PrimitiveMesh:
			list.append(c)
		_collect(c, list)
