class_name Portraits
extends RefCounted
## Konuşma kutusundaki yuvarlak portreler. Resim dosyası yok: hepsi kodla çizilir
## (Pamuk, Buz Profesörü, Ece, Can ve oyuncunun kendisi; oyuncunun portresi
## gardıroptaki mont/atkı/şapka seçimine göre boyanır).

const SKIN := Color("ffd2b0")
const COAL := Color("2a2a33")
const CARROT := Color("ff8a2a")


static func draw(ci: CanvasItem, who: String, c: Vector2, r: float, ring: Color, a: float) -> void:
	# Dış halka + gölge + zemin
	ci.draw_circle(c + Vector2(0, r * 0.08), r + 9.0, Color(0.05, 0.1, 0.25, 0.25 * a))
	ci.draw_circle(c, r + 8.0, _c(Color.WHITE, a))
	ci.draw_circle(c, r + 3.0, _c(ring, a))
	match who:
		"pamuk":
			ci.draw_circle(c, r, _c(Color("dff7ea"), a))
			_pamuk(ci, c, r, a)
		"profesor":
			ci.draw_circle(c, r, _c(Color("e3dcff"), a))
			_profesor(ci, c, r, a)
		"ece":
			ci.draw_circle(c, r, _c(Color("ffe3ef"), a))
			_kid(ci, c, r, a, {"coat": Color("ff6fae"), "hat": Color("b06ae0"), "hat_type": "bere",
				"hair": Color("3b2416"), "scarf": Color.WHITE, "long_hair": true})
		"can":
			ci.draw_circle(c, r, _c(Color("ffeedd"), a))
			_kid(ci, c, r, a, {"coat": Color("4cc37a"), "hat": Color("ffc93c"), "hat_type": "kulakli",
				"hair": Color("1d1d26"), "scarf": Color("3a8dde")})
		"mudur", "mudur_buz":
			ci.draw_circle(c, r, _c(Color("fff0d6"), a))
			_adult(ci, c, r, a, {"coat": Color("5a6275"), "collar": Color("f4f4f4"), "tie": Color("c0392b"),
				"hair": Color("9aa0a8"), "style": "kel", "mustache": Color("6b6f78")})
			if who == "mudur_buz":
				_ice_cover(ci, c, r, a)
		"ogretmen":
			ci.draw_circle(c, r, _c(Color("dcf5f1"), a))
			_adult(ci, c, r, a, {"coat": Color("3fa7a0"), "collar": Color("ffc93c"), "hair": Color("6b3e26"),
				"style": "topuz", "glasses": true})
		"ali":
			ci.draw_circle(c, r, _c(Color("fff0e0"), a))
			_kid(ci, c, r, a, {"coat": Color("ff8a3d"), "hat": Color("3a8dde"), "hat_type": "bere",
				"hair": Color("1d1d26"), "scarf": Color("4cc37a")})
		"kaan":
			ci.draw_circle(c, r, _c(Color("ffe0e0"), a))
			_kid(ci, c, r, a, {"coat": Color("d93a3a"), "hat": Color("2b2b38"), "hat_type": "korsan",
				"hair": Color("2b1d14"), "scarf": Color("f2f2f2")})
		"mert":
			ci.draw_circle(c, r, _c(Color("ffe9dc"), a))
			_kid(ci, c, r, a, {"coat": Color("e8553a"), "hat": Color("2b2b38"), "hat_type": "kulakli",
				"hair": Color("6b3e26"), "scarf": Color("f2f2f2")})
		"ozan":
			ci.draw_circle(c, r, _c(Color("ece2ff"), a))
			_kid(ci, c, r, a, {"coat": Color("7a3ad9"), "hat": Color("2b2b38"), "hat_type": "bere",
				"hair": Color("c98d4a"), "scarf": Color("f2f2f2")})
		"kral":
			ci.draw_circle(c, r, _c(Color("efe2ff"), a))
			_kral(ci, c, r, a)
		"haberci":
			ci.draw_circle(c, r, _c(Color("fff4d6"), a))
			_haberci(ci, c, r, a)
		"sen":
			ci.draw_circle(c, r, _c(Color("dcecff"), a))
			var cfg := GameState.player_cfg()
			_kid(ci, c, r, a, {"coat": cfg.coat_color, "hat": cfg.hat_color, "hat_type": cfg.hat_type,
				"hair": Color("6b3e26"), "scarf": cfg.scarf_color})


