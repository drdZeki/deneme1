class_name UiKit
extends RefCounted
## Arayüz yardımcıları: yuvarlak köşeli, renkli, çocuk dostu butonlar ve paneller.

const BLUE := Color("2d5fa8")
const DARK := Color("1d2f55")

static var _font: Font


static func font() -> Font:
	if _font == null:
		_font = load("res://assets/fonts/Baloo2-800.ttf")
	return _font


static func style(bg: Color, radius := 26, border := Color(0, 0, 0, 0), bw := 0, shadow := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	s.shadow_color = Color(0.05, 0.1, 0.25, 0.35)
	s.shadow_size = shadow
	s.shadow_offset = Vector2(0, shadow * 0.6)
	s.content_margin_left = 26
	s.content_margin_right = 26
	s.content_margin_top = 10
	s.content_margin_bottom = 12
	s.anti_aliasing = true
	return s


static func button(text: String, color := Color("3a8dde"), size := 40, min_w := 260.0) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 0.85))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", color.darkened(0.45))
	b.add_theme_constant_override("outline_size", 8)
	b.add_theme_stylebox_override("normal", style(color, 30, color.darkened(0.25), 4))
	b.add_theme_stylebox_override("hover", style(color.lightened(0.12), 30, color.darkened(0.25), 4))
	b.add_theme_stylebox_override("pressed", style(color.darkened(0.12), 30, color.darkened(0.3), 4, 2))
	b.add_theme_stylebox_override("focus", style(Color(0, 0, 0, 0), 30, Color(1, 1, 1, 0.6), 3, 0))
	b.custom_minimum_size = Vector2(min_w, size * 1.9)
	b.pivot_offset = b.custom_minimum_size * 0.5
	b.button_down.connect(func(): Sfx.play("click", 0.05))
	return b


static func label(text: String, size := 40, color := Color.WHITE, outline := DARK, outline_size := 10) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", outline)
	l.add_theme_constant_override("outline_size", outline_size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func panel(color := Color(1, 1, 1, 0.94)) -> PanelContainer:
	var p := PanelContainer.new()
	var s := style(color, 36, Color("9fc5f0"), 6, 14)
	s.content_margin_left = 48
	s.content_margin_right = 48
	s.content_margin_top = 34
	s.content_margin_bottom = 38
	p.add_theme_stylebox_override("panel", s)
	return p


## Yumuşak "pop" animasyonu
static func pop(c: Control, delay := 0.0) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.4, 0.4)
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_interval(delay)
	tw.tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(c, "modulate:a", 1.0, 0.2)


## Kalp şekli çizer
static func draw_heart(ci: CanvasItem, c: Vector2, s: float, col: Color, outline := Color(0, 0, 0, 0)) -> void:
	if outline.a > 0.0:
		_heart(ci, c, s * 1.18, outline)
	_heart(ci, c, s, col)
	ci.draw_circle(c + Vector2(-s * 0.32, -s * 0.28), s * 0.14, Color(1, 1, 1, 0.55 * col.a))


static func _heart(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var r := s * 0.3
	ci.draw_circle(c + Vector2(-s * 0.27, -s * 0.12), r, col)
	ci.draw_circle(c + Vector2(s * 0.27, -s * 0.12), r, col)
	ci.draw_colored_polygon(PackedVector2Array([
		c + Vector2(-s * 0.555, -s * 0.03), c + Vector2(s * 0.555, -s * 0.03), c + Vector2(0, s * 0.55)]), col)


## Beş köşeli yıldız çizer
static func draw_star(ci: CanvasItem, c: Vector2, r: float, col: Color, outline := Color(0, 0, 0, 0)) -> void:
	if outline.a > 0.0:
		ci.draw_colored_polygon(_star_pts(c, r * 1.22), outline)
	ci.draw_colored_polygon(_star_pts(c, r), col)


static func _star_pts(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + i * TAU / 10.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts
