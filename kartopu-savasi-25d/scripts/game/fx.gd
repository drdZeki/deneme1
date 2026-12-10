class_name Fx
extends Node3D
## Görsel efektler: kar sıçramaları, pufçuklar, uçuşan yazılar, ayak izleri,
## nefes buharı, konfeti, dağılan kardan adam parçaları.

const MAX_PRINTS := 70

var _soft_mat: StandardMaterial3D
var _soft_mesh: QuadMesh
var _chunk_mesh: SphereMesh
var _confetti_mesh: QuadMesh
var _shrink: Curve
var _grow_fade: Curve
var _font: Font
var _prints: Array[MeshInstance3D] = []
var _print_i := 0
var _print_side := 1.0
var _debris: Array[Dictionary] = []
var _splats: Array[Dictionary] = []
var _splat_mesh: SphereMesh
var _splat_mat: StandardMaterial3D


func _ready() -> void:
	_font = load("res://assets/fonts/Baloo2-800.ttf")
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.85))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	_soft_mat = StandardMaterial3D.new()
	_soft_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_soft_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_soft_mat.albedo_texture = gt
	_soft_mat.vertex_color_use_as_albedo = true
	_soft_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_soft_mesh = QuadMesh.new()
	_soft_mesh.size = Vector2(0.5, 0.5)
	_soft_mesh.material = _soft_mat

	_chunk_mesh = SphereMesh.new()
	_chunk_mesh.radius = 0.08
	_chunk_mesh.height = 0.16
	_chunk_mesh.radial_segments = 8
	_chunk_mesh.rings = 4
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color("f7fbff")
	cm.vertex_color_use_as_albedo = true
	cm.roughness = 0.8
	cm.rim_enabled = true
	cm.rim = 0.4
	_chunk_mesh.material = cm

	_confetti_mesh = QuadMesh.new()
	_confetti_mesh.size = Vector2(0.14, 0.09)
	var conf_mat := StandardMaterial3D.new()
	conf_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	conf_mat.vertex_color_use_as_albedo = true
	conf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	conf_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_confetti_mesh.material = conf_mat

	_shrink = Curve.new()
	_shrink.add_point(Vector2(0, 1))
	_shrink.add_point(Vector2(1, 0))
	_grow_fade = Curve.new()
	_grow_fade.add_point(Vector2(0, 0.4))
	_grow_fade.add_point(Vector2(1, 1.3))

	_splat_mesh = SphereMesh.new()
	_splat_mesh.radius = 0.3
	_splat_mesh.height = 0.6
	_splat_mesh.radial_segments = 10
	_splat_mesh.rings = 5
	_splat_mat = B.mat(Color("fbfdff"), 0.9)

	# Ayak izi havuzu
	var pm := B.shader_mat("res://shaders/blob_shadow.gdshader", {"tint": Color("8fa6cf"), "strength": 0.55})
	var q := QuadMesh.new()
	q.size = Vector2(0.2, 0.3)
	for i in MAX_PRINTS:
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = pm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_prints.append(mi)


func _process(delta: float) -> void:
	# Fırlayan parçalar (basit fizik)
	for i in range(_debris.size() - 1, -1, -1):
		var d: Dictionary = _debris[i]
		var n: Node3D = d.node
		d.life -= delta
		d.vel.y -= 16.0 * delta
		n.position += d.vel * delta
		n.rotation += d.spin * delta
		if n.position.y < d.floor:
			n.position.y = d.floor
			d.vel.y = -d.vel.y * 0.35
			d.vel.x *= 0.6
			d.vel.z *= 0.6
			d.spin *= 0.5
		if d.life < 0.5:
			n.scale = d.base_scale * maxf(d.life / 0.5, 0.01)
		if d.life <= 0.0:
			n.queue_free()
			_debris.remove_at(i)
	# Yerdeki kar lekeleri yavaşça erir
	for i in range(_splats.size() - 1, -1, -1):
		var s: Dictionary = _splats[i]
		s.life -= delta
		var n2: Node3D = s.node
		if s.life < 1.0:
			n2.scale = s.base_scale * maxf(s.life, 0.01)
		if s.life <= 0.0:
			n2.queue_free()
			_splats.remove_at(i)

## Harita değişince eski haritanın efektlerini sil (ayak izi havuzu kalır)
func clear() -> void:
	for c in get_children():
		if c is MeshInstance3D and _prints.has(c as MeshInstance3D):
			continue
		c.queue_free()
	for mi in _prints:
		mi.visible = false
	_debris.clear()
	_splats.clear()

# ------------------------------------------------------------------ temel

func _burst(pos: Vector3, amount: int, mesh: Mesh, life: float, vmin: float, vmax: float,
		grav: float, smin: float, smax: float, color: Color, spread := 180.0,
		dir := Vector3.UP, damping := 0.0, curve: Curve = null) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = maxi(int(amount * Gfx.fx_mult()), 1)
	p.lifetime = life
	p.mesh = mesh
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.gravity = Vector3(0, -grav, 0)
	p.scale_amount_min = smin
	p.scale_amount_max = smax
	p.scale_amount_curve = curve if curve != null else _shrink
	p.color = color
	p.damping_min = damping
	p.damping_max = damping
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.08
	p.position = pos
	p.local_coords = false
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p

# ------------------------------------------------------------------ efektler

