class_name Pickup
extends Node3D
## Toplanabilir eşyalar: altın yıldız, sıcak kakao (can) ve baloncuk içindeki
## güçlendirmeler (üçlü atış, dev kartopu, buz topu, hızlı bot, kalkan, kardan dost).

const INFO := {
	"star": {"name": "", "color": Color("ffcf3f")},
	"cocoa": {"name": "SICAK KAKAO", "color": Color("b5653a")},
	"triple": {"name": "ÜÇLÜ ATIŞ", "color": Color("ff8a3d")},
	"giant": {"name": "DEV KARTOPU", "color": Color("3a8dde")},
	"ice": {"name": "BUZ TOPU", "color": Color("38c8f0")},
	"speed": {"name": "HIZLI BOT", "color": Color("4cc37a")},
	"shield": {"name": "KALKAN", "color": Color("b06ae0")},
	"ally": {"name": "KARDAN DOST", "color": Color("2fc4a4")},
}
const POWERUPS := ["triple", "giant", "ice", "speed", "shield", "ally"]

static var _star_mesh: ArrayMesh

var game: Game
var kind := "star"
var life := 14.0
var vel := Vector3.ZERO
var _t := 0.0
var _visual: Node3D
var _collected := false


func setup(g: Game, k: String, pos: Vector3, pop := Vector3.ZERO) -> Pickup:
	game = g
	kind = k
	position = pos
	vel = pop
	if k != "star":
		life = 16.0
	return self


static func star_mesh() -> ArrayMesh:
	if _star_mesh != null:
		return _star_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	for i in 10:
		var a := -PI * 0.5 + i * TAU / 10.0
		var r := 0.28 if i % 2 == 0 else 0.12
		pts.append(Vector3(cos(a) * r, -sin(a) * r, 0))
	for face in [1.0, -1.0]:
		var c := Vector3(0, 0, 0.08 * face)
		for i in 10:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[(i + 1) % 10]
			if face > 0:
				st.add_vertex(c)
				st.add_vertex(b)
				st.add_vertex(a)
			else:
				st.add_vertex(c)
				st.add_vertex(a)
				st.add_vertex(b)
	st.generate_normals()
	_star_mesh = st.commit()
	return _star_mesh