static func _c(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, col.a * a)


## Dairenin y_top çizgisinin altında kalan kısmını boyar (omuzlar, gövde)
static func _segment(ci: CanvasItem, c: Vector2, r: float, y_top: float, col: Color) -> void:
	var k := clampf((y_top - c.y) / r, -1.0, 1.0)
	var t0 := asin(k)
	var pts := PackedVector2Array()
	var n := 24
	for i in n + 1:
		var t := lerpf(t0, PI - t0, float(i) / n)
		pts.append(c + Vector2(cos(t), sin(t)) * r)
	ci.draw_colored_polygon(pts, col)


static func _ellipse(ci: CanvasItem, p: Vector2, rx: float, ry: float, col: Color, rot := 0.0) -> void:
	ci.draw_set_transform(p, rot, Vector2(1.0, ry / rx))
	ci.draw_circle(Vector2.ZERO, rx, col)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _eye(ci: CanvasItem, p: Vector2, r: float, a: float) -> void:
	_ellipse(ci, p, r * 0.075, r * 0.1, _c(Color("1d1d2b"), a))
	ci.draw_circle(p + Vector2(r * 0.025, -r * 0.035), r * 0.028, _c(Color.WHITE, a))


static func _half_disc(ci: CanvasItem, c: Vector2, rad: float, col: Color, squash := 1.0) -> void:
	var pts := PackedVector2Array()
	for i in 21:
		var t := PI + PI * i / 20.0
		pts.append(c + Vector2(cos(t) * rad, sin(t) * rad * squash))
	ci.draw_colored_polygon(pts, col)

# ------------------------------------------------------------------ çocuklar

