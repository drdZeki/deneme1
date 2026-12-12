class_name MainMenu
extends Node3D
## Ana menü: arka planda okul bahçesi, el sallayan karakter, dönen kamera.
## Sayfalar: ana sayfa, gardırop (şapka/renk mağazası), hikâye defteri, nasıl oynanır, ayarlar.

signal play_pressed

var cam: Camera3D
var kid: KidModel
var kid_holder: Node3D
var ui: CanvasLayer
var root: Control
var _page: Control
var _stars_label: Label
var _t := 0.0
var _cam_mode := "orbit"
var _cheer_t := 3.0
var _try_hat := ""
var _ward_tab := "hat"
var _ward_grid: GridContainer
var _ward_info: Label
var _ward_buy: Button
var _title_nodes: Array[Control] = []
var _page_name := "home"

const CHAR_POS := Vector3(-2.2, 0, -8.5)


func _ready() -> void:
	World.build_environment(self)
	add_child(SchoolYard.new())
	cam = Camera3D.new()
	cam.fov = 45
	add_child(cam)
	var sf := World.build_snowfall(self, 200)
	sf.position = Vector3(0, 12, -8)
	kid_holder = Node3D.new()
	kid_holder.position = CHAR_POS
	add_child(kid_holder)
	_rebuild_kid()
	# Dost kardan adam ve küçük bir sahne
	var sm := SnowmanModel.new().configure({"angry": false, "hat": "bere", "hat_color": Color("4cc37a"), "scarf_color": Color("e84a4a")})
	sm.position = CHAR_POS + Vector3(-2.3, 0, -1.2)
	sm.rotation.y = deg_to_rad(200)
	add_child(sm)
	var sm2 := SnowmanModel.new().configure({"angry": true, "hat": "kova", "hat_color": Color("3a8dde")})
	sm2.position = Vector3(6.5, 0, -12.5)
	sm2.rotation.y = deg_to_rad(150)
	add_child(sm2)
	for i in 5:
		B.add(self, B.sphere_mesh(0.16, 10), B.mat(Color("f7fbff"), 0.8), CHAR_POS + Vector3(1.0 + (i % 3) * 0.33, 0.16 + (i / 3) * 0.27, 0.6))
	ui = CanvasLayer.new()
	add_child(ui)
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(root)
	_build_top_bar()
	_show_home()
	Sfx.play_music("music_menu")
	_update_camera(1.0)


func _rebuild_kid() -> void:
	if kid:
		kid.queue_free()
	var cfg := GameState.player_cfg()
	if _try_hat != "":
		cfg["hat_type"] = _try_hat
	kid = KidModel.new().configure(cfg)
	kid.rotation.y = PI + 0.35
	kid_holder.add_child(kid)
	kid.bounce(0.7)


func _process(delta: float) -> void:
	_t += delta
	_update_camera(delta)
	_cheer_t -= delta
	if _cheer_t <= 0.0:
		_cheer_t = randf_range(3.5, 6.0)
		kid.cheer = 1.0
		get_tree().create_timer(1.2).timeout.connect(func(): if is_instance_valid(kid): kid.cheer = 0.0)
	if _cam_mode == "wardrobe":
		kid_holder.rotation.y = sin(_t * 0.7) * 0.7
	else:
		kid_holder.rotation.y = lerp_angle(kid_holder.rotation.y, sin(_t * 0.5) * 0.3, 1.0 - exp(-3.0 * delta))
	for i in _title_nodes.size():
		var n := _title_nodes[i]
		if is_instance_valid(n):
			n.rotation = sin(_t * 1.6 + i * 1.3) * 0.035
			n.scale = Vector2.ONE * (1.0 + sin(_t * 2.2 + i) * 0.025)
	if _stars_label:
		_stars_label.text = str(GameState.stars)


