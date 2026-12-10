class_name PerfOverlay
extends Control
## Performans göstergesi: ekranın alt ortasında küçük, yarı saydam bir kutu.
## Dokunmaları engellemez (mouse_filter = IGNORE). Saniyede 4 kez güncellenir.

const W := 430.0
const H := 112.0
const HIST := 90

var _times := PackedFloat32Array()
var _acc := 0.0
var _lines: Array[String] = ["", "", "", ""]
var _fps := 0.0
var _min_fps := 0.0
var _worst_ms := 0.0
var _gpu := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -W * 0.5
	offset_right = W * 0.5
	offset_top = -H - 6
	offset_bottom = -6
	_times.resize(HIST)
	_gpu = RenderingServer.get_video_adapter_name()
	if _gpu.length() > 26:
		_gpu = _gpu.substr(0, 26) + "…"
	visible = GameState.perf_overlay


func _process(delta: float) -> void:
	if not visible:
		return
	# Gerçek kare süresi (duraklatmadan etkilenmez)
	var ms := delta * 1000.0
	_times.remove_at(0)
	_times.append(ms)
	_acc += delta
	if _acc < 0.25:
		queue_redraw()
		return
	_acc = 0.0
	_fps = Engine.get_frames_per_second()
	_worst_ms = 0.0
	var sum := 0.0
	var n := 0
	for i in range(HIST - 30, HIST):
		var t := _times[i]
		if t > 0.0:
			_worst_ms = maxf(_worst_ms, t)
			sum += t
			n += 1
	_min_fps = 1000.0 / _worst_ms if _worst_ms > 0.0 else 0.0
	var avg_ms := sum / n if n > 0 else 0.0
	var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var objs := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var cpu_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var phys_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var mem := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var vmem := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	var c: Dictionary = Gfx.cur
	_lines[0] = "FPS %d  (en düşük %d)  ·  kare %.1f ms  ·  sınır %d" % [_fps, _min_fps, avg_ms, int(c.fps)]
	_lines[1] = "Çizim %d  ·  Üçgen %s  ·  Nesne %d  ·  Düğüm %d" % [dc, _k(prims), objs, nodes]
	var mem_txt := ""
	if mem > 0.0:
		mem_txt += "Bellek %d MB  " % mem
	if vmem > 0.0:
		mem_txt += "Video %d MB  " % vmem
	_lines[2] = "%sİşlem %.1f ms  ·  Fizik %.1f ms" % [mem_txt, cpu_ms, phys_ms]
	_lines[3] = "Kalite: %s  ·  Çözünürlük %%%d  ·  %s" % [Gfx.preset_label(), int(round(float(c.scale) * 100.0)), _gpu]
	queue_redraw()


func _k(v: float) -> String:
	if v >= 1000000.0:
		return "%.1fM" % (v / 1000000.0)
	if v >= 1000.0:
		return "%dK" % int(v / 1000.0)
	return "%d" % v


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.04, 0.08, 0.18, 0.55), true)
	# FPS rengine göre küçük durum noktası: yeşil iyi, sarı orta, kırmızı kötü
	var target := float(Gfx.cur.fps)
	var col := Color("5fe08a")
	if _fps < target * 0.8:
		col = Color("ffd34d")
	if _fps < target * 0.55:
		col = Color("ff6b6b")
	draw_circle(Vector2(12, 14), 5, col)
	var f := UiKit.font()
	for i in _lines.size():
		draw_string(f, Vector2(22, 20 + i * 19), _lines[i], HORIZONTAL_ALIGNMENT_LEFT, size.x - 28, 15,
			Color(1, 1, 1, 0.92) if i == 0 else Color(0.85, 0.9, 1.0, 0.8))
	# Kare süresi grafiği (alt şerit): çizgi = hedef kare süresi
	var gx := 8.0
	var gy := size.y - 28.0
	var gw := size.x - 16.0
	var gh := 22.0
	var target_ms := 1000.0 / maxf(target, 1.0)
	var top_ms := maxf(target_ms * 2.5, 40.0)
	var bw := gw / HIST
	for i in HIST:
		var t := _times[i]
		if t <= 0.0:
			continue
		var hh := clampf(t / top_ms, 0.0, 1.0) * gh
		var bc := Color("5fe08a")
		if t > target_ms * 1.25:
			bc = Color("ffd34d")
		if t > target_ms * 1.8:
			bc = Color("ff6b6b")
		draw_rect(Rect2(gx + i * bw, gy + gh - hh, maxf(bw - 1.0, 1.0), hh), Color(bc, 0.85), true)
	var ly := gy + gh - (target_ms / top_ms) * gh
	draw_line(Vector2(gx, ly), Vector2(gx + gw, ly), Color(1, 1, 1, 0.45), 1.0)
