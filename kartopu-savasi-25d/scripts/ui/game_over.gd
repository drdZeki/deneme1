class_name GameOverPanel
extends Control
## Oyun sonu ekranı: skor, teneffüs, toplanan yıldızlar, rekor, 1-3 yıldız değerlendirmesi.

signal again
signal to_menu

var score := 0
var wave := 1
var stars := 0
var best := false
var _rating := 1
var _t := 0.0
var _star_anim := [0.0, 0.0, 0.0]
var _stars_box: Control


func setup(s: int, w: int, st: int, is_best: bool) -> GameOverPanel:
	score = s
	wave = w
	stars = st
	best = is_best
	_rating = 1 if w < 3 else (2 if w < 6 else 3)
	return self


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.12, 0.3, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var p := UiKit.panel()
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var titles := ["Çok üşüdün!", "Brrr, dondun!", "Kartopu yağmuru!"]
	v.add_child(UiKit.label(titles.pick_random(), 64, Color("3a8dde"), Color.WHITE, 0))
	_stars_box = Control.new()
	_stars_box.custom_minimum_size = Vector2(420, 110)
	_stars_box.draw.connect(_draw_stars)
	v.add_child(_stars_box)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	g.add_theme_constant_override("v_separation", 0)
	var rows := [["Skor", str(score)], ["Teneffüs", str(wave)], ["Yıldız", "+%d" % stars], ["En iyi", str(GameState.best_score)]]
	for r in rows:
		var a := UiKit.label(r[0], 34, Color("5b6b8c"), Color.WHITE, 0)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var b := UiKit.label(r[1], 38, Color("1d2f55"), Color.WHITE, 0)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		g.add_child(a)
		g.add_child(b)
	var gc := CenterContainer.new()
	gc.add_child(g)
	v.add_child(gc)
	if best:
		var nb := UiKit.label("YENİ REKOR!", 44, Color("ffde3d"), Color("b33a1a"), 12)
		v.add_child(nb)
		var tw := nb.create_tween().set_loops()
		nb.pivot_offset = Vector2(200, 30)
		tw.tween_property(nb, "scale", Vector2(1.1, 1.1), 0.4)
		tw.tween_property(nb, "scale", Vector2.ONE, 0.4)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var b1 := UiKit.button("TEKRAR OYNA", Color("4cc37a"), 36, 300)
	b1.pressed.connect(func(): again.emit())
	var b2 := UiKit.button("ANA MENÜ", Color("3a8dde"), 36, 260)
	b2.pressed.connect(func(): to_menu.emit())
	h.add_child(b1)
	h.add_child(b2)
	v.add_child(h)
	UiKit.pop(p)


func _process(delta: float) -> void:
	_t += delta
	for i in 3:
		var start := 0.4 + i * 0.3
		if _t > start and i < _rating:
			_star_anim[i] = minf(_star_anim[i] + delta * 4.0, 1.0)
	_stars_box.queue_redraw()


func _draw_stars() -> void:
	var c := _stars_box.size * 0.5
	for i in 3:
		var p := c + Vector2((i - 1) * 120, 12 if i != 1 else -4)
		var r := 44.0 if i == 1 else 36.0
		UiKit.draw_star(_stars_box, p, r, Color(0.75, 0.8, 0.9, 0.6), Color("9fb0cc"))
		var k: float = _star_anim[i]
		if k > 0.0:
			var s := 1.0 + sin(k * PI) * 0.4
			UiKit.draw_star(_stars_box, p, r * k * s, Color("ffcf3f"), Color("b37a00"))