func _update_camera(delta: float) -> void:
	var target_pos: Vector3
	var look: Vector3
	if _cam_mode == "wardrobe":
		target_pos = CHAR_POS + Vector3(2.4, 1.85, 4.9)
		look = CHAR_POS + Vector3(1.45, 0.85, 0)
	else:
		var a := sin(_t * 0.12) * 0.35
		target_pos = Vector3(sin(a) * 15.0 + 2.0, 5.5, -8.5 + cos(a) * 13.0)
		look = Vector3(2.0, 2.2, -13.0)
	var k := 1.0 - exp(-2.5 * delta)
	cam.position = cam.position.lerp(target_pos, k) if delta < 0.9 else target_pos
	var want := cam.global_transform.looking_at(look, Vector3.UP)
	cam.global_transform.basis = cam.global_transform.basis.slerp(want.basis, k if delta < 0.9 else 1.0).orthonormalized()

# ------------------------------------------------------------------ sayfalar

## Android geri tuşu: alt sayfadan ana sayfaya, ana sayfadan çıkış.
func on_back() -> void:
	if _page_name != "home":
		Sfx.play("click")
		_show_home()
	else:
		GameState.save_data()
		get_tree().quit()


func _clear_page() -> void:
	if _page:
		_page.queue_free()
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_page)
	_title_nodes.clear()


func _build_top_bar() -> void:
	var pill := PanelContainer.new()
	var st := UiKit.style(Color(0.1, 0.2, 0.45, 0.75), 30)
	st.content_margin_left = 64
	st.content_margin_right = 26
	pill.add_theme_stylebox_override("panel", st)
	pill.anchor_left = 1
	pill.anchor_right = 1
	pill.offset_left = -250
	pill.offset_right = -24
	pill.offset_top = 20
	pill.offset_bottom = 82
	root.add_child(pill)
	_stars_label = UiKit.label(str(GameState.stars), 36, Color("ffe27a"))
	pill.add_child(_stars_label)
	var star := Control.new()
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star.draw.connect(func(): UiKit.draw_star(star, Vector2(36, 31), 20, Color("ffcf3f"), Color("8a5a00")))
	pill.add_child(star)


func _show_home() -> void:
	_page_name = "home"
	_cam_mode = "orbit"
	_try_hat = ""
	_rebuild_kid()
	_clear_page()
	# Başlık
	var t1 := UiKit.label("KARTOPU", 120, Color.WHITE, Color("1d4f9a"), 26)
	var t2 := UiKit.label("SAVAŞI", 120, Color("bfe6ff"), Color("1d4f9a"), 26)
	for i in 2:
		var l: Label = [t1, t2][i]
		l.anchor_left = 0.0
		l.anchor_right = 0.0
		l.offset_left = 40 + i * 70
		l.offset_right = 40 + i * 70 + 640
		l.offset_top = 22 + i * 112
		l.offset_bottom = 22 + i * 112 + 140
		l.pivot_offset = Vector2(320, 70)
		_page.add_child(l)
		_title_nodes.append(l)
	var badge := PanelContainer.new()
	var bs := UiKit.style(Color("ff8a3d"), 22, Color.WHITE, 5)
	badge.add_theme_stylebox_override("panel", bs)
	badge.offset_left = 655
	badge.offset_top = 196
	badge.offset_right = 795
	badge.offset_bottom = 266
	badge.rotation = -0.18
	badge.add_child(UiKit.label("2.5D", 46, Color.WHITE, Color("b3521a"), 8))
	_page.add_child(badge)
	_title_nodes.append(badge)
	# Butonlar
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.anchor_left = 1
	v.anchor_right = 1
	v.anchor_top = 0.5
	v.anchor_bottom = 0.5
	v.offset_left = -440
	v.offset_right = -60
	v.offset_top = -205
	v.offset_bottom = 265
	_page.add_child(v)
	var play := UiKit.button("OYNA!", Color("4cc37a"), 64, 380)
	play.pressed.connect(func(): play_pressed.emit())
	v.add_child(play)
	var w := UiKit.button("GARDIROP", Color("b06ae0"), 38, 380)
	w.pressed.connect(_show_wardrobe)
	v.add_child(w)
	var st := UiKit.button("HİKÂYE", Color("ff6fae"), 38, 380)
	st.pressed.connect(_show_hikaye)
	v.add_child(st)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var help := UiKit.button("NASIL?", Color("ff8a3d"), 32, 183)
	help.pressed.connect(_show_help)
	h.add_child(help)
	var set := UiKit.button("AYARLAR", Color("3a8dde"), 32, 183)
	set.pressed.connect(_show_settings)
	h.add_child(set)
	for i in v.get_child_count():
		UiKit.pop(v.get_child(i) as Control, 0.1 + i * 0.08)
	# En iyi skor
	if GameState.best_score > 0:
		var best := UiKit.label("En iyi skor: %d   ·   En uzun: %d. teneffüs" % [GameState.best_score, GameState.best_wave], 30, Color.WHITE)
		best.anchor_top = 1
		best.anchor_bottom = 1
		best.anchor_right = 1
		best.offset_top = -70
		best.offset_bottom = -20
		_page.add_child(best)