## Kartopu çarpınca kar sıçraması
func splash(pos: Vector3, size := 1.0, on_ground := false) -> void:
	_burst(pos, int(10 * size), _chunk_mesh, 0.55, 2.0, 4.5 * sqrt(size), 14.0, 0.5 * size, 1.2 * size, Color.WHITE, 70.0)
	_burst(pos, int(5 * size), _soft_mesh, 0.5, 0.6, 1.6, 0.0, 0.8 * size, 1.6 * size, Color(1, 1, 1, 0.8), 180.0, Vector3.UP, 2.0, _grow_fade)
	if on_ground or pos.y < 0.4:
		var s := MeshInstance3D.new()
		s.mesh = _splat_mesh
		s.material_override = _splat_mat
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bs := Vector3(size * randf_range(0.9, 1.2), 0.12, size * randf_range(0.9, 1.2))
		s.scale = bs
		s.position = Vector3(pos.x, 0.0, pos.z)
		add_child(s)
		_splats.append({"node": s, "life": 3.5, "base_scale": bs})
		if _splats.size() > (40 if Gfx.details_on() else 16):
			var old: Dictionary = _splats.pop_front()
			old.node.queue_free()


func poof(pos: Vector3, color := Color.WHITE, size := 1.0) -> void:
	_burst(pos, int(12 * size), _soft_mesh, 0.7, 1.0, 3.0 * size, -0.5, 1.0 * size, 2.0 * size, Color(color, 0.9), 180.0, Vector3.UP, 3.0, _grow_fade)
	_burst(pos, int(8 * size), _chunk_mesh, 0.6, 2.0, 5.0, 12.0, 0.6, 1.3, color, 90.0)


func snow_spray(pos: Vector3, back_dir: Vector3) -> void:
	_burst(pos + Vector3(0, 0.15, 0), 4, _chunk_mesh, 0.4, 1.5, 3.5, 10.0, 0.4, 0.9, Color.WHITE, 35.0, (back_dir + Vector3.UP * 0.8).normalized())


func sparkle(pos: Vector3, color := Color.WHITE, n := 6) -> void:
	_burst(pos, n, _soft_mesh, 0.5, 1.0, 2.5, -1.0, 0.25, 0.5, Color(color, 1.0), 180.0)


func breath(pos: Vector3, dir: Vector3) -> void:
	if not Gfx.details_on():
		return
	var p := _burst(pos, 3, _soft_mesh, 0.8, 0.5, 0.9, -0.4, 0.2, 0.4, Color(1, 1, 1, 0.3), 20.0, (dir + Vector3.UP * 0.3).normalized(), 0.5, _grow_fade)
	p.explosiveness = 0.6


func confetti(pos: Vector3, amount := 60) -> void:
	var p := _burst(pos, amount, _confetti_mesh, 2.2, 4.0, 9.0, 6.0, 0.8, 1.5, Color.WHITE, 50.0, Vector3.UP, 1.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	g.colors = PackedColorArray([Color("e84a4a"), Color("ffc93c"), Color("4cc37a"), Color("3a8dde"), Color("b06ae0"), Color("ff6fae")])
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	p.color_initial_ramp = g
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(0.8, 1))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c


func footprint(pos: Vector3, facing: Vector3) -> void:
	if not Gfx.details_on():
		return
	var mi := _prints[_print_i]
	_print_i = (_print_i + 1) % MAX_PRINTS
	_print_side = -_print_side
	var side := Vector3(-facing.z, 0, facing.x) * 0.13 * _print_side
	mi.position = pos + side + Vector3(0, 0.025, 0)
	mi.rotation = Vector3(-PI * 0.5, atan2(-facing.x, -facing.z), 0)
	mi.visible = true


## Uçan parça (kardan adamın başı, havuç burun vs.)
func debris(node: Node3D, pos: Vector3, vel: Vector3, life := 2.2, floor_y := 0.1) -> void:
	add_child(node)
	node.position = pos
	_debris.append({"node": node, "vel": vel, "life": life, "spin": Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8)), "floor": floor_y, "base_scale": node.scale})


func float_text(pos: Vector3, text: String, color := Color.WHITE, size := 56, dur := 1.0) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = _font
	l.font_size = size
	l.pixel_size = 0.0065
	l.modulate = color
	l.outline_size = 16
	l.outline_modulate = Color(0.12, 0.16, 0.3, 1)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9
	l.position = pos
	l.scale = Vector3.ONE * 0.3
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * 1.15, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector3.ONE, 0.08)
	tw.parallel().tween_property(l, "position:y", pos.y + 1.1, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


## Topçunun dev kartopunun düşeceği yeri gösteren kırmızı halka
func target_ring(pos: Vector3, dur: float, r: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(pos.x, 0.06, pos.z)
	add_child(n)
	var red := Color("ff3b3b")
	var ring := B.add(n, B.torus_mesh(r * 0.88, r, 36, 4), B.mat(red, 0.5, {"unshaded": true, "alpha": 0.9}), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.04, 1), false)
	var fill := B.add(n, B.cyl_mesh(r * 0.88, r * 0.88, 0.02, 36), B.mat(red, 0.5, {"unshaded": true, "alpha": 0.35}), Vector3.ZERO, Vector3.ZERO, Vector3(0.05, 1, 0.05), false)
	var cross := B.label3d(n, "!", Vector3(0, 0.05, 0), 140, Color("ffffff"), red)
	cross.rotation_degrees.x = -90
	cross.no_depth_test = true
	var tw := n.create_tween()
	tw.tween_property(fill, "scale", Vector3.ONE, dur)
	tw.parallel().tween_property(ring, "scale", Vector3(1.08, 0.04, 1.08), dur * 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(n.queue_free)