static func _kid(ci: CanvasItem, c: Vector2, r: float, a: float, o: Dictionary) -> void:
	var coat: Color = o.coat
	var hair: Color = o.hair
	var hat: Color = o.hat
	var face := c + Vector2(0, r * 0.08)
	# Mont ve atkı
	_segment(ci, c, r, c.y + r * 0.62, _c(coat, a))
	_segment(ci, c, r * 0.999, c.y + r * 0.86, _c(coat.darkened(0.12), a))
	_ellipse(ci, c + Vector2(0, r * 0.6), r * 0.4, r * 0.11, _c(o.scarf, a))
	# Saç (uzun saçlıysa yanlarda örgüler)
	if o.get("long_hair", false):
		for s in [-1.0, 1.0]:
			ci.draw_circle(face + Vector2(r * 0.42 * s, r * 0.2), r * 0.15, _c(hair, a))
			ci.draw_circle(face + Vector2(r * 0.44 * s, r * 0.38), r * 0.1, _c(hair.lightened(0.08), a))
	ci.draw_circle(face + Vector2(0, -r * 0.08), r * 0.5, _c(hair, a))
	# Yüz
	for s in [-1.0, 1.0]:
		ci.draw_circle(face + Vector2(r * 0.46 * s, r * 0.04), r * 0.08, _c(SKIN.darkened(0.04), a))
	ci.draw_circle(face + Vector2(0, r * 0.03), r * 0.46, _c(SKIN, a))
	# Perçem
	_half_disc(ci, face + Vector2(0, -r * 0.2), r * 0.44, _c(hair, a), 0.45)
	# Gözler, yanaklar, burun, gülen ağız
	for s in [-1.0, 1.0]:
		_eye(ci, face + Vector2(r * 0.17 * s, r * 0.02), r, a)
		ci.draw_circle(face + Vector2(r * 0.29 * s, r * 0.19), r * 0.075, _c(Color(1.0, 0.55, 0.6, 0.55), a))
	ci.draw_circle(face + Vector2(0, r * 0.13), r * 0.045, _c(Color("ffab91"), a))
	var mouth := PackedVector2Array()
	for i in 13:
		var t := PI * i / 12.0
		mouth.append(face + Vector2(0, r * 0.21) + Vector2(cos(t) * r * 0.12, sin(t) * r * 0.1))
	ci.draw_colored_polygon(mouth, _c(Color("7a2e2e"), a))
	ci.draw_circle(face + Vector2(0, r * 0.28), r * 0.045, _c(Color("ff7f8f"), a))
	# Şapka
	var top := face + Vector2(0, -r * 0.26)
	match String(o.get("hat_type", "bere")):
		"kulakli":
			for s in [-1.0, 1.0]:
				var fl := face + Vector2(r * 0.42 * s, r * 0.02)
				ci.draw_rect(Rect2(fl + Vector2(-r * 0.09, -r * 0.2), Vector2(r * 0.18, r * 0.3)), _c(hat, a))
				ci.draw_circle(fl + Vector2(0, r * 0.1), r * 0.09, _c(hat, a))
			_half_disc(ci, top + Vector2(0, r * 0.02), r * 0.5, _c(hat, a), 0.85)
			ci.draw_rect(Rect2(top + Vector2(-r * 0.5, -r * 0.02), Vector2(r, r * 0.12)), _c(hat.lightened(0.3), a))
			ci.draw_circle(top + Vector2(0, -r * 0.46), r * 0.1, _c(Color.WHITE, a))
		"tavsan":
			for s in [-1.0, 1.0]:
				_ellipse(ci, top + Vector2(r * 0.2 * s, -r * 0.55), r * 0.1, r * 0.3, _c(hat, a), 0.18 * s)
				_ellipse(ci, top + Vector2(r * 0.2 * s, -r * 0.55), r * 0.05, r * 0.2, _c(Color("ffc1d9"), a), 0.18 * s)
			_beret(ci, top, r, hat, a, false)
		"tac":
			var g := Color("ffcf3f")
			var pts := PackedVector2Array([top + Vector2(-r * 0.4, r * 0.06), top + Vector2(-r * 0.4, -r * 0.22),
				top + Vector2(-r * 0.2, -r * 0.06), top + Vector2(0, -r * 0.3), top + Vector2(r * 0.2, -r * 0.06),
				top + Vector2(r * 0.4, -r * 0.22), top + Vector2(r * 0.4, r * 0.06)])
			ci.draw_colored_polygon(pts, _c(g, a))
			for i in 3:
				ci.draw_circle(top + Vector2((i - 1) * r * 0.2, -r * 0.0), r * 0.04, _c([Color("ff4d6d"), Color("4dc3ff"), Color("6dff8a")][i], a))
		"silindir":
			ci.draw_rect(Rect2(top + Vector2(-r * 0.5, -r * 0.02), Vector2(r, r * 0.1)), _c(Color("23232c"), a))
			ci.draw_rect(Rect2(top + Vector2(-r * 0.3, -r * 0.55), Vector2(r * 0.6, r * 0.55)), _c(Color("23232c"), a))
			ci.draw_rect(Rect2(top + Vector2(-r * 0.3, -r * 0.14), Vector2(r * 0.6, r * 0.1)), _c(hat, a))
		"viking":
			for s in [-1.0, 1.0]:
				var horn := PackedVector2Array([top + Vector2(r * 0.34 * s, -r * 0.05), top + Vector2(r * 0.62 * s, -r * 0.5),
					top + Vector2(r * 0.46 * s, -r * 0.08)])
				ci.draw_colored_polygon(horn, _c(Color("f4efe6"), a))
			_half_disc(ci, top + Vector2(0, r * 0.04), r * 0.46, _c(Color("9aa3b5"), a), 0.9)
			ci.draw_rect(Rect2(top + Vector2(-r * 0.46, -r * 0.02), Vector2(r * 0.92, r * 0.1)), _c(Color("c9a227"), a))
		"geyik":
			for s in [-1.0, 1.0]:
				var b0 := top + Vector2(r * 0.22 * s, -r * 0.05)
				var b1 := top + Vector2(r * 0.42 * s, -r * 0.55)
				ci.draw_line(b0, b1, _c(Color("8a5a3c"), a), r * 0.07, true)
				ci.draw_line(b0.lerp(b1, 0.5), b0.lerp(b1, 0.5) + Vector2(r * 0.18 * s, -r * 0.1), _c(Color("8a5a3c"), a), r * 0.06, true)
			_beret(ci, top, r, hat, a, false)
			ci.draw_circle(face + Vector2(0, r * 0.13), r * 0.075, _c(Color("ff4d4d"), a))
		"korsan":
			var pts2 := PackedVector2Array([top + Vector2(-r * 0.62, r * 0.04), top + Vector2(-r * 0.3, -r * 0.42),
				top + Vector2(0, -r * 0.3), top + Vector2(r * 0.3, -r * 0.42), top + Vector2(r * 0.62, r * 0.04)])
			ci.draw_colored_polygon(pts2, _c(Color("23232c"), a))
			ci.draw_circle(top + Vector2(0, -r * 0.14), r * 0.08, _c(Color.WHITE, a))
		_:
			_beret(ci, top, r, hat, a, true)