func _show_wardrobe() -> void:
	_page_name = "wardrobe"
	_cam_mode = "wardrobe"
	_clear_page()
	var p := UiKit.panel(Color(1, 1, 1, 0.95))
	p.anchor_left = 1
	p.anchor_right = 1
	p.anchor_bottom = 1
	p.offset_left = -640
	p.offset_right = -24
	p.offset_top = 96
	p.offset_bottom = -24
	_page.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UiKit.label("GARDIROP", 56, Color("b06ae0"), Color.WHITE, 0))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(tabs)
	for tab in [["hat", "Şapka"], ["coat", "Mont"], ["scarf", "Atkı"], ["hatcol", "Bere Rengi"]]:
		var tb := UiKit.button(tab[1], Color("3a8dde") if _ward_tab != tab[0] else Color("ff8a3d"), 24, 120)
		var key: String = tab[0]
		tb.pressed.connect(func():
			_ward_tab = key
			_show_wardrobe())
		tabs.add_child(tb)
	_ward_grid = GridContainer.new()
	_ward_grid.columns = 4
	_ward_grid.add_theme_constant_override("h_separation", 10)
	_ward_grid.add_theme_constant_override("v_separation", 10)
	var gc := CenterContainer.new()
	gc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gc.add_child(_ward_grid)
	v.add_child(gc)
	_ward_info = UiKit.label("", 28, Color("1d2f55"), Color.WHITE, 0)
	v.add_child(_ward_info)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	_ward_buy = UiKit.button("", Color("4cc37a"), 30, 250)
	_ward_buy.visible = false
	_ward_buy.pressed.connect(_buy_hat)
	h.add_child(_ward_buy)
	var back := UiKit.button("GERİ", Color("3a8dde"), 30, 180)
	back.pressed.connect(_show_home)
	h.add_child(back)
	_fill_wardrobe()
	UiKit.pop(p)


func _fill_wardrobe() -> void:
	for c in _ward_grid.get_children():
		c.queue_free()
	_ward_buy.visible = false
	_ward_info.text = ""
	if _ward_tab == "hat":
		for h in KidModel.HATS:
			var owned: bool = h in GameState.owned_hats
			var sel: bool = GameState.hat == h and _try_hat == ""
			var tried: bool = _try_hat == h
			var col := Color("4cc37a") if sel else (Color("ff8a3d") if tried else (Color("8fa9d6") if owned else Color("9aa3b5")))
			var label := String(GameState.HAT_NAMES[h]).replace(" ", "\n")
			if not owned:
				label += "\n%d ★" % GameState.HAT_PRICES[h]
			var b := UiKit.button(label, col, 20, 128)
			b.custom_minimum_size = Vector2(128, 112)
			var hat_key: String = h
			b.pressed.connect(func(): _pick_hat(hat_key))
			_ward_grid.add_child(b)
		if _try_hat != "":
			var price: int = GameState.HAT_PRICES[_try_hat]
			_ward_info.text = "%s: %d yıldız (Sende: %d)" % [GameState.HAT_NAMES[_try_hat], price, GameState.stars]
			_ward_buy.text = "SATIN AL"
			_ward_buy.visible = true
		else:
			_ward_info.text = "Bir şapkaya dokun, dene!"
	else:
		var colors: Array = GameState.SCARF_COLORS if _ward_tab == "scarf" else GameState.COAT_COLORS
		var current: int = {"coat": GameState.coat_idx, "scarf": GameState.scarf_idx, "hatcol": GameState.hat_color_idx}[_ward_tab]
		for i in colors.size():
			var b := Button.new()
			b.custom_minimum_size = Vector2(110, 96)
			var sel := i == current
			b.add_theme_stylebox_override("normal", UiKit.style(colors[i], 24, Color("1d2f55") if sel else Color.WHITE, 8 if sel else 4))
			b.add_theme_stylebox_override("hover", UiKit.style(colors[i].lightened(0.1), 24, Color("1d2f55") if sel else Color.WHITE, 8 if sel else 4))
			b.add_theme_stylebox_override("pressed", UiKit.style(colors[i].darkened(0.1), 24, Color("1d2f55"), 8, 2))
			var idx := i
			b.pressed.connect(func(): _pick_color(idx))
			_ward_grid.add_child(b)
		_ward_info.text = "Bir renk seç!"


func _pick_hat(h: String) -> void:
	Sfx.play("click")
	if h in GameState.owned_hats:
		GameState.hat = h
		_try_hat = ""
		GameState.save_data()
		Sfx.play("powerup", 0.05, -6.0)
	else:
		_try_hat = h
	_rebuild_kid()
	_fill_wardrobe()


func _buy_hat() -> void:
	if _try_hat == "":
		return
	var price: int = GameState.HAT_PRICES[_try_hat]
	if GameState.stars < price:
		_ward_info.text = "Yıldızın yetmiyor! Oynayıp yıldız topla."
		Sfx.play("empty")
		var tw := _ward_buy.create_tween()
		for i in 4:
			tw.tween_property(_ward_buy, "position:x", _ward_buy.position.x + (8 if i % 2 == 0 else -8), 0.05)
		tw.tween_property(_ward_buy, "position:x", _ward_buy.position.x, 0.05)
		return
	GameState.stars -= price
	GameState.owned_hats.append(_try_hat)
	GameState.hat = _try_hat
	_try_hat = ""
	GameState.save_data()
	Sfx.play("win")
	_rebuild_kid()
	kid.cheer = 1.0
	_fill_wardrobe()
	_ward_info.text = "Yeni şapkan çok yakıştı!"


func _pick_color(i: int) -> void:
	match _ward_tab:
		"coat":
			GameState.coat_idx = i
		"scarf":
			GameState.scarf_idx = i
		"hatcol":
			GameState.hat_color_idx = i
	GameState.save_data()
	Sfx.play("pack", 0.1)
	_rebuild_kid()
	_fill_wardrobe()


func _show_help() -> void:
	_page_name = "help"
	_cam_mode = "orbit"
	_clear_page()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.add_child(center)
	var p := UiKit.panel()
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	v.add_child(UiKit.label("NASIL OYNANIR?", 54, Color("ff8a3d"), Color.WHITE, 0))
	var lines := [
		["Yürü", "Ekranın soluna dokun ve parmağını kaydır."],
		["At", "Kartopu tuşuna dokun: en yakın düşmana nişan alır."],
		["Dev atış", "Tuşu basılı tut, halka dolunca bırak!"],
		["Kay", "KAY tuşu: hızla kay, kardan adamları devir."],
		["Kar topla", "Dur ve bekle; ya da kürekli kar yığınına git."],
		["Dikkat", "Kırmızı halkalardan ve kayan penguenlerden kaç!"],
		["Ödüller", "Yıldız topla, gardıroptan yeni şapkalar al!"],
	]
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	for l in lines:
		var a := UiKit.label(l[0], 30, Color("3a8dde"), Color.WHITE, 0)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var b := UiKit.label(l[1], 28, Color("1d2f55"), Color.WHITE, 0)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		g.add_child(a)
		g.add_child(b)
	v.add_child(g)
	var back := UiKit.button("TAMAM", Color("4cc37a"), 34, 240)
	var bc := CenterContainer.new()
	bc.add_child(back)
	v.add_child(bc)
	back.pressed.connect(_show_home)
	UiKit.pop(p)


