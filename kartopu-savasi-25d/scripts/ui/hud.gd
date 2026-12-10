class_name Hud
extends Control
## Oyun içi göstergeler: kalpler, skor, yıldızlar, teneffüs (dalga) ilerlemesi,
## kombo sayacı, güçlendirme süreleri, boss can barı, büyük duyuru yazıları, ipuçları.
## Okulun içinde: kurtarılan sınıf yıldızları, mini harita ve hedefi gösteren altın ok.

var game: Game

var _score_label: Label
var _stars_label: Label
var _wave_label: Label
var _banner: Label
var _banner_sub: Label
var _combo_label: Label
var _hint: Label
var _hint_panel: PanelContainer
var _pause_btn: Button
var _boss_label: Label

var _hp := 5
var _max_hp := 5
var _heart_pop := 0.0
var _star_pop := 0.0
var _hurt_flash := 0.0
var _shown_score := 0.0
var _combo_t := 0.0
var _banner_tw: Tween
var _hint_tw: Tween

const BUFF_INFO := {
	"triple": ["ÜÇLÜ", Color("ff8a3d")],
	"giant": ["DEV", Color("3a8dde")],
	"ice": ["BUZ", Color("38c8f0")],
	"speed": ["HIZ", Color("4cc37a")],
	"shield": ["KALKAN", Color("b06ae0")],
}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_score_label = UiKit.label("0", 44, Color.WHITE)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(_score_label, 1, 0, 1, 0, -430, 10, -120, 66)
	add_child(_score_label)
	_stars_label = UiKit.label("0", 34, Color("ffe27a"))
	_stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(_stars_label, 1, 0, 1, 0, -430, 64, -176, 108)
	add_child(_stars_label)

	_wave_label = UiKit.label("", 38, Color.WHITE)
	_place(_wave_label, 0.5, 0, 0.5, 0, -220, 2, 220, 54)
	add_child(_wave_label)
	_boss_label = UiKit.label("", 28, Color("fff3c4"), Color("5a1f7a"))
	_place(_boss_label, 0.5, 0, 0.5, 0, -220, 88, 220, 126)
	add_child(_boss_label)

	_banner = UiKit.label("", 92, Color.WHITE, Color("1d4f9a"), 18)
	_place(_banner, 0.5, 0.5, 0.5, 0.5, -640, -190, 640, -60)
	_banner.modulate.a = 0.0
	add_child(_banner)
	_banner_sub = UiKit.label("", 40, Color("fff6c9"), Color("1d4f9a"), 12)
	_place(_banner_sub, 0.5, 0.5, 0.5, 0.5, -640, -66, 640, -6)
	_banner_sub.modulate.a = 0.0
	add_child(_banner_sub)

	_combo_label = UiKit.label("", 52, Color("ffde3d"), Color("b33a1a"), 14)
	_place(_combo_label, 1, 0.5, 1, 0.5, -340, -170, -30, -96)
	_combo_label.modulate.a = 0.0
	add_child(_combo_label)

	_hint_panel = PanelContainer.new()
	var hs := UiKit.style(Color(0.1, 0.2, 0.4, 0.72), 26)
	hs.content_margin_left = 28
	hs.content_margin_right = 28
	_hint_panel.add_theme_stylebox_override("panel", hs)
	_place(_hint_panel, 0.5, 1, 0.5, 1, -430, -300, 430, -238)
	_hint_panel.modulate.a = 0.0
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint_panel)
	_hint = UiKit.label("", 32, Color.WHITE, Color(0, 0, 0, 0), 0)
	_hint_panel.add_child(_hint)

	_pause_btn = UiKit.button("II", Color("3a8dde"), 34, 76)
	_pause_btn.custom_minimum_size = Vector2(76, 76)
	_place(_pause_btn, 1, 0, 1, 0, -98, 14, -22, 90)
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.pressed.connect(func(): game.toggle_pause())
	add_child(_pause_btn)


