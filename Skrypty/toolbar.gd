extends Control

const UI = preload("res://Skrypty/ui_style.gd")
var game
var links: Array[Button] = []
var status: Label
var hint: Label
var save_button: Button
var load_button: Button
var dialog := ConfirmationDialog.new()
var notice := Label.new()
var timeout := Timer.new()
var loading := false
var vacancies: Label
var stats := Panel.new()
var dock := HBoxContainer.new()
var gear: Button
var controls := AcceptDialog.new()
var effects_slider: HSlider
var office_slider: HSlider
var audio_changed := false
var access := preload("res://Skrypty/desk_access_overlay.gd").new()


func setup(scene) -> void:
	game = scene
	add_child(access)
	add_child(stats)
	stats.position = Vector2(6, 6)
	stats.size = Vector2(162, 58)
	UI.panel(stats)
	status = UI.label(stats, "", 20, UI.DEEP)
	status.position = Vector2(12, 6)
	vacancies = UI.label(stats, "", 20, Color("75ff8e"))
	vacancies.position = Vector2(12, 28)
	stats.tooltip_text = "Zatrudnieni / stanowiska. Osoba na przerwie nadal zajmuje etat."
	gear = _tool(self, "gear", "Sterowanie i dźwięk", _show_controls)
	gear.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	gear.position = Vector2(size.x - 62, 6)

	add_child(dock)
	dock.add_theme_constant_override("separation", 0)
	dock.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	dock.offset_left = -324
	dock.offset_right = 324
	dock.offset_top = -62
	dock.offset_bottom = -6
	links.resize(3)
	links[1] = _tool(dock, "build", "Budowa  [B]", _switch.bind(1))
	links[0] = _tool(dock, "office", "Biuro  [Esc]", _switch.bind(0))
	links[2] = _tool(dock, "team", "Zespół  [V]", _switch.bind(2))
	save_button = _tool(dock, "save", "Zapisz biuro  [Ctrl+S]", request_save)
	load_button = _tool(dock, "load", "Wczytaj biuro  [Ctrl+L]", request_load)
	var reset := _tool(dock, "reset", "Wyśrodkuj widok", game.camera.reset_view)
	reset.pressed.connect(game.sfx.play.bind(&"click"))
	hint = UI.label(dock, "", 20, UI.TEXT)
	hint.custom_minimum_size = Vector2(312, 0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = MOUSE_FILTER_STOP
	hint.add_theme_stylebox_override("normal", UI.box(UI.BLUE, UI.DEEP, 5, 3))

	add_child(controls)
	controls.title = "Sterowanie i dźwięk"
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	controls.add_child(body)
	UI.label(body, "Biuro    PPM przesuwa widok, kółko zmienia zoom\nB    Budowa               V    Zespół\nLPM    Podgląd, potem ustawienie mebla\nR    Odbicie mebla        PPM    Menu mebla\n!    Biurko bez dojścia. Zostaw wolny bok.\nEsc    Wróć do biura\nCtrl+S    Zapisz          Ctrl+L    Wczytaj\n\nDymki nad biurkami\nBateria    Niska energia, daj przerwę\nSmutna buźka    Szczęście poniżej 40\nRoślina    Popraw komfort stanowiska\nSerce    Komfort wzrósł do 70 lub więcej", 20)
	UI.label(body, "Głośność", 20, UI.GOLD)
	effects_slider = _audio_slider(body, "Efekty", game.sfx.effects_volume, game.sfx.set_effects_volume)
	office_slider = _audio_slider(body, "Tło biura", game.sfx.office_volume, game.sfx.set_office_volume)
	effects_slider.drag_ended.connect(func(changed):
		if changed:
			game.sfx.play(&"open"))
	controls.visibility_changed.connect(_on_controls_visibility_changed)
	controls.ok_button_text = "Zamknij"
	add_child(dialog)
	dialog.confirmed.connect(_confirm)
	dialog.canceled.connect(game.sfx.play.bind(&"close"))
	dialog.about_to_popup.connect(game.sfx.play.bind(&"click"))
	dialog.cancel_button_text = "Anuluj"
	for window in [dialog, controls]:
		_style_window(window)
	UI.button(dialog.get_cancel_button(), UI.TILE, UI.TEXT)
	for button in [dialog.get_cancel_button(), dialog.get_ok_button(), controls.get_ok_button()]:
		for state in ["normal", "hover", "pressed"]:
			var style: StyleBox = button.get_theme_stylebox(state)
			style.set_content_margin_all(8)
			style.content_margin_left = 28
			style.content_margin_right = 28
	add_child(notice)
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice.set_anchors_preset(Control.PRESET_CENTER_TOP)
	notice.position = Vector2((size.x - 420.0) / 2.0, 12)
	notice.size = Vector2(420, 42)
	notice.add_theme_stylebox_override("normal", UI.box(UI.BLUE, UI.SKY))
	UI.font(notice, 20, UI.TEXT)
	notice.hide()
	add_child(timeout)
	timeout.one_shot = true
	timeout.timeout.connect(notice.hide)
	var popup: PopupMenu = scene.furniture_menu
	popup.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var background := UI.box(UI.PANEL, UI.EDGE)
	background.set_content_margin_all(10)
	popup.add_theme_stylebox_override("panel", background)
	popup.add_theme_color_override("font_color", UI.TEXT)
	popup.add_theme_color_override("font_separator_color", UI.GOLD)
	popup.add_theme_color_override("font_disabled_color", Color("899ec0"))
	popup.add_theme_font_override("font_separator", UI.PixelFont.get_font())
	popup.add_theme_font_size_override("font_separator_size", 20)
	popup.add_theme_font_override("font", UI.PixelFont.get_font())
	popup.add_theme_font_size_override("font_size", 20)
	popup.add_theme_stylebox_override("hover", UI.box(UI.TILE))
	popup.add_theme_constant_override("v_separation", 13)
	popup.add_theme_color_override("font_hover_color", UI.SKY)
	refresh()


func _style_window(window: AcceptDialog) -> void:
	window.min_size = Vector2i(462, 130)
	var frame := UI.box(UI.PANEL, UI.EDGE)
	frame.set_content_margin_all(18)
	window.add_theme_stylebox_override("panel", frame)
	window.add_theme_font_override("title_font", UI.PixelFont.get_font())
	window.add_theme_font_size_override("title_font_size", 20)
	UI.font(window.get_label(), 20, UI.TEXT)
	UI.button(window.get_ok_button(), UI.SKY, UI.DEEP)
	var title_bar := window.get_theme_stylebox("embedded_border", "Window").duplicate() as StyleBoxFlat
	if title_bar:
		title_bar.bg_color = UI.TILE
		window.add_theme_stylebox_override("embedded_border", title_bar)
		window.add_theme_stylebox_override("embedded_unfocused_border", title_bar)


func _audio_slider(parent: Control, title: String, initial: int, change: Callable) -> HSlider:
	var row := UI.row(parent, 12)
	UI.label(row, title, 20).custom_minimum_size.x = 130
	var slider := HSlider.new()
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(220, 28)
	slider.value = initial
	slider.tooltip_text = "Ustaw 0%, żeby wyciszyć"
	slider.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var track := UI.box(UI.DEEP, UI.EDGE)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_icon_override("grabber", UI.icon("slider", UI.SKY))
	slider.add_theme_icon_override("grabber_highlight", UI.icon("slider", UI.GOLD))
	slider.add_theme_stylebox_override("grabber_area", UI.box(UI.SKY, UI.DEEP))
	slider.add_theme_stylebox_override("grabber_area_highlight", UI.box(UI.GOLD, UI.DEEP))
	row.add_child(slider)
	var percent := UI.label(row, "%d%%" % initial, 20, UI.SKY)
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percent.custom_minimum_size.x = 62
	slider.value_changed.connect(func(value):
		change.call(roundi(value))
		percent.text = "%d%%" % roundi(value)
		audio_changed = true)
	return slider


func _on_controls_visibility_changed() -> void:
	if controls.visible:
		game.sfx.play(&"open")
		return
	game.sfx.play(&"close")
	if audio_changed:
		audio_changed = game.sfx.save_settings() != OK
		if audio_changed:
			push_warning("Nie udało się zapisać ustawień dźwięku.")


func _show_controls() -> void:
	notice.hide()
	controls.popup_centered()


func _tool(parent: Node, kind: String, title: String, action: Callable) -> Button:
	var b := UI.action(parent, "", 56, 56)
	b.name = kind.capitalize()
	b.icon = UI.icon(kind, UI.TEXT, 3)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = title
	b.pressed.connect(action)
	_style_tool(b, false)
	return b


func _style_tool(b: Button, active: bool) -> void:
	UI.button(b, UI.BLUE)
	var normal := UI.box(UI.TILE if active else UI.BLUE, UI.GOLD if active else UI.DEEP, 6, 3)
	b.add_theme_stylebox_override("normal", normal)


func _switch(i: int) -> void:
	game._set_views(i == 1, i == 2)


func refresh() -> void:
	if not game:
		return
	access.refresh(game)
	notice.position.y = 72.0 if access.visible and access.banner.visible else 12.0
	var mode := 1 if not game.can_open_build_view else (2 if not game.can_open_emplyee_view else 0)
	if game.picker.visible:
		mode = 2
	for control in [stats, gear, dock]:
		control.visible = not game.workers.visible
	for i in links.size():
		var active := i == mode
		if links[i].get_meta("active", false) != active:
			links[i].set_meta("active", active)
			_style_tool(links[i], active)
	load_button.disabled = not game.storage.exists()
	load_button.tooltip_text = "Wczytaj biuro  [Ctrl+L]" if not load_button.disabled else "Nie ma jeszcze zapisu"
	status.text = "Zespół  %d/%d" % [WorkerManager.employees.size(), WorkerManager.workplace_capacity]
	vacancies.text = "Wolne etaty  %d" % WorkerManager.free_workers
	if game.picker.visible:
		hint.text = "LPM  Przypisz do biurka\nPPM lub Esc  Wróć do karty"
	elif mode == 0:
		hint.text = "B  Budowa     V  Zespół\nPPM  Przesuń widok"
		if game.placed_furniture.is_empty():
			hint.text = "B  Otwórz budowę\nPostaw pierwsze biurko"
	elif game.object:
		hint.text = "R  Odbij   Esc  Anuluj\nLPM  Zatwierdź"
		if not access.newly_closed.is_empty():
			hint.text = "LPM  Postaw mimo to\nEsc  Anuluj"
		elif game.targetCell and not game.isValid:
			hint.text = "Brak miejsca\nWybierz inne pole"
	elif CatalogManager.selected_furniture:
		hint.text = "LPM  Podgląd na polu\nPPM  Edytuj mebel"
	else:
		hint.text = "Wybierz mebel z katalogu\nPPM  Edytuj mebel"


func request_save() -> void:
	if dialog.visible:
		return
	loading = false
	if not game.storage.exists():
		_confirm()
		return
	dialog.title = "Zapis biura"
	dialog.dialog_text = "Zastąpić poprzedni zapis bieżącym stanem biura?"
	dialog.ok_button_text = "Zapisz"
	notice.hide()
	dialog.popup_centered()


func request_load() -> void:
	if dialog.visible or not game.storage.exists():
		return
	loading = true
	dialog.title = "Wczytywanie biura"
	dialog.dialog_text = "Wczytać ostatni zapis?\nNiezapisane zmiany zostaną utracone."
	dialog.ok_button_text = "Wczytaj"
	notice.hide()
	dialog.popup_centered()


func _confirm() -> void:
	var result: Error = game.storage.load_office(game) if loading else game.storage.save_office(game)
	if result == OK:
		game.sfx.play(&"paper" if loading else &"save")
		notice.text = "Wczytano biuro" if loading else "Zapisano biuro"
	else:
		game.sfx.play(&"blocked")
		notice.text = "Nieprawidłowy zapis. Biuro bez zmian." if loading else "Nie udało się zapisać biura."
	notice.add_theme_color_override("font_color", UI.TEXT if result == OK else UI.GOLD)
	notice.show()
	timeout.start(3)
	refresh()
