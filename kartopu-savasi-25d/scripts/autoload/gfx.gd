extends Node
## Görüntü ve performans ayarları.
## - Hazır kalite seviyeleri (Düşük / Orta / Yüksek), Otomatik mod ya da Özel (elle) ayar
## - FPS sınırı, 3D çözünürlük ölçeği, gölge, kenar yumuşatma, parlama, sis, yağan kar, efekt yoğunluğu
## - Otomatik modda FPS izlenir; telefon yetişemiyorsa kalite kendiliğinden bir kademe düşer
## - Performans göstergesi (FPS, kare süresi, çizim çağrısı, üçgen, bellek…) ekranın alt ortasında

signal changed

const LEVEL_NAMES := ["Düşük", "Orta", "Yüksek"]
const PRESETS := [
	{"fps": 30, "scale": 0.67, "shadows": 0, "aa": false, "glow": false, "fog": false, "snow": 1, "fx": 0, "details": false},
	{"fps": 60, "scale": 0.85, "shadows": 1, "aa": false, "glow": false, "fog": true, "snow": 1, "fx": 1, "details": true},
	{"fps": 60, "scale": 1.0, "shadows": 2, "aa": true, "glow": true, "fog": true, "snow": 2, "fx": 1, "details": true},
]
const FPS_OPTIONS := [30, 45, 60, 90, 120]
const SCALE_OPTIONS := [0.5, 0.67, 0.75, 0.85, 1.0]

## Şu an geçerli değerler (hazır seviyeden ya da özel ayardan)
var cur: Dictionary = PRESETS[2].duplicate()
## Otomatik modda o an kullanılan seviye
var auto_level := 2

var _overlay_layer: CanvasLayer
var _overlay: Control
var _win_frames := 0
var _win_time := 0.0
var _bad_windows := 0
var _cooldown := 4.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if GameState.gfx_auto_level >= 0:
		auto_level = clampi(GameState.gfx_auto_level, 0, 2)
	else:
		# İlk açılış: telefonda Orta'dan başla, yetişemezse otomatik düşer
		auto_level = 1 if OS.has_feature("mobile") else 2
	if GameState.args.has("gfx"):
		var g := String(GameState.args["gfx"])
		var i := ["dusuk", "orta", "yuksek"].find(g)
		if i >= 0:
			GameState.gfx_preset = g
	if GameState.args.has("perf"):
		GameState.perf_overlay = true
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 90
	add_child(_overlay_layer)
	_overlay = PerfOverlay.new()
	_overlay_layer.add_child(_overlay)
	get_tree().node_added.connect(_on_node_added)
	apply()


## Ayar adı: "oto", "dusuk", "orta", "yuksek", "ozel"
func preset() -> String:
	return GameState.gfx_preset


func preset_label() -> String:
	match preset():
		"oto":
			return "Otomatik (şu an %s)" % LEVEL_NAMES[auto_level]
		"dusuk":
			return "Düşük"
		"orta":
			return "Orta"
		"yuksek":
			return "Yüksek"
	return "Özel"


func set_preset(p: String) -> void:
	GameState.gfx_preset = p
	if p == "oto":
		_bad_windows = 0
		_cooldown = 4.0
	apply()
	GameState.save_data()


## Tek bir ayarı elle değiştirir; seviye "Özel" olur.
func set_value(key: String, value: Variant) -> void:
	var c := cur.duplicate()
	c[key] = value
	GameState.gfx_custom = c
	GameState.gfx_preset = "ozel"
	apply()
	GameState.save_data()


func set_overlay(on: bool) -> void:
	GameState.perf_overlay = on
	_overlay.visible = on
	GameState.save_data()


func _resolve() -> Dictionary:
	match preset():
		"dusuk":
			return PRESETS[0].duplicate()
		"orta":
			return PRESETS[1].duplicate()
		"yuksek":
			return PRESETS[2].duplicate()
		"ozel":
			var c: Dictionary = PRESETS[2].duplicate()
			c.merge(GameState.gfx_custom, true)
			return c
	return PRESETS[auto_level].duplicate()