func _place(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, orr: float, ob: float) -> void:
	c.anchor_left = al
	c.anchor_top = at
	c.anchor_right = ar
	c.anchor_bottom = ab
	c.offset_left = ol
	c.offset_top = ot
	c.offset_right = orr
	c.offset_bottom = ob


func bind(g: Game) -> void:
	game = g
	g.player.hp_changed.connect(_on_hp)
	_hp = g.player.hp
	_max_hp = g.player.max_hp


func _on_hp(hp: int, max_hp: int) -> void:
	if hp < _hp:
		_hurt_flash = 1.0
	_hp = hp
	_max_hp = max_hp
	_heart_pop = 1.0


func set_wave(n: int) -> void:
	_wave_label.text = "%d. TENEFFÜS" % n


func set_title(text: String) -> void:
	_wave_label.text = text


func stars_changed() -> void:
	_star_pop = 1.0


func banner(text: String, sub := "", color := Color.WHITE, hold := 1.8) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner_sub.text = sub
	_banner.pivot_offset = _banner.size * 0.5
	_banner_sub.pivot_offset = _banner_sub.size * 0.5
	if _banner_tw:
		_banner_tw.kill()
	_banner.scale = Vector2(0.3, 0.3)
	_banner_sub.scale = Vector2(0.6, 0.6)
	_banner_tw = create_tween()
	_banner_tw.tween_property(_banner, "modulate:a", 1.0, 0.15)
	_banner_tw.parallel().tween_property(_banner, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_banner_tw.parallel().tween_property(_banner_sub, "modulate:a", 1.0 if sub != "" else 0.0, 0.3).set_delay(0.15)
	_banner_tw.parallel().tween_property(_banner_sub, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.15)
	_banner_tw.tween_interval(hold)
	_banner_tw.tween_property(_banner, "modulate:a", 0.0, 0.35)
	_banner_tw.parallel().tween_property(_banner_sub, "modulate:a", 0.0, 0.35)


func combo(n: int) -> void:
	if n < 2:
		return
	_combo_label.text = "x%d KOMBO" % n
	_combo_label.pivot_offset = _combo_label.size * 0.5
	_combo_label.modulate.a = 1.0
	_combo_label.scale = Vector2(1.35, 1.35)
	var tw := create_tween()
	tw.tween_property(_combo_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_combo_t = 2.5


func hint(text: String, dur := 4.0) -> void:
	_hint.text = text
	if _hint_tw:
		_hint_tw.kill()
	_hint_tw = create_tween()
	_hint_tw.tween_property(_hint_panel, "modulate:a", 1.0, 0.25)
	_hint_tw.tween_interval(dur)
	_hint_tw.tween_property(_hint_panel, "modulate:a", 0.0, 0.4)


func _process(delta: float) -> void:
	if game == null:
		return
	_heart_pop = maxf(_heart_pop - delta * 3.0, 0.0)
	_star_pop = maxf(_star_pop - delta * 4.0, 0.0)
	_hurt_flash = maxf(_hurt_flash - delta * 1.6, 0.0)
	_shown_score = lerpf(_shown_score, float(game.score), 1.0 - exp(-10.0 * delta))
	if absf(_shown_score - game.score) < 1.0:
		_shown_score = game.score
	_score_label.text = "%d" % int(round(_shown_score))
	_stars_label.text = "%d" % game.stars_run
	_stars_label.scale = Vector2.ONE * (1.0 + _star_pop * 0.25)
	_stars_label.pivot_offset = Vector2(_stars_label.size.x, _stars_label.size.y * 0.5)
	if _combo_t > 0.0:
		_combo_t -= delta
		if _combo_t <= 0.6:
			_combo_label.modulate.a = maxf(_combo_t / 0.6, 0.0)
	var boss := game.boss
	_boss_label.text = (boss as BossEnemy).title if boss != null and is_instance_valid(boss) and boss.alive and boss is BossEnemy else ""
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	# Darbe anında kenarlarda buz/kırmızı parlama
	if _hurt_flash > 0.0:
		var a := _hurt_flash * 0.5
		for i in 6:
			var w := 18.0 + i * 16.0
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.35, 0.4, a * (1.0 - i / 6.0) * 0.5), false, w)
	# Kalpler
	for i in _max_hp:
		var c := Vector2(48 + i * 62, 50)
		var s := 46.0
		if i == _hp - 1:
			s *= 1.0 + _heart_pop * 0.35
		var col := Color("ff4d5e") if i < _hp else Color(0.55, 0.62, 0.75, 0.7)
		UiKit.draw_heart(self, c, s, col, Color("1d2f55"))
	# Güçlendirme süreleri
	var bx := 22.0
	for k in game.player.buffs:
		if not BUFF_INFO.has(k):
			continue
		var info: Array = BUFF_INFO[k]
		var r := Rect2(bx, 92, 118, 40)
		draw_rect(r, Color(info[1], 0.9), true)
		var tmax := 30.0 if k == "shield" else 12.0
		var frac := clampf(game.player.buffs[k] / tmax, 0.0, 1.0)
		draw_rect(Rect2(r.position + Vector2(0, 34), Vector2(r.size.x * frac, 6)), Color.WHITE, true)
		draw_string(UiKit.font(), r.position + Vector2(0, 30), info[0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, Color.WHITE)
		bx += 128.0
	# Yıldız ikonu (skorun yanında)
	var sp := Vector2(size.x - 148, 86)
	UiKit.draw_star(self, sp, 18.0 * (1.0 + _star_pop * 0.3), Color("ffcf3f"), Color("8a5a00"))
	var school: SchoolInterior = game.school if game.mode == "school" and is_instance_valid(game.school) else null
	if school != null and school.active_room.is_empty():
		_draw_school_progress(school)
	else:
		# Teneffüs (ya da sınıf savaşı) ilerleme çubuğu
		var total := maxi(game.wave_total, 1)
		var done := clampf(float(game.wave_killed) / total, 0.0, 1.0)
		var bar := Rect2(size.x * 0.5 - 150, 58, 300, 18)
		draw_rect(bar.grow(3), Color("1d2f55"), true)
		draw_rect(bar, Color(1, 1, 1, 0.35), true)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * done, bar.size.y)), Color("7fd6ff"), true)
	if school != null and game.state != "over":
		_draw_minimap(school)
	# Boss can barı
	var boss := game.boss
	if boss != null and is_instance_valid(boss) and boss.alive:
		var bb := Rect2(size.x * 0.5 - 260, 128, 520, 26)
		draw_rect(bb.grow(4), Color("2a0f3d"), true)
		draw_rect(bb, Color(0.3, 0.1, 0.4, 0.8), true)
		draw_rect(Rect2(bb.position, Vector2(bb.size.x * clampf(float(boss.hp) / boss.max_hp, 0, 1), bb.size.y)), Color("c86bff"), true)
	_draw_offscreen_arrows()
	_draw_goal_arrow()


## Okulda: 5 sınıf yıldızı + profesör tacı (kurtarılanlar altın renginde)
func _draw_school_progress(school: SchoolInterior) -> void:
	var n := SchoolInterior.FIGHT_ROOMS.size()
	var gap := 46.0
	var x0 := size.x * 0.5 - gap * n * 0.5
	for i in n:
		var r := school.room_by_id(SchoolInterior.FIGHT_ROOMS[i])
		var done: bool = r.get("cleared", false)
		var c := Vector2(x0 + gap * i + gap * 0.5 - 18, 72)
		UiKit.draw_star(self, c, 17.0, Color("ffcf3f") if done else Color(0.62, 0.72, 0.88, 0.85), Color("8a5a00") if done else Color("1d2f55"))
	# Profesör: taç
	var cc := Vector2(x0 + gap * n + 8, 72)
	var won := school.boss_beaten
	var col := Color("ffcf3f") if won else (Color("c86bff") if school.cleared_count() >= n else Color(0.62, 0.72, 0.88, 0.85))
	var crown := PackedVector2Array([cc + Vector2(-17, 12), cc + Vector2(-17, -8), cc + Vector2(-8, 2), cc + Vector2(0, -14), cc + Vector2(8, 2), cc + Vector2(17, -8), cc + Vector2(17, 12)])
	draw_colored_polygon(crown, col)
	crown.append(crown[0])
	draw_polyline(crown, Color("1d2f55"), 3.0, true)


