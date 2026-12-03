extends Control
## Főmenü + a fülke + festett utóeffekt. Telefonbarát téma (nagy gombok).

var booth: Booth
var menu: Control
var postfx: CanvasLayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = _make_theme()
	postfx = CanvasLayer.new()
	postfx.name = "PostFX"
	postfx.layer = 50
	var rect := ColorRect.new()
	rect.name = "Rect"
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/postfx.gdshader")
	rect.material = m
	postfx.add_child(rect)
	add_child(postfx)
	_build_rotate_notice()
	if GameState.lang_chosen:
		_show_menu()
	else:
		_show_language()  # első indulás: előbb a nyelv


## Weben (Android Chrome) az első érintésre teljes képernyő: eltűnik a címsor és a navigációs sáv.
## Telepítve (PWA, display: fullscreen) eleve teljes képernyő; a böngésző csak felhasználói
## műveletre engedi, ezért az első koppintásig várunk.
func _input(event: InputEvent) -> void:
	if not OS.has_feature("web") or not GameState.touch_enabled:
		return  # asztali gépen nem váltunk magától teljes képernyőre (egérrel ez csak zavar)
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


## Álló tájolásban Vida cetlije kéri az elfordítást (Safariban a tájolás nem zárolható).
func _build_rotate_notice() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var notice := ColorRect.new()
	notice.color = Color(0.02, 0.025, 0.025)
	notice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	notice.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(notice)
	var note := Control.new()  # papírcetli, kicsit ferdén
	note.position = Vector2(340, 200)
	note.size = Vector2(600, 320)
	note.pivot_offset = note.size / 2.0
	note.rotation = deg_to_rad(-3.0)
	note.draw.connect(func():
		note.draw_rect(Rect2(Vector2(8, 10), note.size), Color(0, 0, 0, 0.4))
		note.draw_rect(Rect2(Vector2.ZERO, note.size), Color(0.9, 0.87, 0.76))
		note.draw_circle(Vector2(note.size.x / 2.0, 18), 8, Color(0.7, 0.55, 0.25)))
	notice.add_child(note)
	var lbl := Label.new()
	lbl.text = tr("Fordítsd el, fiam,
így nem látod az ablakot.
– V. F.")
	lbl.position = Vector2(30, 40)
	lbl.size = Vector2(540, 260)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", Overlay.hand_font("vida"))
	lbl.add_theme_font_size_override("font_size", 46)
	lbl.add_theme_color_override("font_color", Color(0.15, 0.17, 0.3))
	note.add_child(lbl)
	notice.visible = false
	var fade: Array = [null]
	var update := func():
		# a valódi ablak számít: a játék belső mérete (keep) mindig 16:9
		var ws := DisplayServer.window_get_size()
		var want := ws.y > ws.x
		if want == (notice.visible and notice.modulate.a > 0.5):
			return
		if fade[0] and (fade[0] as Tween).is_valid():
			(fade[0] as Tween).kill()
		if want:
			notice.visible = true
		var tw := notice.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(notice, "modulate:a", 1.0 if want else 0.0, 0.2)
		if not want:
			tw.tween_callback(func(): notice.visible = false)
		fade[0] = tw
	notice.modulate.a = 0.0
	get_viewport().size_changed.connect(update)
	update.call()


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 28
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.16, 0.18, 0.15, 0.92)
	n.border_color = Color(0.5, 0.48, 0.38, 0.8)
	n.set_border_width_all(2)
	n.set_corner_radius_all(4)
	n.content_margin_left = 10
	n.content_margin_right = 10
	var h := n.duplicate()
	h.bg_color = Color(0.26, 0.28, 0.22, 0.95)
	var d := n.duplicate()
	d.bg_color = Color(0.1, 0.1, 0.1, 0.6)
	d.border_color = Color(0.3, 0.3, 0.3, 0.5)
	var p := n.duplicate()
	p.bg_color = Color(0.35, 0.33, 0.25, 0.95)
	t.set_stylebox("normal", "Button", n)
	t.set_stylebox("hover", "Button", h)
	t.set_stylebox("pressed", "Button", p)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "Button", d)
	t.set_color("font_color", "Button", Color(0.9, 0.87, 0.78))
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.5, 0.45))
	t.set_color("font_color", "Label", Color(0.9, 0.87, 0.78))
	return t


