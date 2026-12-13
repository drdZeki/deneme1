class_name StoryUi
extends Control
## Hikâye sahnelerinin arayüzü: üstte/altta sinema bantları, konuşanın portresi ve
## adıyla konuşma kutusu (yazı harf harf akar), başlık yazısı, şimşek parlaması,
## karartma ve ATLA tuşu. Ekrana dokununca "advance", ATLA'ya basınca "skip" sinyali gelir.

signal advance
signal skip

const BAR_H := 70.0
const TYPE_SPEED := 50.0  ## saniyede harf
const INK := Color("1d2f55")

## Konuşanlar: ekrandaki ad, renk, konuşma sesinin perdesi
const SPEAKERS := {
	"pamuk": {"name": "PAMUK", "color": Color("35b46a"), "pitch": 1.45},
	"profesor": {"name": "BUZ PROFESÖRÜ", "color": Color("7656d6"), "pitch": 0.62},
	"ece": {"name": "ECE", "color": Color("f0559c"), "pitch": 1.3},
	"can": {"name": "CAN", "color": Color("f07a2a"), "pitch": 1.08},
	"sen": {"name": "SEN", "color": Color("3a8dde"), "pitch": 1.2},
	"mudur": {"name": "MÜDÜR BEY", "color": Color("8a5a3c"), "pitch": 0.75},
	"mudur_buz": {"name": "MÜDÜR BEY (buzun içinden)", "color": Color("4fa3d9"), "pitch": 0.5},
	"ogretmen": {"name": "AYŞE ÖĞRETMEN", "color": Color("2f9a93"), "pitch": 1.15},
	"ali": {"name": "ALİ", "color": Color("f07a2a"), "pitch": 1.4},
	"kral": {"name": "KAR KRALI", "color": Color("8e2de2"), "pitch": 0.55},
	"haberci": {"name": "KRALİYET HABERCİSİ", "color": Color("d4a017"), "pitch": 1.7},
	"kaan": {"name": "KAAN", "color": Color("d93a3a"), "pitch": 1.2},
	"mert": {"name": "MERT", "color": Color("e8703a"), "pitch": 1.4},
	"ozan": {"name": "OZAN", "color": Color("7a3ad9"), "pitch": 1.0},
}

var typing := false
var line_done := false

