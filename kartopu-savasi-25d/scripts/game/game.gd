class_name Game
extends Node3D
## Oyun dünyası: haritayı, oyuncuyu, kamerayı, düşmanları ve arayüzü kurar ve yönetir.

signal game_over(score: int, wave: int, stars: int)
signal request_menu

var yard: SchoolYard
var player: Player
var cam_rig: CameraRig
var fx: Fx
var ui: CanvasLayer
var controls: TouchControls
var enemies: Array[Node3D] = []
var allies: Array[Node3D] = []
var sun: DirectionalLight3D
var env: Environment

var _snowfall: CPUParticles3D


func _ready() -> void:
	_build_environment()
	yard = SchoolYard.new()
	add_child(yard)
	fx = Fx.new()
	add_child(fx)
	player = Player.new()
	player.game = self
	add_child(player)
	player.global_position = Vector3(0, 0, 10)
	if GameState.args.has("ppos"):
		var pp := String(GameState.args["ppos"]).split("x")
		player.global_position = Vector3(float(pp[0]), 0, float(pp[1]))
	player.facing = Vector3(0, 0, 1)
	cam_rig = CameraRig.new()
	cam_rig.target = player
	add_child(cam_rig)
	cam_rig.zoom = float(GameState.args.get("zoom", "1.0"))
	cam_rig.snap()
	_build_snowfall()
	ui = CanvasLayer.new()
	add_child(ui)
	controls = TouchControls.new()
	controls.player = player
	ui.add_child(controls)


func _build_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color("5d9be0")
	psm.sky_horizon_color = Color("d9e8f7")
	psm.ground_bottom_color = Color("c8d6ea")
	psm.ground_horizon_color = Color("d9e8f7")
	psm.sky_curve = 0.12
	psm.sun_angle_max = 25.0
	sky.sky_material = psm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a3b8e0")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.tonemap_exposure = 0.92
	env.fog_enabled = true
	env.fog_light_color = Color("d4e3f5")
	env.fog_density = 0.006
	env.fog_sky_affect = 0.3
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("fff0d8")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.5
	sun.shadow_opacity = 0.75
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)


func _build_snowfall() -> void:
	var p := CPUParticles3D.new()
	p.amount = 260
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(26, 0.5, 22)
	p.direction = Vector3(0.25, -1, 0.1)
	p.spread = 12.0
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0.3, -0.4, 0)
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.6
	var q := QuadMesh.new()
	q.size = Vector2(0.35, 0.35)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 32
	gt.height = 32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = gt
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(1, 1, 1, 0.9)
	q.material = m
	p.mesh = q
	p.position = Vector3(0, 13, 0)
	cam_rig.add_child(p)
	_snowfall = p


func _process(_delta: float) -> void:
	if Inp.take_pressed("pause"):
		pass

# ------------------------------------------------------------------ servisler

## Kartopunu origin'den hedef noktaya kavisli bir yolla fırlatır.
func throw_ball(origin: Vector3, target: Vector3, speed_h: float, is_player: bool, opts := {}) -> Snowball:
	var d := target - origin
	var hd := Vector2(d.x, d.z).length()
	var t := maxf(hd / speed_h, 0.18)
	var vy := (d.y + 0.5 * Snowball.GRAVITY * t * t) / t
	var vel := Vector3(d.x / t, vy, d.z / t)
	var b := Snowball.new().setup(self, origin, vel, is_player, opts)
	add_child(b)
	return b


func shake(amount: float) -> void:
	cam_rig.add_trauma(amount)
