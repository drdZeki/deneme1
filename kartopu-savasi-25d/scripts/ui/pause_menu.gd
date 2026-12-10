class_name PauseMenu
extends Control
## Mola menüsü: devam et, yeniden başla, ana menü, müzik/ses açma-kapama.

signal resume
signal restart
signal to_menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.12, 0.3, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var p := UiKit.panel()
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	v.add_child(UiKit.label("MOLA", 70, Color("3a8dde"), Color.WHITE, 0))
	var b1 := UiKit.button("DEVAM ET", Color("4cc37a"), 40, 360)
	b1.pressed.connect(func(): resume.emit())
	v.add_child(b1)
	var b2 := UiKit.button("YENİDEN BAŞLA", Color("ff8a3d"), 34, 360)
	b2.pressed.connect(func(): restart.emit())
	v.add_child(b2)
	var b3 := UiKit.button("ANA MENÜ", Color("3a8dde"), 34, 360)
	b3.pressed.connect(func(): to_menu.emit())
	v.add_child(b3)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	var m := UiKit.button("", Color("b06ae0"), 26, 174)
	var s := UiKit.button("", Color("b06ae0"), 26, 174)
	var refresh := func():
		m.text = "Müzik: " + ("Açık" if GameState.music_on else "Kapalı")
		s.text = "Ses: " + ("Açık" if GameState.sfx_on else "Kapalı")
	refresh.call()
	m.pressed.connect(func():
		Sfx.set_music_enabled(not GameState.music_on)
		GameState.save_data()
		refresh.call())
	s.pressed.connect(func():
		GameState.sfx_on = not GameState.sfx_on
		GameState.save_data()
		refresh.call())
	h.add_child(m)
	h.add_child(s)
	var g := UiKit.button("Görüntü ve Performans", Color("2fb6a8"), 26, 360)
	g.pressed.connect(func(): get_parent().add_child(GfxPanel.new()))
	v.add_child(g)
	UiKit.pop(p)
