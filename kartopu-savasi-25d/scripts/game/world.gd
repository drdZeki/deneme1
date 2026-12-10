class_name World
extends RefCounted
## Oyun ve menü sahnelerinin ortak ışığı, gökyüzü ve kar yağışı.


static func build_environment(parent: Node) -> DirectionalLight3D:
	var env := Environment.new()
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
	we.add_to_group("gfx_env")
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("fff0d8")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.5
	sun.shadow_opacity = 0.75
	# Telefonlar için tek gölge geçişi: kamera ~17 m uzakta, görünen alan ~35 m
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42.0
	sun.add_to_group("gfx_sun")
	parent.add_child(sun)
	return sun


static func build_snowfall(parent: Node, amount := 260) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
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
	p.add_to_group("gfx_snow")
	parent.add_child(p)
	return p