## Hikâye Defteri: oyunda izlenen sahneler burada açılır ve yeniden izlenir.
## Açılmamış sahneler kilitlidir ve nerede açılacaklarını söyler.
func _show_hikaye() -> void:
	_page_name = "hikaye"
	_cam_mode = "orbit"
	_clear_page()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.add_child(center)
	var p := UiKit.panel()
	var ps: StyleBoxFlat = p.get_theme_stylebox("panel")
	ps.content_margin_top = 22
	ps.content_margin_bottom = 26
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var opened := 0
	for sc in Story.BOOK:
		if GameState.story_was_seen(sc.id):
			opened += 1
	v.add_child(UiKit.label("HİKÂYE DEFTERİ", 52, Color("ff6fae"), Color.WHITE, 0))
	var sub := UiKit.label("Açılan sahneleri yeniden izle!   %d / %d" % [opened, Story.BOOK.size()], 24, Color("5a6a8a"), Color.WHITE, 0)
	v.add_child(sub)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for i in Story.BOOK.size():
		var card := _story_card(Story.BOOK[i], i + 1)
		g.add_child(card)
		UiKit.pop(card, 0.08 + i * 0.06)
	var back := UiKit.button("GERİ", Color("3a8dde"), 30, 220)
	var bc := CenterContainer.new()
	bc.add_child(back)
	v.add_child(bc)
	back.pressed.connect(_show_home)
	UiKit.pop(p)


