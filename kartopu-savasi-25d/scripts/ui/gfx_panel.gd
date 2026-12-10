class_name GfxPanel
extends Control
## "Görüntü ve Performans" ayar penceresi. Ana menünün Ayarlar sayfasından ve oyundaki
## mola menüsünden açılır. Değişiklikler anında uygulanır (arkadaki sahnede hemen görülür).

signal closed

const C_ON := Color("ff8a3d")
const C_OFF := Color("3a8dde")
const C_ITEM := Color("6c7fd8")

var _preset_btns: Dictionary = {}
var _items: Array = []  # [Button, key]
var _info: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("gfx_panel")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.12, 0.3, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var p := UiKit.panel()
	var st: StyleBoxFlat = p.get_theme_stylebox("panel")
	st.content_margin_top = 20
	st.content_margin_bottom = 22
	st.content_margin_left = 30
	st.content_margin_right = 30
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(UiKit.label("GÖRÜNTÜ VE PERFORMANS", 32, Color("3a8dde"), Color.WHITE, 0))

	# Hazır kalite seviyeleri
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	for pair in [["oto", "Otomatik"], ["dusuk", "Düşük"], ["orta", "Orta"], ["yuksek", "Yüksek"]]:
		var b := _compact(UiKit.button(pair[1], C_OFF, 22, 160))
		var key: String = pair[0]
		b.pressed.connect(func(): _on_preset(key))
		h.add_child(b)
		_preset_btns[key] = b
	_info = UiKit.label("", 17, Color("1d2f55"), Color.WHITE, 0)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(680, 0)
	v.add_child(_info)

	# Tek tek ayarlar (dokundukça sıradaki seçeneğe geçer)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for key in ["fps", "scale", "shadows", "aa", "glow", "fog", "snow", "fx", "details", "overlay"]:
		var b := _compact(UiKit.button("", C_ITEM, 20, 340))
		var k: String = key
		b.pressed.connect(func(): _cycle(k))
		g.add_child(b)
		_items.append([b, key])

	var ok := _compact(UiKit.button("TAMAM", Color("4cc37a"), 26, 240))
	ok.pressed.connect(close)
	var oc := CenterContainer.new()
	oc.add_child(ok)
	v.add_child(oc)
	Gfx.changed.connect(_refresh)
	_refresh()
	UiKit.pop(p)


## Daha alçak buton (pencere telefon ekranına sığsın diye)
func _compact(b: Button) -> Button:
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
		sb.content_margin_top = 3
		sb.content_margin_bottom = 5
		b.add_theme_stylebox_override(st, sb)
	b.custom_minimum_size.y = 0
	return b


func close() -> void:
	closed.emit()
	queue_free()


func _on_preset(key: String) -> void:
	if key == "oto" and Gfx.preset() == "oto":
		Gfx.reset_auto()  # Otomatik zaten seçiliyse: yeniden ölçmeye baştan başla
	else:
		Gfx.set_preset(key)


func _cycle(key: String) -> void:
	var c: Dictionary = Gfx.cur
	match key:
		"fps":
			var i := Gfx.FPS_OPTIONS.find(int(c.fps))
			Gfx.set_value("fps", Gfx.FPS_OPTIONS[(i + 1) % Gfx.FPS_OPTIONS.size()])
		"scale":
			var best := 0
			for i in Gfx.SCALE_OPTIONS.size():
				if absf(Gfx.SCALE_OPTIONS[i] - float(c.scale)) < 0.01:
					best = i
			Gfx.set_value("scale", Gfx.SCALE_OPTIONS[(best + 1) % Gfx.SCALE_OPTIONS.size()])
		"shadows", "snow":
			Gfx.set_value(key, (int(c[key]) + 1) % 3)
		"fx":
			Gfx.set_value("fx", 1 - int(c.fx))
		"aa", "glow", "fog", "details":
			Gfx.set_value(key, not bool(c[key]))
		"overlay":
			Gfx.set_overlay(not GameState.perf_overlay)
			_refresh()


func _onoff(b: bool) -> String:
	return "Açık" if b else "Kapalı"


func _refresh() -> void:
	if not is_inside_tree():
		return
	var c: Dictionary = Gfx.cur
	var p := Gfx.preset()
	for k in _preset_btns:
		var b: Button = _preset_btns[k]
		var col := C_ON if k == p else C_OFF
		for pair in [["normal", col], ["hover", col.lightened(0.12)]]:
			var sb := UiKit.style(pair[1], 30, col.darkened(0.25), 4)
			sb.content_margin_top = 3
			sb.content_margin_bottom = 5
			b.add_theme_stylebox_override(pair[0], sb)
	var tip := "Takılma olursa Otomatik ya da Düşük'ü seç. Tek bir ayarı değiştirince kalite \"Özel\" olur."
	if p == "oto":
		tip = "Telefon yetişemezse kalite kendiliğinden düşer. Baştan ölçmek için Otomatik'e tekrar dokun."
	_info.text = "Şu anki kalite: %s\n%s" % [Gfx.preset_label(), tip]
	for it in _items:
		var b: Button = it[0]
		match String(it[1]):
			"fps":
				b.text = "FPS sınırı: %d" % int(c.fps)
			"scale":
				b.text = "Çözünürlük: %%%d" % int(round(float(c.scale) * 100.0))
			"shadows":
				b.text = "Gölgeler: " + ["Kapalı", "Düşük", "Yüksek"][int(c.shadows)]
			"aa":
				b.text = "Kenar yumuşatma: " + _onoff(c.aa)
			"glow":
				b.text = "Parlama: " + _onoff(c.glow)
			"fog":
				b.text = "Sis: " + _onoff(c.fog)
			"snow":
				b.text = "Yağan kar: " + ["Kapalı", "Az", "Çok"][int(c.snow)]
			"fx":
				b.text = "Efektler: " + ["Az", "Bol"][int(c.fx)]
			"details":
				b.text = "Ayak izi ve nefes: " + _onoff(c.details)
			"overlay":
				b.text = "Performans göstergesi: " + _onoff(GameState.perf_overlay)