var _bar_k := 0.0
var _box: PanelContainer
var _box_style: StyleBoxFlat
var _text: RichTextLabel
var _name_tag: PanelContainer
var _name_style: StyleBoxFlat
var _name_label: Label
var _overlay: Control
var _caption: Label
var _caption_sub: Label
var _flash: ColorRect
var _black: ColorRect
var _skip_btn: Button
var _who := ""
var _chars := 0.0
var _blip_i := 0
var _t := 0.0
var _box_tw: Tween
var _cap_tw: Tween
var _voice: AudioStreamPlayer
var _sepia: ColorRect
var _sepia_mat: ShaderMaterial
var _past_label: Label
var _past_k := 0.0
## Seslendirilmiş sahneler: yazı yok; konuşanın portresi, adı ve sesle oynayan çubuklar
var voice_level := 0.0
var _plate_who := ""
var _plate_a := 0.0
var _plate_tw: Tween
var _bars := PackedFloat32Array([0, 0, 0, 0, 0])


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# "Biraz önce..." görünümü: ekranın altındaki 3B görüntüyü sepyaya boyar (yazılar etkilenmez)
	_sepia = ColorRect.new()
	_sepia.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sepia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sepia_mat = ShaderMaterial.new()
	_sepia_mat.shader = load("res://shaders/flashback.gdshader")
	_sepia.material = _sepia_mat
	_sepia.visible = false
	add_child(_sepia)
	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	# Başlık yazısı (ekranın ortası)
	_caption = UiKit.label("", 84, Color.WHITE, Color("1d4f9a"), 18)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caption.offset_top = -110
	_caption.offset_bottom = -110
	_caption.modulate.a = 0.0
	add_child(_caption)
	_caption_sub = UiKit.label("", 40, Color("fff6c9"), Color("1d4f9a"), 12)
	_caption_sub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caption_sub.offset_top = -20
	_caption_sub.offset_bottom = -20
	_caption_sub.modulate.a = 0.0
	add_child(_caption_sub)

	# Konuşma kutusu
	_box = PanelContainer.new()
	_box_style = UiKit.style(Color(1, 1, 1, 0.96), 34, Color("9fc5f0"), 6, 12)
	_box_style.content_margin_left = 196
	_box_style.content_margin_right = 60
	_box_style.content_margin_top = 22
	_box_style.content_margin_bottom = 24
	_box.add_theme_stylebox_override("panel", _box_style)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.modulate.a = 0.0
	_box.visible = false
	add_child(_box)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(0, 104)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_font_override("normal_font", load("res://assets/fonts/Baloo2-700.ttf"))
	_text.add_theme_font_size_override("normal_font_size", 38)
	_text.add_theme_color_override("default_color", INK)
	_text.add_theme_constant_override("line_separation", -4)
	_box.add_child(_text)

	# Konuşanın adı (kutunun sol üstünde renkli etiket)
	_name_tag = PanelContainer.new()
	_name_style = UiKit.style(Color("35b46a"), 18, Color.WHITE, 4, 4)
	_name_style.content_margin_left = 22
	_name_style.content_margin_right = 22
	_name_style.content_margin_top = 0
	_name_style.content_margin_bottom = 2
	_name_tag.add_theme_stylebox_override("panel", _name_style)
	_name_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name_tag)
	_name_label = UiKit.label("", 32, Color.WHITE, Color(0, 0, 0, 0.35), 6)
	_name_tag.add_child(_name_label)
	_name_tag.visible = false

	# Portre, "devam" oku ve bantlar bu katmanda çizilir (kutunun üstünde)
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)

	_past_label = UiKit.label("«« BİRAZ ÖNCE...", 30, Color("ffe7b0"), Color("4a2e12"), 8)
	_past_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_past_label.position = Vector2(34, 12)
	_past_label.size = Vector2(500, 46)
	_past_label.modulate.a = 0.0
	add_child(_past_label)

	_skip_btn = UiKit.button("ATLA  »", Color(0.2, 0.3, 0.55, 0.85), 26, 150)
	_skip_btn.custom_minimum_size = Vector2(150, 52)
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.anchor_left = 1.0
	_skip_btn.anchor_right = 1.0
	_skip_btn.offset_left = -176
	_skip_btn.offset_right = -26
	_skip_btn.offset_top = 9
	_skip_btn.offset_bottom = 61
	_skip_btn.pressed.connect(func(): skip.emit())
	_skip_btn.modulate.a = 0.0
	add_child(_skip_btn)

	_black = ColorRect.new()
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.color = Color("0b1430")
	_black.modulate.a = 0.0
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)

	# Konuşma sesi kendi oynatıcısında: kısa "bip"ler diğer sesleri kesmesin
	_voice = AudioStreamPlayer.new()
	_voice.stream = load("res://assets/audio/talk.wav")
	_voice.volume_db = -8.0
	add_child(_voice)

	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var w := minf(size.x - 160.0, 1120.0)
	_box.position = Vector2((size.x - w) * 0.5, size.y - 196)
	_box.size = Vector2(w, 0)
	_box.custom_minimum_size = Vector2(w, 168)
	_box.pivot_offset = Vector2(w * 0.5, 84)
	_name_tag.position = _box.position + Vector2(176, -30)


# ------------------------------------------------------------------ dokunma

func _gui_input(event: InputEvent) -> void:
	var tap := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tap = true
	elif event is InputEventScreenTouch and event.pressed:
		tap = true
	if tap:
		accept_event()
		advance.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and k.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		advance.emit()

# ------------------------------------------------------------------ bantlar, karartma, parlama

