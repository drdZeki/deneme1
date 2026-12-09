class_name IconScene
extends Node3D
## Uygulama ikonu için sahne: kartopu tutan sevinçli karakter (test modunda render edilir).
## Kullanım: --scene=icon --shots=1:/yol/icon.png  (pencere 512x512)

var kid: KidModel


func _ready() -> void:
	var transparent := GameState.args.has("fg")
	World.build_environment(self)
	if transparent:
		get_viewport().transparent_bg = true
		for c in get_children():
			if c is WorldEnvironment:
				var env: Environment = (c as WorldEnvironment).environment
				env.background_mode = Environment.BG_CLEAR_COLOR
				env.fog_enabled = false
				env.glow_enabled = false
	else:
		var ground := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(30, 30)
		ground.mesh = pm
		ground.material_override = B.shader_mat("res://shaders/snow_ground.gdshader")
		add_child(ground)
		for i in 7:
			var a := i * TAU / 7.0 + 0.4
			B.snow_lump(self, Vector3(cos(a) * 2.4, 0, sin(a) * 2.4 - 1.5), randf_range(0.4, 0.7), 0.45)
	var cfg := GameState.player_cfg()
	kid = KidModel.new().configure(cfg)
	kid.rotation.y = PI + 0.25
	add_child(kid)
	kid.shadow.visible = not transparent
	var cam := Camera3D.new()
	cam.fov = 30
	add_child(cam)
	cam.position = Vector3(0.75, 2.05, 3.75)
	cam.look_at(Vector3(0.0, 1.27, 0), Vector3.UP)
	await get_tree().process_frame
	kid.charge = 1.0
	kid.show_ball = true
