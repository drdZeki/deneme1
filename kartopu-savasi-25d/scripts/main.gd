extends Node
## Ana sahne: menü ile oyun arasında geçiş yapar.
## Test için: --scene=game|menu, --bot, --shots=1.5:/yol/a.png,4:/yol/b.png, --quit=8

var current: Node = null


func _ready() -> void:
	var args := GameState.args
	var scene := String(args.get("scene", "menu"))
	if scene == "menu":
		show_menu()
	elif scene == "icon":
		_swap(IconScene.new())
	else:
		start_game()
	if args.has("shots"):
		_take_shots(String(args["shots"]))
	if args.has("quit"):
		get_tree().create_timer(float(args["quit"])).timeout.connect(get_tree().quit)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Önce açık görüntü ayarları penceresini kapat
		var panels := get_tree().get_nodes_in_group("gfx_panel")
		if not panels.is_empty():
			(panels[0] as GfxPanel).close()
		elif current and current.has_method("on_back"):
			current.on_back()


func _swap(n: Node) -> void:
	if current:
		current.queue_free()
	current = n
	add_child(n)


func start_game() -> void:
	get_tree().paused = false
	Inp.reset()
	var g := Game.new()
	_swap(g)
	g.request_menu.connect(show_menu)
	g.request_restart.connect(start_game)


func show_menu() -> void:
	get_tree().paused = false
	Inp.reset()
	var m := MainMenu.new()
	_swap(m)
	m.play_pressed.connect(start_game)
	if GameState.args.has("page"):
		m.call_deferred("_show_" + String(GameState.args["page"]))


func _take_shots(spec: String) -> void:
	var list := []
	for part in spec.split(","):
		var kv := part.split(":", true, 1)
		list.append([float(kv[0]), kv[1]])
	var elapsed := 0.0
	for s in list:
		await get_tree().create_timer(s[0] - elapsed, true, false, false).timeout
		elapsed = s[0]
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(s[1])
		print("SHOT ", s[1])
		if current is Game:
			var g: Game = current
			print("  wave=%d state=%s enemies=%d score=%d hp=%d ammo=%d stars=%d kills=%d" % [g.wave, g.state, g.enemies.size(), g.score, g.player.hp, g.player.ammo, g.stars_run, g.kills])
		print("  draw_calls=%d objects=%d prims=%d nodes=%d" % [
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			get_tree().get_node_count()])
	if not GameState.args.has("quit"):
		get_tree().quit()