## Sinema bantlarını açar/kapatır
func bars(on: bool, dur := 0.6) -> void:
	var tw := create_tween()
	tw.tween_property(self, "_bar_k", 1.0 if on else 0.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(_skip_btn, "modulate:a", 1.0 if on else 0.0, dur)


func set_black(a: float) -> void:
	_black.modulate.a = a


## Ekranı karartır / açar; bitince döner
func fade(a: float, dur: float) -> void:
	var tw := create_tween()
	tw.tween_property(_black, "modulate:a", a, dur)
	await tw.finished


## Şimşek gibi ani parlama
func flash(color := Color.WHITE, strength := 0.85, dur := 0.5) -> void:
	_flash.color = Color(color, strength)
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## "Biraz önce..." görünümünü açar/kapatır (sepya + kenar kararması + sol üstte yazı)
func flashback(on: bool, dur := 0.8) -> void:
	_sepia.visible = true
	var tw := create_tween()
	tw.tween_method(func(v: float):
		_past_k = v
		_sepia_mat.set_shader_parameter("amount", v), _past_k, 1.0 if on else 0.0, dur)
	tw.parallel().tween_property(_past_label, "modulate:a", 1.0 if on else 0.0, dur)
	if not on:
		tw.tween_callback(func(): _sepia.visible = false)


## Ortada büyük başlık yazısı (sahne başı)
func caption(text: String, sub := "", hold := 2.6) -> void:
	_caption.text = text
	_caption_sub.text = sub
	if _cap_tw:
		_cap_tw.kill()
	_caption.pivot_offset = _caption.size * 0.5
	_caption.scale = Vector2(0.85, 0.85)
	_cap_tw = create_tween()
	_cap_tw.tween_property(_caption, "modulate:a", 1.0, 0.6)
	_cap_tw.parallel().tween_property(_caption, "scale", Vector2.ONE, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_cap_tw.parallel().tween_property(_caption_sub, "modulate:a", 1.0 if sub != "" else 0.0, 0.6).set_delay(0.5)
	_cap_tw.tween_interval(hold)
	_cap_tw.tween_property(_caption, "modulate:a", 0.0, 0.6)
	_cap_tw.parallel().tween_property(_caption_sub, "modulate:a", 0.0, 0.6)

# ------------------------------------------------------------------ konuşma

## Yeni bir satır gösterir. *yıldızlı* kelimeler konuşanın renginde yazılır.
func show_line(who: String, text: String, shake := false) -> void:
	_who = who
	var info: Dictionary = SPEAKERS.get(who, {})
	var col: Color = info.get("color", Color("9fc5f0"))
	if who == "sen":
		col = GameState.COAT_COLORS[GameState.coat_idx % GameState.COAT_COLORS.size()]
	var hex := col.darkened(0.12).to_html(false)
	var re := RegEx.create_from_string("\\*(.+?)\\*")
	var bb := re.sub(text, "[color=#%s]$1[/color]" % hex, true)
	var narrator := info.is_empty()
	if narrator:
		bb = "[center][color=#5a6a8a]" + bb + "[/color][/center]"
	_text.text = bb
	_text.visible_characters = 0
	_chars = 0.0
	_blip_i = 0
	typing = true
	line_done = false
	_box_style.border_color = col.lightened(0.15) if not narrator else Color("9fc5f0")
	_box_style.content_margin_left = 60 if narrator else 196
	_name_tag.visible = not narrator
	if not narrator:
		_name_label.text = info.get("name", "")
		_name_style.bg_color = col
		if who == "sen":
			_name_label.text = "SEN"
	var was_hidden := not _box.visible or _box.modulate.a < 0.5
	_box.visible = true
	if _box_tw:
		_box_tw.kill()
	_box_tw = create_tween()
	if was_hidden:
		_box.modulate.a = 0.0
		_box.scale = Vector2(0.9, 0.9)
		_box_tw.tween_property(_box, "modulate:a", 1.0, 0.2)
		_box_tw.parallel().tween_property(_box, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_box.modulate.a = 1.0
		_box.scale = Vector2(1.03, 1.03)
		_box_tw.tween_property(_box, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if shake:
		var x0 := _box.position.x
		for i in 6:
			_box_tw.tween_property(_box, "position:x", x0 + (12.0 if i % 2 == 0 else -12.0) * (1.0 - i / 6.0), 0.04)
		_box_tw.tween_property(_box, "position:x", x0, 0.04)
	_name_tag.modulate.a = _box.modulate.a


## Seslendirilmiş replik: konuşanın portresi ve adı sol altta görünür (yazı yok)
func show_speaker(who: String) -> void:
	hide_line()
	var was := _plate_who != "" and _plate_a > 0.5
	_plate_who = who
	if _plate_tw:
		_plate_tw.kill()
	if not was:
		_plate_a = 0.0
		_plate_tw = create_tween()
		_plate_tw.tween_property(self, "_plate_a", 1.0, 0.2)
	else:
		_plate_a = 1.0


func hide_speaker() -> void:
	if _plate_tw:
		_plate_tw.kill()
	_plate_tw = create_tween()
	_plate_tw.tween_property(self, "_plate_a", 0.0, 0.25)
	_plate_tw.tween_callback(func(): _plate_who = "")


## Yazının tamamını hemen göster
func finish_typing() -> void:
	_text.visible_characters = -1
	typing = false
	line_done = true


## Konuşma kutusunu gizler
func hide_line() -> void:
	if not _box.visible:
		return
	typing = false
	if _box_tw:
		_box_tw.kill()
	_box_tw = create_tween()
	_box_tw.tween_property(_box, "modulate:a", 0.0, 0.2)
	_box_tw.parallel().tween_property(_box, "scale", Vector2(0.94, 0.94), 0.2)
	_box_tw.tween_callback(func(): _box.visible = false)


func _process(delta: float) -> void:
	_t += delta
	# Konuşma çubukları sesin şiddetini izler (her çubuk biraz farklı)
	for i in _bars.size():
		var target := voice_level * (0.55 + 0.45 * absf(sin(_t * (7.0 + i * 2.3) + i)))
		_bars[i] = lerpf(_bars[i], target, 1.0 - exp(-18.0 * delta))
	_name_tag.modulate.a = _box.modulate.a if _box.visible else 0.0
	_name_tag.scale = _box.scale
	# Kutu yazıya göre uzayabilir: alt kenarı hep aynı yerde kalsın
	_box.position.y = size.y - 30.0 - _box.size.y
	_box.pivot_offset = _box.size * 0.5
	_name_tag.position = _box.position + Vector2(176, -30)
	if typing:
		_chars += delta * TYPE_SPEED
		var total := _text.get_total_character_count()
		var n := int(_chars)
		if n >= total:
			finish_typing()
		else:
			if n > _text.visible_characters:
				_text.visible_characters = n
				# Konuşma sesi: her üç harfte bir minik "bip" (konuşana göre perde)
				_blip_i += 1
				if _blip_i % 3 == 0 and GameState.sfx_on and SPEAKERS.has(_who):
					_voice.pitch_scale = SPEAKERS[_who].pitch * randf_range(0.9, 1.12)
					_voice.play()
	_overlay.queue_redraw()


func _draw_overlay() -> void:
	var o := _overlay
	# Sinema bantları
	if _bar_k > 0.001:
		var h := BAR_H * _bar_k
		o.draw_rect(Rect2(0, 0, size.x, h), Color("0b1430"), true)
		o.draw_rect(Rect2(0, size.y - h, size.x, h), Color("0b1430"), true)
	if _plate_who != "" and _plate_a > 0.01:
		_draw_speaker_plate(o)
	if not _box.visible or _box.modulate.a < 0.02:
		return
	var a := _box.modulate.a
	var r := Rect2(_box.position, _box.size)
	var sc := _box.scale.x
	var center := r.position + r.size * 0.5
	# Portre (kutunun solunda, kutudan biraz taşan daire)
	if SPEAKERS.has(_who):
		var pc := center + (Vector2(r.position.x + 98, r.position.y + r.size.y * 0.5 - 8) - center) * sc
		var info: Dictionary = SPEAKERS[_who]
		var col: Color = info.color
		if _who == "sen":
			col = GameState.COAT_COLORS[GameState.coat_idx % GameState.COAT_COLORS.size()]
		var bob := sin(_t * (9.0 if typing else 2.0)) * (3.0 if typing else 1.5)
		Portraits.draw(o, _who, pc + Vector2(0, bob), 76.0 * sc, col, a)
	# "Devam" oku: yazı bitince sağ altta zıplar
	if line_done:
		var p := center + (Vector2(r.end.x - 42, r.end.y - 30) - center) * sc + Vector2(0, sin(_t * 7.0) * 5.0)
		var tri := PackedVector2Array([p + Vector2(-13, -9), p + Vector2(13, -9), p + Vector2(0, 8)])
		o.draw_colored_polygon(tri, Color(INK, 0.75 * a))


## Sol altta konuşanın portresi, adı ve sesle oynayan çubuklar
func _draw_speaker_plate(o: Control) -> void:
	var a := _plate_a
	var info: Dictionary = SPEAKERS.get(_plate_who, {})
	var col: Color = info.get("color", Color("9fc5f0"))
	if _plate_who == "sen":
		col = GameState.COAT_COLORS[GameState.coat_idx % GameState.COAT_COLORS.size()]
	var pc := Vector2(118, size.y - 112)
	var pulse := 1.0 + voice_level * 0.06
	Portraits.draw(o, _plate_who, pc, 64.0 * pulse, col, a)
	# Ad etiketi
	var name_txt: String = info.get("name", "")
	var font := UiKit.font()
	var fs := 34
	var tw := font.get_string_size(name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(pc + Vector2(78, -30), Vector2(tw + 44, 54))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col, a)
	sb.set_corner_radius_all(20)
	sb.border_color = Color(1, 1, 1, a)
	sb.set_border_width_all(4)
	sb.shadow_color = Color(0.05, 0.1, 0.25, 0.35 * a)
	sb.shadow_size = 6
	o.draw_style_box(sb, r)
	o.draw_string_outline(font, r.position + Vector2(22, 39), name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.3 * a))
	o.draw_string(font, r.position + Vector2(22, 39), name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a))
	# Konuşma çubukları (ses dalgası)
	var bx := r.end.x + 18
	var by := r.get_center().y
	for i in _bars.size():
		var h := 8.0 + _bars[i] * 46.0
		var bar := Rect2(Vector2(bx + i * 15, by - h * 0.5), Vector2(9, h))
		o.draw_rect(bar, Color(1, 1, 1, 0.9 * a), true)
		o.draw_rect(bar.grow(2), Color(col.darkened(0.3), 0.6 * a), false, 2.0)