## Okulun mini haritası (sol üstte): sınıflar, koridor, oyuncu, düşmanlar ve hedef
func _draw_minimap(school: SchoolInterior) -> void:
	var world := school.play_rect
	var k := 4.0
	var origin := Vector2(20, 144)
	var frame := Rect2(origin, world.size * k)
	draw_rect(frame.grow(7), Color(0.06, 0.1, 0.22, 0.62), true)
	draw_rect(frame.grow(7), Color(1, 1, 1, 0.5), false, 2.0)
	var to_map := func(p: Vector3) -> Vector2:
		return origin + (Vector2(p.x, p.z) - world.position) * k
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	# Koridor
	var cr := school.corridor_rect
	draw_rect(Rect2(origin + (cr.position - world.position) * k, cr.size * k), Color(0.97, 0.93, 0.84, 0.75), true)
	for r in school.rooms:
		var rr: Rect2 = r.rect
		var box := Rect2(origin + (rr.position - world.position) * k, rr.size * k).grow(-1.5)
		var cols: Array = r.cols
		var c: Color
		if not r.fight or r.cleared:
			c = (cols[1] as Color).lerp(Color.WHITE, 0.35)
		else:
			c = Color("9fd8ff") # donmuş
		if r.id == "spor" and not r.cleared and school.cleared_count() < SchoolInterior.FIGHT_ROOMS.size():
			c = Color("7fa9d6")
		draw_rect(box, Color(c, 0.85), true)
		if school.active_room.get("id", "") == r.id:
			draw_rect(box, Color(1.0, 0.3, 0.3, 0.5 + 0.5 * pulse), false, 3.0)
		if r.fight:
			var cen := box.get_center()
			if r.id == "spor":
				if r.cleared:
					UiKit.draw_star(self, cen, 9.0, Color("ffcf3f"), Color("8a5a00"))
				else:
					draw_circle(cen, 6.0, Color("c86bff"))
			else:
				UiKit.draw_star(self, cen, 8.0, Color("ffcf3f") if r.cleared else Color(1, 1, 1, 0.55), Color("8a5a00") if r.cleared else Color("1d2f55"))
	# Çıkış
	var ex: Vector2 = to_map.call(school.exit_point)
	draw_rect(Rect2(ex + Vector2(-7, -3), Vector2(14, 6)), Color("4cc37a"), true)
	# Düşmanlar
	for n in game.enemies:
		if is_instance_valid(n) and (n as Enemy).alive:
			draw_circle(to_map.call(n.global_position), 3.2 if n != game.boss else 5.5, Color("ff4d5e") if n != game.boss else Color("c86bff"))
	# Hedef
	var goal: Variant = school.goal_point()
	if goal != null:
		var gp: Vector2 = to_map.call(goal)
		draw_arc(gp, 6.0 + pulse * 3.0, 0, TAU, 20, Color("ffcf3f"), 3.0, true)
	# Oyuncu (bakış yönüyle)
	var pp: Vector2 = to_map.call(game.player.global_position)
	var f := Vector2(game.player.facing.x, game.player.facing.z)
	if f.length() < 0.1:
		f = Vector2(0, -1)
	f = f.normalized()
	var side := Vector2(-f.y, f.x)
	draw_colored_polygon(PackedVector2Array([pp + f * 9.0, pp - f * 4.0 + side * 5.5, pp - f * 4.0 - side * 5.5]), Color.WHITE)
	draw_circle(pp, 4.0, Color("3a8dde"))