func _ready() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var col: Color = INFO[kind].color
	match kind:
		"star":
			var s := B.add(_visual, star_mesh(), B.mat(col, 0.3, {"metal": 0.5, "emit": 0.5, "rim": 0.5}), Vector3(0, 0.6, 0))
			s.scale = Vector3.ONE * 1.2
			B.blob_shadow(self, 0.6, 0.35)
		"cocoa":
			_bubble(col)
			B.cyl(_visual, 0.2, 0.17, 0.32, Vector3(0, 0.75, 0), Color("e84a4a"))
			B.cyl(_visual, 0.205, 0.205, 0.07, Vector3(0, 0.8, 0), Color.WHITE)
			B.cyl(_visual, 0.18, 0.18, 0.02, Vector3(0, 0.91, 0), Color("6b3a1f"))
			B.add(_visual, B.torus_mesh(0.06, 0.1, 12, 6), B.mat(Color("e84a4a")), Vector3(0.21, 0.76, 0), Vector3(90, 0, 0))
			for i in 3:
				B.box(_visual, Vector3(0.07, 0.06, 0.07), Vector3(-0.07 + i * 0.07, 0.94, (i % 2) * 0.05 - 0.02), Color("fff6f0"), Vector3(0, i * 30, 0))
		"triple":
			_bubble(col)
			for i in 3:
				var a := i * TAU / 3.0 + 0.5
				B.add(_visual, B.sphere_mesh(0.12, 12), B.mat(Color("f7fbff"), 0.6, {"rim": 0.5}), Vector3(cos(a) * 0.15, 0.75 + sin(a) * 0.15, 0))
		"giant":
			_bubble(col)
			B.add(_visual, B.sphere_mesh(0.26, 16), B.mat(Color("f7fbff"), 0.6, {"rim": 0.5}), Vector3(0, 0.75, 0))
		"ice":
			_bubble(col)
			var cr := B.add(_visual, B.sphere_mesh(0.24, 4), B.mat(Color("9fe8ff"), 0.1, {"emit": 0.8, "spec": 1.0}), Vector3(0, 0.75, 0))
			cr.scale = Vector3(0.8, 1.3, 0.8)
		"speed":
			_bubble(col)
			B.add(_visual, B.capsule_mesh(0.09, 0.3), B.mat(col), Vector3(0, 0.8, 0))
			B.add(_visual, B.sphere_mesh(0.12, 10), B.mat(col), Vector3(0, 0.66, -0.07), Vector3.ZERO, Vector3(0.9, 0.6, 1.4))
			for side in [-1, 1]:
				B.box(_visual, Vector3(0.2, 0.1, 0.03), Vector3(0.14 * side, 0.9, 0.04), Color.WHITE, Vector3(0, 0, 25 * side))
		"shield":
			_bubble(col)
			B.add(_visual, B.cyl_mesh(0.22, 0.22, 0.06, 20), B.mat(col, 0.4, {"metal": 0.4}), Vector3(0, 0.75, 0), Vector3(90, 0, 0))
			B.add(_visual, B.torus_mesh(0.19, 0.23, 20, 6), B.mat(Color("ffcf3f"), 0.3, {"metal": 0.6}), Vector3(0, 0.75, 0.0), Vector3(90, 0, 0))
			B.add(_visual, star_mesh(), B.mat(Color("ffcf3f"), 0.3, {"emit": 0.4}), Vector3(0, 0.75, -0.05), Vector3.ZERO, Vector3.ONE * 0.5)
		"ally":
			_bubble(col)
			var sm := SnowmanModel.new().configure({"angry": false, "hat": "bere", "hat_color": Color("4cc37a"), "scarf_color": Color("ffc93c")})
			sm.scale = Vector3.ONE * 0.28
			sm.position.y = 0.42
			_visual.add_child(sm)
	if kind != "star":
		var l := B.label3d(self, INFO[kind].name, Vector3(0, 1.55, 0), 44, Color.WHITE, col.darkened(0.4), true)
		l.no_depth_test = true
		l.pixel_size = 0.008
		var glow := B.blob_shadow(self, 1.6, 0.5)
		var gm := glow.material_override.duplicate() as ShaderMaterial
		gm.set_shader_parameter("tint", col.lightened(0.3))
		glow.material_override = gm


func _bubble(col: Color) -> void:
	var b := B.add(_visual, B.sphere_mesh(0.45, 20), B.mat(col.lightened(0.5), 0.05, {"alpha": 0.22, "rim": 1.0, "spec": 1.0}), Vector3(0, 0.75, 0))
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	B.add(_visual, B.sphere_mesh(0.07, 8), B.mat(Color.WHITE, 0.5, {"unshaded": true, "alpha": 0.8}), Vector3(-0.2, 0.98, -0.3))


func _process(delta: float) -> void:
	if _collected:
		return
	_t += delta
	life -= delta
	# Fırlama (düşmandan düşerken)
	if vel.length() > 0.01:
		vel.y -= 18.0 * delta
		position += vel * delta
		if position.y <= 0.0:
			position.y = 0.0
			vel = Vector3(vel.x * 0.4, -vel.y * 0.35, vel.z * 0.4)
			if absf(vel.y) < 1.0:
				vel = Vector3.ZERO
	_visual.rotation.y += delta * (3.0 if kind == "star" else 1.4)
	_visual.position.y = sin(_t * 3.0) * 0.1
	if life < 3.0:
		visible = fmod(life, 0.25) > 0.1
	if life <= 0.0:
		queue_free()
		return
	var pl := game.player
	if not pl.alive:
		return
	var to := pl.global_position - global_position
	to.y = 0
	var d := to.length()
	if kind == "star" and d < 3.8 and _t > 0.35:
		position += to.normalized() * minf(d, (5.0 + 10.0 * (1.0 - d / 3.8)) * delta)
	if d < (0.9 if kind == "star" else 1.2) and _t > 0.3:
		_collected = true
		game.collect(kind, global_position)
		queue_free()