## Defterdeki bir sahne kartı: sıra numarası, konuşanın portresi, ad, kısa anlatım, İZLE tuşu
func _story_card(sc: Dictionary, n: int) -> Control:
	var open := GameState.story_was_seen(sc.id)
	var col: Color = sc.color
	var card := PanelContainer.new()
	var cs := UiKit.style(col.lightened(0.82) if open else Color("e9edf3"), 24, col if open else Color("b9c3d3"), 4, 4)
	cs.content_margin_left = 12
	cs.content_margin_right = 14
	cs.content_margin_top = 8
	cs.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", cs)
	card.custom_minimum_size = Vector2(486, 100)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	card.add_child(h)
	# Portre (kilitliyse gri soru işareti)
	var pic := Control.new()
	pic.custom_minimum_size = Vector2(88, 88)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.draw.connect(func():
		var c := Vector2(44, 44)
		if open:
			Portraits.draw(pic, sc.who, c, 36.0, col, 1.0)
		else:
			pic.draw_circle(c, 44.0, Color("b9c3d3"))
			pic.draw_circle(c, 39.0, Color("d6dde8"))
			pic.draw_string(UiKit.font(), Vector2(0, 66), "?", HORIZONTAL_ALIGNMENT_CENTER, 88, 60, Color("8a96aa"))
		# Sıra numarası rozeti
		pic.draw_circle(Vector2(12, 12), 14.0, col if open else Color("8a96aa"))
		pic.draw_string(UiKit.font(), Vector2(0, 21), str(n), HORIZONTAL_ALIGNMENT_CENTER, 24, 22, Color.WHITE))
	h.add_child(pic)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 0)
	h.add_child(tv)
	var title := UiKit.label(sc.title if open else "???", 28, col.darkened(0.25) if open else Color("7a869a"), Color.WHITE, 0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tv.add_child(title)
	var desc := UiKit.label(sc.desc if open else sc.hint, 19, Color("4a5874") if open else Color("8a96aa"), Color.WHITE, 0)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(230, 0)
	desc.add_theme_constant_override("line_spacing", -7)
	tv.add_child(desc)
	var bc := CenterContainer.new()
	h.add_child(bc)
	if open:
		var watch := UiKit.button("İZLE", Color("4cc37a"), 26, 108)
		watch.custom_minimum_size = Vector2(108, 56)
		watch.pressed.connect(func():
			GameState.replay_story = sc.id
			play_pressed.emit())
		bc.add_child(watch)
	else:
		var lock := Control.new()
		lock.custom_minimum_size = Vector2(108, 56)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock.draw.connect(func():
			var c := Vector2(54, 30)
			lock.draw_arc(c + Vector2(0, -8), 11.0, PI, TAU, 16, Color("8a96aa"), 5.0, true)
			lock.draw_rect(Rect2(c + Vector2(-16, -8), Vector2(32, 26)), Color("8a96aa"))
			lock.draw_circle(c + Vector2(0, 4), 4.0, Color("e9edf3")))
		bc.add_child(lock)
	return card


## Test/kısayol: Ayarlar sayfasını ve görüntü penceresini açar (--page=gfx)
func _show_gfx() -> void:
	_show_settings()
	root.add_child(GfxPanel.new())


func _show_settings() -> void:
	_page_name = "settings"
	_cam_mode = "orbit"
	_clear_page()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.add_child(center)
	var p := UiKit.panel()
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UiKit.label("AYARLAR", 56, Color("3a8dde"), Color.WHITE, 0))
	var m := UiKit.button("", Color("b06ae0"), 28, 340)
	var s := UiKit.button("", Color("b06ae0"), 28, 340)
	var vb := UiKit.button("", Color("b06ae0"), 28, 340)
	var df := UiKit.button("", Color("3a8dde"), 28, 340)
	var refresh := func():
		df.text = "Zorluk: " + ("Kolay" if GameState.easy else "Normal")
		m.text = "Müzik: " + ("Açık" if GameState.music_on else "Kapalı")
		s.text = "Ses efektleri: " + ("Açık" if GameState.sfx_on else "Kapalı")
		vb.text = "Titreşim: " + ("Açık" if GameState.vibrate_on else "Kapalı")
	refresh.call()
	m.pressed.connect(func():
		Sfx.set_music_enabled(not GameState.music_on)
		GameState.save_data()
		refresh.call())
	s.pressed.connect(func():
		GameState.sfx_on = not GameState.sfx_on
		GameState.save_data()
		refresh.call())
	vb.pressed.connect(func():
		GameState.vibrate_on = not GameState.vibrate_on
		GameState.save_data()
		GameState.buzz(80)
		refresh.call())
	df.pressed.connect(func():
		GameState.easy = not GameState.easy
		GameState.save_data()
		refresh.call())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	grid.add_child(df)
	grid.add_child(m)
	grid.add_child(s)
	grid.add_child(vb)
	var tut := UiKit.button("İpuçlarını göster", Color("ff8a3d"), 28, 340)
	tut.pressed.connect(func():
		GameState.tutorial_done = false
		GameState.save_data()
		tut.text = "Tamam! Oyunda!")
	grid.add_child(tut)
	var perf := UiKit.button("", Color("2fb6a8"), 28, 340)
	var perf_txt := func():
		if is_instance_valid(perf):
			perf.text = "Göstergeler: " + ("Açık" if GameState.perf_overlay else "Kapalı")
	perf_txt.call()
	perf.pressed.connect(func():
		Gfx.set_overlay(not GameState.perf_overlay)
		perf_txt.call())
	grid.add_child(perf)
	var gfx := UiKit.button("GÖRÜNTÜ VE PERFORMANS", Color("2fb6a8"), 30, 694)
	gfx.pressed.connect(func():
		var gp := GfxPanel.new()
		gp.closed.connect(perf_txt)
		root.add_child(gp))
	v.add_child(gfx)
	var info := UiKit.label("", 20, Color("1d2f55"), Color.WHITE, 0)
	var info_txt := func():
		if is_instance_valid(info):
			info.text = "Görüntü kalitesi: " + Gfx.preset_label()
	info_txt.call()
	Gfx.changed.connect(info_txt)
	v.add_child(info)
	var back := UiKit.button("GERİ", Color("4cc37a"), 32, 400)
	back.pressed.connect(_show_home)
	var bc := CenterContainer.new()
	bc.add_child(back)
	v.add_child(bc)
	UiKit.pop(p)