static func _beret(ci: CanvasItem, top: Vector2, r: float, hat: Color, a: float, pompom: bool) -> void:
	_half_disc(ci, top + Vector2(0, r * 0.04), r * 0.5, _c(hat, a), 0.8)
	ci.draw_rect(Rect2(top + Vector2(-r * 0.5, -r * 0.02), Vector2(r, r * 0.13)), _c(hat.lightened(0.3), a))
	if pompom:
		ci.draw_circle(top + Vector2(0, -r * 0.42), r * 0.12, _c(Color.WHITE, a))

# ------------------------------------------------------------------ yetişkinler

static func _adult(ci: CanvasItem, c: Vector2, r: float, a: float, o: Dictionary) -> void:
	var coat: Color = o.coat
	var hair: Color = o.hair
	var face := c + Vector2(0, r * 0.06)
	# Ceket ve yaka; kravat
	_segment(ci, c, r, c.y + r * 0.6, _c(coat, a))
	var col := c + Vector2(0, r * 0.6)
	ci.draw_colored_polygon(PackedVector2Array([col + Vector2(-r * 0.26, -r * 0.04), col + Vector2(0, r * 0.2), col + Vector2(r * 0.26, -r * 0.04)]), _c(o.collar, a))
	if o.has("tie"):
		ci.draw_colored_polygon(PackedVector2Array([col + Vector2(-r * 0.06, r * 0.04), col + Vector2(r * 0.06, r * 0.04),
			col + Vector2(r * 0.08, r * 0.36), col + Vector2(0, r * 0.42), col + Vector2(-r * 0.08, r * 0.36)]), _c(o.tie, a))
	# Saç (topuz arkada ve tepede)
	if o.style == "topuz":
		ci.draw_circle(face + Vector2(0, -r * 0.5), r * 0.2, _c(hair, a))
		ci.draw_circle(face + Vector2(0, -r * 0.08), r * 0.5, _c(hair, a))
	else:
		for s in [-1.0, 1.0]:
			ci.draw_circle(face + Vector2(r * 0.4 * s, r * 0.0), r * 0.14, _c(hair, a))
	# Kulaklar ve yüz
	for s in [-1.0, 1.0]:
		ci.draw_circle(face + Vector2(r * 0.45 * s, r * 0.04), r * 0.08, _c(SKIN.darkened(0.04), a))
	_ellipse(ci, face + Vector2(0, r * 0.02), r * 0.43, r * 0.48, _c(SKIN, a))
	if o.style == "topuz":
		_half_disc(ci, face + Vector2(0, -r * 0.2), r * 0.42, _c(hair, a), 0.42)
	else:
		# Kel kafanın parıltısı
		_ellipse(ci, face + Vector2(-r * 0.14, -r * 0.32), r * 0.1, r * 0.05, _c(Color(1, 1, 1, 0.7), a), -0.4)
	# Gözler, kaşlar, yanaklar, burun
	for s in [-1.0, 1.0]:
		_eye(ci, face + Vector2(r * 0.16 * s, r * 0.0), r, a)
		ci.draw_line(face + Vector2(r * 0.08 * s, -r * 0.14), face + Vector2(r * 0.25 * s, -r * 0.12), _c(hair.darkened(0.3), a), r * 0.035, true)
		ci.draw_circle(face + Vector2(r * 0.28 * s, r * 0.18), r * 0.065, _c(Color(1.0, 0.55, 0.6, 0.5), a))
	ci.draw_circle(face + Vector2(0, r * 0.12), r * 0.055, _c(Color("ffab91"), a))
	if o.get("glasses", false):
		for s in [-1.0, 1.0]:
			ci.draw_arc(face + Vector2(r * 0.16 * s, r * 0.0), r * 0.12, 0.0, TAU, 24, _c(Color("2a2a33"), a), r * 0.03, true)
		ci.draw_line(face + Vector2(-r * 0.04, -r * 0.02), face + Vector2(r * 0.04, -r * 0.02), _c(Color("2a2a33"), a), r * 0.03)
	# Ağız (gülümseme) ve bıyık
	var mouth := PackedVector2Array()
	for i in 13:
		var t := PI * i / 12.0
		mouth.append(face + Vector2(0, r * 0.24) + Vector2(cos(t) * r * 0.1, sin(t) * r * 0.07))
	ci.draw_colored_polygon(mouth, _c(Color("7a2e2e"), a))
	if o.has("mustache"):
		for s in [-1.0, 1.0]:
			_ellipse(ci, face + Vector2(r * 0.1 * s, r * 0.2), r * 0.13, r * 0.055, _c(o.mustache, a), 0.3 * s)