func _show_menu() -> void:
	get_tree().paused = false  # biztonsági háló: a főmenü soha ne induljon szüneteltetve
	if booth:
		booth.queue_free()
		booth = null
	Music.play("menu")
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://art/env/outside.jpg"):
		bg.texture = load("res://art/env/outside.jpg")
	bg.modulate = Color(0.55, 0.6, 0.6)
	menu.add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	var title := Label.new()
	title.text = "R2"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 150)
	title.add_theme_color_override("font_color", Color(0.85, 0.15, 0.12))
	box.add_child(title)
	var sub := Label.new()
	sub.text = tr("Hét éjszaka a 2-es átkelőn")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 36)
	box.add_child(sub)
	box.add_child(Control.new())
	if GameState.has_save():
		var cont := Button.new()
		cont.text = tr("Folytatás")
		cont.custom_minimum_size = Vector2(560, 84)
		cont.add_theme_font_size_override("font_size", 34)
		cont.pressed.connect(func():
			GameState.load_save()
			_start(false, true))
		box.add_child(cont)
		var load_btn := Button.new()
		load_btn.text = tr("Betöltés")
		load_btn.custom_minimum_size = Vector2(560, 84)
		load_btn.add_theme_font_size_override("font_size", 34)
		load_btn.pressed.connect(_show_load.bind(box))
		box.add_child(load_btn)
	var newg := Button.new()
	newg.text = tr("Új szolgálat")
	newg.custom_minimum_size = Vector2(560, 84)
	newg.add_theme_font_size_override("font_size", 36)
	newg.pressed.connect(func():
		GameState.reset()
		_start(true))
	box.add_child(newg)
	var warn := Label.new()
	warn.text = tr("Ne nézz a szemükbe.")
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn.add_theme_color_override("font_color", Color(0.65, 0.65, 0.6))
	warn.add_theme_font_size_override("font_size", 28)
	box.add_child(warn)
	var found: Array = GameState.endings_found()
	if found.size() > 0:
		var ends := Label.new()
		ends.text = tr("Befejezések: %d / %d") % [found.size(), GameState.endings.size()]
		ends.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ends.add_theme_font_size_override("font_size", 24)
		ends.add_theme_color_override("font_color", Color(0.75, 0.6, 0.4))
		box.add_child(ends)
	# a nyelv gomb a jobb felső sarokban: a lista alján (mentés + befejezések mellett) kicsúszna a képből
	var lang_btn := Button.new()
	lang_btn.text = tr("Nyelv")
	lang_btn.custom_minimum_size = Vector2(170, 60)
	lang_btn.add_theme_font_size_override("font_size", 24)
	lang_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	lang_btn.offset_left = -190
	lang_btn.offset_right = -20
	lang_btn.offset_top = 20
	lang_btn.offset_bottom = 80
	lang_btn.pressed.connect(_show_language)
	menu.add_child(lang_btn)


## Nyelvválasztó: az első induláskor a főmenü előtt, később a főmenü „Nyelv” gombjáról.
## A rendszer nyelvének megfelelő gomb van kiemelve (és fókuszban).
func _show_language() -> void:
	if menu:
		menu.queue_free()
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.025, 0.025)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)
	var title := Label.new()
	title.text = "R2"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 120)
	title.add_theme_color_override("font_color", Color(0.85, 0.15, 0.12))
	box.add_child(title)
	var sub := Label.new()
	# az első induláskor még nincs választott nyelv: ott (és csak ott) mindkét nyelven kérdezünk
	sub.text = tr("Válassz nyelvet") if GameState.lang_chosen else "Válassz nyelvet  ·  Choose your language"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 28)
	box.add_child(sub)
	box.add_child(Control.new())
	var suggested := GameState.lang if GameState.lang_chosen else GameState.system_lang()
	for l in [["hu", "Magyar"], ["en", "English"]]:
		var b := Button.new()
		b.text = l[1]
		b.custom_minimum_size = Vector2(520, 90)
		b.add_theme_font_size_override("font_size", 38)
		if l[0] == suggested:
			b.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
			b.call_deferred("grab_focus")
		b.pressed.connect(func():
			GameState.set_language(l[0])
			menu.queue_free()
			menu = null
			_show_menu())
		box.add_child(b)


## A négy mentési hely (automatikus + három kézi) a menü helyén.
func _show_load(box: VBoxContainer) -> void:
	for c in box.get_children():
		if c is Button:
			c.queue_free()
	var labels := {"auto": tr("Automatikus"), "1": tr("%s. hely") % "1", "2": tr("%s. hely") % "2", "3": tr("%s. hely") % "3"}
	for sl in GameState.SLOTS:
		var b := Button.new()
		b.text = "%s  ·  %s" % [labels[sl], GameState.slot_info(sl)]
		b.custom_minimum_size = Vector2(560, 72)
		b.add_theme_font_size_override("font_size", 26)
		b.disabled = not GameState.has_save(sl)
		b.pressed.connect(func():
			GameState.load_save(sl)
			_start(false, true))
		box.add_child(b)
	var back := Button.new()
	back.text = tr("Vissza")
	back.custom_minimum_size = Vector2(560, 64)
	back.add_theme_font_size_override("font_size", 26)
	back.pressed.connect(func():
		menu.queue_free()
		_show_menu())
	box.add_child(back)


func _start(is_new := false, resume := false) -> void:
	menu.queue_free()
	booth = Booth.new()
	add_child(booth)
	move_child(booth, 0)
	booth.game_over.connect(func(_id): _show_menu())
	booth.quit_to_menu.connect(_show_menu)
	if is_new:
		await booth.play_intro()
	booth.start_night(resume)
