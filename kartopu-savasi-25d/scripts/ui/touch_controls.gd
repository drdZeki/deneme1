class_name TouchControls
extends Control
## Mobil dokunmatik kontroller: solda yüzen joystick, sağda ATIŞ ve KAY tuşları.
## Çoklu dokunmayı destekler; fare ile de (masaüstünde) çalışır.

const JOY_R := 90.0

var player: Player
var joy_index := -1
var joy_origin := Vector2.ZERO
var joy_pos := Vector2.ZERO
var _home := Vector2.ZERO
var _btn := {
	"throw": {"center": Vector2.ZERO, "r": 92.0, "index": -1},
	"dash": {"center": Vector2.ZERO, "r": 58.0, "index": -1},
}
var _font: Font
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = load("res://assets/fonts/Baloo2-800.ttf")
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var s := size
	_home = Vector2(190, s.y - 170)
	_btn.throw.center = Vector2(s.x - 165, s.y - 160)
	_btn.dash.center = Vector2(s.x - 330, s.y - 95)
	queue_redraw()


func release_all() -> void:
	joy_index = -1
	Inp.joy = Vector2.ZERO
	for k in _btn:
		if _btn[k].index != -1:
			_btn[k].index = -1
			Inp.release(k)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			for k in _btn:
				var b: Dictionary = _btn[k]
				if b.index == -1 and event.position.distance_to(b.center) < b.r * 1.3:
					b.index = event.index
					Inp.press(k)
					queue_redraw()
					return
			if joy_index == -1 and event.position.x < size.x * 0.5 and event.position.y > size.y * 0.18:
				joy_index = event.index
				joy_origin = event.position
				joy_pos = event.position
				queue_redraw()
		else:
			if event.index == joy_index:
				joy_index = -1
				Inp.joy = Vector2.ZERO
			for k in _btn:
				if _btn[k].index == event.index:
					_btn[k].index = -1
					Inp.release(k)
			queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == joy_index:
			joy_pos = event.position
			var v := joy_pos - joy_origin
			if v.length() > JOY_R:
				joy_origin = joy_pos - v.normalized() * JOY_R
				v = joy_pos - joy_origin
			Inp.joy = v / JOY_R
			queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var blue := Color("2d5fa8")
	# Joystick
	var base := joy_origin if joy_index != -1 else _home
	var knob := joy_pos if joy_index != -1 else _home
	var a := 0.85 if joy_index != -1 else 0.45
	draw_circle(base, JOY_R + 8, Color(1, 1, 1, 0.18 * a))
	draw_arc(base, JOY_R + 8, 0, TAU, 48, Color(1, 1, 1, 0.7 * a), 4.0, true)
	draw_circle(knob, 46, Color(1, 1, 1, 0.85 * a))
	draw_arc(knob, 46, 0, TAU, 32, Color(blue, a), 5.0, true)
	draw_circle(knob + Vector2(-12, -12), 12, Color(1, 1, 1, 0.9 * a))

	# Atış tuşu
	var tb: Dictionary = _btn.throw
	var pressed: bool = tb.index != -1
	var c: Vector2 = tb.center
	var r: float = tb.r * (0.93 if pressed else 1.0)
	var ammo := player.ammo if player else 0
	var maxa := Player.MAX_AMMO
	draw_circle(c + Vector2(0, 6), r, Color(0.1, 0.2, 0.4, 0.25))
	draw_circle(c, r, Color("ffffff") if ammo > 0 else Color("c9d6ea"))
	draw_arc(c, r, 0, TAU, 48, blue, 6.0, true)
	# Şarj halkası
	if player and player.model and player.model.charge > 0.0:
		var ch := player.model.charge
		var col := Color("ffb84d") if ch < 1.0 else Color("ff5a3d").lerp(Color("ffe14d"), 0.5 + 0.5 * sin(_t * 20.0))
		draw_arc(c, r + 12, -PI * 0.5, -PI * 0.5 + TAU * ch, 48, col, 12.0, true)
	# Kartopu ikonu
	var bc := c + Vector2(0, -12)
	draw_circle(bc, 34, Color("dce9fb"))
	draw_circle(bc + Vector2(-4, -4), 30, Color("f7fbff"))
	draw_circle(bc + Vector2(-12, -12), 9, Color.WHITE)
	# Cephane sayısı ve noktalar
	var txt := "%d" % ammo
	draw_string(_font, c + Vector2(-60, 58), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 34, Color("2d5fa8") if ammo > 0 else Color("e84a4a"))
	for i in maxa:
		var ang := PI * 0.75 + (PI * 1.5) * (float(i) / (maxa - 1))
		var dp := c + Vector2(cos(ang), sin(ang)) * (r - 13)
		draw_circle(dp, 6, Color("3a8dde") if i < ammo else Color(0.6, 0.7, 0.85, 0.5))

	# Kay tuşu
	var db: Dictionary = _btn.dash
	var dc: Vector2 = db.center
	var dr: float = db.r * (0.92 if db.index != -1 else 1.0)
	var ready := player == null or player.dash_cd <= 0.0
	draw_circle(dc + Vector2(0, 5), dr, Color(0.1, 0.2, 0.4, 0.25))
	draw_circle(dc, dr, Color("e9f6ff") if ready else Color("b9c6da"))
	draw_arc(dc, dr, 0, TAU, 40, Color("2fa4c4"), 5.0, true)
	if player and not ready:
		var k := 1.0 - clampf(player.dash_cd / Player.DASH_CD, 0.0, 1.0)
		draw_arc(dc, dr - 8, -PI * 0.5, -PI * 0.5 + TAU * k, 32, Color("2fa4c4"), 8.0, true)
	# hız çizgileri ikonu
	for i in 3:
		var y := dc.y - 18 + i * 12
		draw_line(Vector2(dc.x - 26 + i * 4, y), Vector2(dc.x + 10 + i * 4, y), Color("2fa4c4"), 5.0, true)
	draw_string(_font, dc + Vector2(-40, 36), "KAY", HORIZONTAL_ALIGNMENT_CENTER, 80, 22, Color("1d6f86"))