## Buzun içinde: mavi buz örtüsü ve parlak çizgiler
static func _ice_cover(ci: CanvasItem, c: Vector2, r: float, a: float) -> void:
	ci.draw_circle(c, r, _c(Color(0.6, 0.85, 1.0, 0.5), a))
	ci.draw_line(c + Vector2(-r * 0.55, -r * 0.3), c + Vector2(-r * 0.25, -r * 0.62), _c(Color(1, 1, 1, 0.8), a), r * 0.07, true)
	ci.draw_line(c + Vector2(-r * 0.6, -r * 0.05), c + Vector2(-r * 0.45, -r * 0.2), _c(Color(1, 1, 1, 0.7), a), r * 0.05, true)
	for i in 5:
		var p := c + Vector2(cos(i * 1.7) * r * 0.75, sin(i * 1.7) * r * 0.75)
		for k in 3:
			var d := Vector2(cos(k * PI / 3.0), sin(k * PI / 3.0)) * r * 0.07
			ci.draw_line(p - d, p + d, _c(Color.WHITE, a * 0.85), 2.0)

# ------------------------------------------------------------------ kardan adamlar

static func _snow_face(ci: CanvasItem, f: Vector2, r: float, a: float, body: Color) -> void:
	ci.draw_circle(f + Vector2(r * 0.03, r * 0.04), r * 0.5, _c(body.darkened(0.1), a))
	ci.draw_circle(f, r * 0.49, _c(body, a))
	ci.draw_circle(f + Vector2(-r * 0.16, -r * 0.18), r * 0.14, _c(Color(1, 1, 1, 0.6), a))


static func _carrot(ci: CanvasItem, p: Vector2, r: float, a: float) -> void:
	var pts := PackedVector2Array([p + Vector2(-r * 0.03, -r * 0.06), p + Vector2(r * 0.4, r * 0.03), p + Vector2(-r * 0.03, r * 0.06)])
	ci.draw_colored_polygon(pts, _c(CARROT, a))
	ci.draw_line(p + Vector2(r * 0.1, -r * 0.03), p + Vector2(r * 0.1, r * 0.03), _c(CARROT.darkened(0.3), a), 2.0)