## Ekranın kenarında altın ok: gidilecek yer (sınıf kapısı, spor salonu, okulun kapısı)
func _draw_goal_arrow() -> void:
	if game.state in ["over", "transition"] or game.map == null:
		return
	var goal: Variant = game.map.goal_point()
	if goal == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var wp: Vector3 = goal + Vector3(0, 1.0, 0)
	var sp := cam.unproject_position(wp)
	var behind := cam.is_position_behind(wp)
	if not behind and Rect2(Vector2(60, 140), size - Vector2(120, 200)).has_point(sp):
		return
	var center := Vector2(size.x * 0.5, size.y * 0.55)
	var inset := Rect2(Vector2(70, 150), Vector2(size.x - 140, size.y - 210))
	var dir := sp - center
	if behind:
		dir = -dir
	if dir.length() < 1.0:
		return
	dir = dir.normalized()
	var tx := INF
	var ty := INF
	if absf(dir.x) > 0.001:
		tx = ((inset.end.x if dir.x > 0 else inset.position.x) - center.x) / dir.x
	if absf(dir.y) > 0.001:
		ty = ((inset.end.y if dir.y > 0 else inset.position.y) - center.y) / dir.y
	var bob := sin(Time.get_ticks_msec() * 0.009) * 6.0
	var p := center + dir * (minf(tx, ty) + bob)
	# Mini haritanın üstüne binmesin
	if game.mode == "school" and Rect2(0, 110, 290, 200).has_point(p):
		p = Vector2(maxf(p.x, 300.0), p.y) if absf(dir.x) > absf(dir.y) else Vector2(p.x, 320.0)
	var s := 34.0
	var perp := Vector2(-dir.y, dir.x)
	var tip := p + dir * s
	var pts := PackedVector2Array([tip, p - dir * s * 0.3 + perp * s * 0.8, p - dir * s * 0.3 - perp * s * 0.8])
	draw_colored_polygon(pts, Color("ffcf3f"))
	pts.append(tip)
	draw_polyline(pts, Color("8a5a00"), 4.0, true)
	UiKit.draw_star(self, p - dir * s * 0.75, 15.0, Color.WHITE, Color("8a5a00"))


## Ekran dışındaki düşmanları kenarda küçük oklarla gösterir (nereden geleceğini bil diye).
func _draw_offscreen_arrows() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or game.state == "over":
		return
	var w := size.x
	var h := size.y
	var center := Vector2(w * 0.5, h * 0.55)
	var inset := Rect2(Vector2(46, 120), Vector2(w - 92, h - 166))
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
	for n in game.enemies:
		if not is_instance_valid(n):
			continue
		var e := n as Enemy
		if e == null or not e.alive:
			continue
		var wp: Vector3 = e.global_position + Vector3(0, 1.0, 0)
		var sp := cam.unproject_position(wp)
		var behind := cam.is_position_behind(wp)
		if not behind and Rect2(Vector2(-10, -10), size + Vector2(20, 20)).has_point(sp):
			continue
		var dir := sp - center
		if behind:
			dir = -dir
		if dir.length() < 1.0:
			continue
		dir = dir.normalized()
		# Merkezden çıkan ışının iç dikdörtgenle kesiştiği nokta
		var tx := INF
		var ty := INF
		if absf(dir.x) > 0.001:
			tx = ((inset.end.x if dir.x > 0 else inset.position.x) - center.x) / dir.x
		if absf(dir.y) > 0.001:
			ty = ((inset.end.y if dir.y > 0 else inset.position.y) - center.y) / dir.y
		var p := center + dir * minf(tx, ty)
		var is_boss := e.kind == "boss"
		var col := Color("c86bff") if is_boss else Color("ff5a5a")
		var s := (30.0 if is_boss else 21.0) * pulse
		var perp := Vector2(-dir.y, dir.x)
		var tip := p + dir * s
		var pts := PackedVector2Array([tip, p - dir * s * 0.45 + perp * s * 0.75, p - dir * s * 0.45 - perp * s * 0.75])
		draw_colored_polygon(pts, Color(col, 0.9))
		pts.append(tip)
		draw_polyline(pts, Color(1, 1, 1, 0.9), 3.0, true)
		draw_circle(p - dir * s * 0.9, s * 0.32, Color(col, 0.9))