## Ayarları motora ve sahnedeki ışık/ortam/kar düğümlerine uygular.
func apply() -> void:
	cur = _resolve()
	Engine.max_fps = int(cur.fps)
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = float(cur.scale)
	vp.msaa_3d = Viewport.MSAA_2X if cur.aa else Viewport.MSAA_DISABLED
	var sh := int(cur.shadows)
	if sh > 0:
		RenderingServer.directional_shadow_atlas_set_size(2048 if sh >= 2 else 1024, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(
			RenderingServer.SHADOW_QUALITY_SOFT_LOW if sh >= 2 else RenderingServer.SHADOW_QUALITY_HARD)
	for n in get_tree().get_nodes_in_group("gfx_sun"):
		_apply_sun(n)
	for n in get_tree().get_nodes_in_group("gfx_env"):
		_apply_env(n)
	for n in get_tree().get_nodes_in_group("gfx_snow"):
		_apply_snow(n)
	if _overlay:
		_overlay.visible = GameState.perf_overlay
	changed.emit()


## Efekt parçacık sayısı çarpanı (Fx kullanır)
func fx_mult() -> float:
	return 1.0 if int(cur.fx) >= 1 else 0.5


func details_on() -> bool:
	return bool(cur.details)


func _on_node_added(n: Node) -> void:
	# Yeni sahne kurulurken gruptaki düğümlere ayarları hemen uygula
	if n.is_in_group("gfx_sun"):
		_apply_sun.call_deferred(n)
	elif n.is_in_group("gfx_env"):
		_apply_env.call_deferred(n)
	elif n.is_in_group("gfx_snow"):
		_apply_snow.call_deferred(n)


func _apply_sun(n: Node) -> void:
	if is_instance_valid(n):
		(n as DirectionalLight3D).shadow_enabled = int(cur.shadows) > 0


func _apply_env(n: Node) -> void:
	if not is_instance_valid(n):
		return
	var env: Environment = (n as WorldEnvironment).environment
	if env.background_mode == Environment.BG_CLEAR_COLOR:
		return  # ikon sahnesi gibi özel ortamlar
	env.glow_enabled = bool(cur.glow)
	env.fog_enabled = bool(cur.fog)


func _apply_snow(n: Node) -> void:
	if not is_instance_valid(n):
		return
	var p := n as CPUParticles3D
	var base: int = p.get_meta("base_amount", p.amount)
	p.set_meta("base_amount", base)
	var s := int(cur.snow)
	p.visible = s > 0
	p.emitting = s > 0
	var want := maxi(int(base * (0.45 if s == 1 else 1.0)), 8)
	if p.amount != want:
		p.amount = want


# ------------------------------------------------------------------ otomatik ayar

func _process(delta: float) -> void:
	if preset() != "oto" or GameState.bot or get_tree().paused:
		_win_frames = 0
		_win_time = 0.0
		return
	if _cooldown > 0.0:
		_cooldown -= delta
		return
	_win_frames += 1
	_win_time += delta
	if _win_time < 3.0:
		return
	var avg := _win_frames / _win_time
	_win_frames = 0
	_win_time = 0.0
	var target := float(PRESETS[auto_level].fps)
	if avg < target * 0.8 and auto_level > 0:
		_bad_windows += 1
		# Art arda iki kötü ölçüm: bir kademe düşür (tek seferlik takılmalarda düşürme)
		if _bad_windows >= 2:
			_bad_windows = 0
			auto_level -= 1
			GameState.gfx_auto_level = auto_level
			GameState.save_data()
			apply()
			_cooldown = 3.0
			print("Otomatik kalite düşürüldü: ", LEVEL_NAMES[auto_level], " (ortalama FPS %.1f)" % avg)
	else:
		_bad_windows = 0


## Otomatik modu baştan başlatır (telefon değişti ya da yeniden denemek istenirse)
func reset_auto() -> void:
	auto_level = 1 if OS.has_feature("mobile") else 2
	GameState.gfx_auto_level = auto_level
	_bad_windows = 0
	_cooldown = 4.0
	apply()
	GameState.save_data()