static func _pamuk(ci: CanvasItem, c: Vector2, r: float, a: float) -> void:
	var body := Color("fbfdff")
	_segment(ci, c, r, c.y + r * 0.6, _c(Color("eef5ff"), a))
	var f := c + Vector2(0, r * 0.06)
	_snow_face(ci, f, r, a, body)
	# Sarı atkı
	_ellipse(ci, c + Vector2(0, r * 0.6), r * 0.42, r * 0.12, _c(Color("ffc93c"), a))
	ci.draw_rect(Rect2(c + Vector2(r * 0.16, r * 0.62), Vector2(r * 0.16, r * 0.3)), _c(Color("ffc93c"), a))
	# Kömür gözler, pembe yanaklar, havuç burun, kömür gülümseme
	for s in [-1.0, 1.0]:
		ci.draw_circle(f + Vector2(r * 0.17 * s, -r * 0.03), r * 0.07, _c(COAL, a))
		ci.draw_circle(f + Vector2(r * 0.17 * s + r * 0.025, -r * 0.06), r * 0.025, _c(Color.WHITE, a))
		ci.draw_circle(f + Vector2(r * 0.3 * s, r * 0.14), r * 0.07, _c(Color(1.0, 0.55, 0.65, 0.5), a))
	_carrot(ci, f + Vector2(0, r * 0.09), r, a)
	for i in 5:
		var t := (i - 2) / 2.0
		ci.draw_circle(f + Vector2(t * r * 0.16, r * 0.3 - t * t * r * 0.07), r * 0.032, _c(COAL, a))
	# Yeşil bere
	var top := f + Vector2(0, -r * 0.3)
	ci.draw_set_transform(top, -0.18, Vector2.ONE)
	_half_disc(ci, Vector2(0, r * 0.04), r * 0.46, _c(Color("4cc37a"), a), 0.8)
	ci.draw_rect(Rect2(Vector2(-r * 0.46, -r * 0.02), Vector2(r * 0.92, r * 0.12)), _c(Color("8fe0ad"), a))
	ci.draw_circle(Vector2(0, -r * 0.38), r * 0.11, _c(Color.WHITE, a))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _profesor(ci: CanvasItem, c: Vector2, r: float, a: float) -> void:
	var body := Color("eaf6ff")
	# Lacivert pelerin, kırmızı papyon
	_segment(ci, c, r, c.y + r * 0.58, _c(Color("1d2f55"), a))
	var f := c + Vector2(0, r * 0.06)
	_snow_face(ci, f, r, a, body)
	var bow := c + Vector2(0, r * 0.62)
	for s in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([bow, bow + Vector2(r * 0.2 * s, -r * 0.1), bow + Vector2(r * 0.2 * s, r * 0.1)]), _c(Color("e84a4a"), a))
	ci.draw_circle(bow, r * 0.05, _c(Color("b83232"), a))
	# Gözlükler ve kızgın kaşlar
	for s in [-1.0, 1.0]:
		var e := f + Vector2(r * 0.17 * s, -r * 0.03)
		ci.draw_circle(e, r * 0.13, _c(Color(0.75, 0.92, 1.0, 0.45), a))
		ci.draw_circle(e, r * 0.055, _c(COAL, a))
		ci.draw_circle(e + Vector2(r * 0.02, -r * 0.025), r * 0.02, _c(Color.WHITE, a))
		ci.draw_arc(e, r * 0.13, 0.0, TAU, 28, _c(COAL, a), r * 0.035, true)
		ci.draw_line(e + Vector2(-r * 0.12 * s, -r * 0.24), e + Vector2(r * 0.1 * s, -r * 0.17), _c(COAL, a), r * 0.05, true)
	ci.draw_line(f + Vector2(-r * 0.04, -r * 0.05), f + Vector2(r * 0.04, -r * 0.05), _c(COAL, a), r * 0.03)
	_carrot(ci, f + Vector2(0, r * 0.1), r, a)
	# Gri bıyık
	for s in [-1.0, 1.0]:
		_ellipse(ci, f + Vector2(r * 0.1 * s, r * 0.2), r * 0.12, r * 0.05, _c(Color("b9c4d6"), a), -0.3 * s)
	# Kızgın ağız
	ci.draw_line(f + Vector2(-r * 0.1, r * 0.31), f + Vector2(r * 0.1, r * 0.29), _c(COAL, a), r * 0.035, true)
	# Mezuniyet kepi + püskül
	var top := f + Vector2(0, -r * 0.34)
	ci.draw_rect(Rect2(top + Vector2(-r * 0.3, -r * 0.04), Vector2(r * 0.6, r * 0.18)), _c(Color("1d2f55"), a))
	ci.draw_colored_polygon(PackedVector2Array([top + Vector2(-r * 0.62, -r * 0.08), top + Vector2(0, -r * 0.3),
		top + Vector2(r * 0.62, -r * 0.08), top + Vector2(0, r * 0.08)]), _c(Color("2a3f6b"), a))
	ci.draw_circle(top + Vector2(0, -r * 0.1), r * 0.04, _c(Color("ffcf3f"), a))
	ci.draw_line(top + Vector2(0, -r * 0.1), top + Vector2(r * 0.42, r * 0.02), _c(Color("ffcf3f"), a), r * 0.025)
	ci.draw_line(top + Vector2(r * 0.42, r * 0.02), top + Vector2(r * 0.42, r * 0.26), _c(Color("ffcf3f"), a), r * 0.05)


## Kar Kralı: altın taç, mor pelerin ve beyaz kürk yaka, çatık kaşlar
static func _kral(ci: CanvasItem, c: Vector2, r: float, a: float) -> void:
	_segment(ci, c, r, c.y + r * 0.56, _c(Color("8e2de2"), a))
	for i in 7:
		var x := -0.42 + i * 0.14
		ci.draw_circle(c + Vector2(r * x, r * 0.62), r * 0.09, _c(Color("fff3c4"), a))
	for i in 3:
		ci.draw_circle(c + Vector2(r * (-0.28 + i * 0.28), r * 0.66), r * 0.025, _c(Color("2a2a33"), a))
	var f := c + Vector2(0, r * 0.06)
	_snow_face(ci, f, r, a, Color("f2f6ff"))
	for s in [-1.0, 1.0]:
		ci.draw_circle(f + Vector2(r * 0.17 * s, -r * 0.02), r * 0.07, _c(COAL, a))
		ci.draw_circle(f + Vector2(r * 0.17 * s + r * 0.025, -r * 0.05), r * 0.024, _c(Color.WHITE, a))
		ci.draw_line(f + Vector2(r * 0.07 * s, -r * 0.13), f + Vector2(r * 0.29 * s, -r * 0.19), _c(COAL, a), r * 0.06, true)
	_carrot(ci, f + Vector2(0, r * 0.1), r, a)
	for i in 5:
		var t := (i - 2) / 2.0
		ci.draw_circle(f + Vector2(t * r * 0.15, r * 0.26 + t * t * r * 0.06), r * 0.03, _c(COAL, a))
	# Taç
	var top := f + Vector2(0, -r * 0.36)
	var gold := Color("ffcf3f")
	var crown := PackedVector2Array([top + Vector2(-r * 0.36, r * 0.06), top + Vector2(-r * 0.38, -r * 0.24),
		top + Vector2(-r * 0.2, -r * 0.08), top + Vector2(0, -r * 0.32), top + Vector2(r * 0.2, -r * 0.08),
		top + Vector2(r * 0.38, -r * 0.24), top + Vector2(r * 0.36, r * 0.06)])
	ci.draw_colored_polygon(crown, _c(gold, a))
	crown.append(crown[0])
	ci.draw_polyline(crown, _c(gold.darkened(0.35), a), 2.0, true)
	for i in 3:
		ci.draw_circle(top + Vector2(r * (-0.2 + i * 0.2), -r * 0.01), r * 0.045, _c([Color("ff3d6b"), Color("3dd2ff"), Color("6dff8a")][i], a))


## Kraliyet habercisi: tek gözlük, tüylü kırmızı silindir şapka, altın boru
static func _haberci(ci: CanvasItem, c: Vector2, r: float, a: float) -> void:
	_segment(ci, c, r, c.y + r * 0.6, _c(Color("c0392b"), a))
	ci.draw_rect(Rect2(c + Vector2(-r * 0.05, r * 0.6), Vector2(r * 0.1, r * 0.4)), _c(Color("ffcf3f"), a))
	var f := c + Vector2(0, r * 0.08)
	_snow_face(ci, f, r * 0.92, a, Color("f7faff"))
	for s in [-1.0, 1.0]:
		ci.draw_circle(f + Vector2(r * 0.15 * s, -r * 0.02), r * 0.06, _c(COAL, a))
	# Tek gözlük ve zinciri
	ci.draw_arc(f + Vector2(r * 0.15, -r * 0.02), r * 0.12, 0.0, TAU, 24, _c(Color("d4a017"), a), r * 0.035, true)
	ci.draw_line(f + Vector2(r * 0.25, r * 0.06), f + Vector2(r * 0.36, r * 0.42), _c(Color("d4a017"), a), 2.0, true)
	_carrot(ci, f + Vector2(0, r * 0.08), r * 0.9, a)
	# Kibirli "o" ağzı
	ci.draw_arc(f + Vector2(0, r * 0.26), r * 0.05, 0.0, TAU, 16, _c(COAL, a), r * 0.03, true)
	# Tüylü silindir şapka
	var top := f + Vector2(0, -r * 0.3)
	ci.draw_rect(Rect2(top + Vector2(-r * 0.42, -r * 0.02), Vector2(r * 0.84, r * 0.09)), _c(Color("8f1d1d"), a))
	ci.draw_rect(Rect2(top + Vector2(-r * 0.27, -r * 0.42), Vector2(r * 0.54, r * 0.42)), _c(Color("c0392b"), a))
	ci.draw_rect(Rect2(top + Vector2(-r * 0.27, -r * 0.12), Vector2(r * 0.54, r * 0.07)), _c(Color("ffcf3f"), a))
	var fe := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		fe.append(top + Vector2(r * (0.2 + 0.25 * t), -r * (0.35 + 0.35 * sin(t * 2.2))))
	ci.draw_polyline(fe, _c(Color.WHITE, a), r * 0.08, true)
	# Altın boru
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.62, r * 0.5), c + Vector2(-r * 0.3, r * 0.42),
		c + Vector2(-r * 0.3, r * 0.5), c + Vector2(-r * 0.62, r * 0.62)]), _c(Color("ffcf3f"), a))
