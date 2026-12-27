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


func setup(scene) -> void:
	game = scene
	var top := _bar(true)
	var logo := TextureRect.new()
	logo.texture = UI.icon("office", UI.MINT, 3)
	logo.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	top.add_child(logo)
	UI.label(top, "SCAM CENTER", 17, UI.TEXT, true)
	UI.label(top, "TYCOON", 17, UI.GOLD, true)
	UI.spacer(top)
	for i in 3:
		var b := UI.action(top, ["Biuro", "Budowa   B", "Zespół   V"][i], [107, 138, 128][i], 38)
		b.pressed.connect(_switch.bind(i))
		links.append(b)
	UI.spacer(top)
	save_button = UI.action(top, "Zapisz", 101, 36)
	save_button.icon = UI.icon("save", UI.MINT)
	UI.button(save_button)
	save_button.tooltip_text = "Zapisz biuro   Ctrl+S"
	save_button.pressed.connect(request_save)
	load_button = UI.action(top, "Wczytaj", 112, 36)
	load_button.icon = UI.icon("load", UI.GOLD)
	UI.button(load_button)
	load_button.pressed.connect(request_load)

	var bottom := _bar(false)
	status = UI.label(bottom, "", 14, UI.MINT, true)
	UI.spacer(bottom)
	hint = UI.label(bottom, "", 13, UI.MUTED)
	var reset := UI.action(bottom, "Wyśrodkuj", 108, 30)
	reset.pressed.connect(game.camera.reset_view)
	reset.name = "Reset"

	add_child(dialog)
	dialog.confirmed.connect(_confirm)
	dialog.cancel_button_text = "Anuluj"
	add_child(notice)
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.set_anchors_preset(Control.PRESET_CENTER_TOP)
	notice.position = Vector2((size.x - 420.0) / 2.0, 76)
	notice.size = Vector2(420, 42)
	notice.add_theme_stylebox_override("normal", UI.box(UI.NAVY, UI.MINT))
	UI.font(notice, 15, UI.MINT, true)
	notice.hide()
	add_child(timeout)
	timeout.one_shot = true
	timeout.timeout.connect(notice.hide)
	var popup: PopupMenu = scene.furniture_menu
	popup.add_theme_stylebox_override("panel", UI.box(UI.NAVY, UI.EDGE))
	popup.add_theme_stylebox_override("hover", UI.box(UI.TILE))
	popup.add_theme_constant_override("v_separation", 13)
	popup.add_theme_color_override("font_hover_color", UI.MINT)
	refresh()


func _bar(top: bool) -> HBoxContainer:
	var panel := Panel.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
	panel.offset_top = 0 if top else -46
	panel.offset_bottom = 64 if top else 0
	panel.add_theme_stylebox_override("panel", UI.box(UI.DEEP, UI.TILE, 0))
	var row := UI.row(panel, 9)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 22
	row.offset_right = -22
	row.child_entered_tree.connect(func(child): child.size_flags_vertical = Control.SIZE_SHRINK_CENTER)
	return row


func _switch(i: int) -> void:
	game._set_views(i == 1, i == 2)


func refresh() -> void:
	if not game:
		return
	var mode := 1 if not game.can_open_build_view else (2 if not game.can_open_emplyee_view else 0)
	for i in links.size():
		var active := i == mode
		if not links[i].icon or links[i].get_meta("active", false) != active:
			links[i].set_meta("active", active)
			links[i].icon = UI.icon(["office", "build", "team"][i], UI.DEEP if active else UI.MUTED)
			UI.button(links[i], UI.MINT if active else UI.NAVY, UI.DEEP if active else UI.MUTED)
	load_button.disabled = not game.storage.exists()
	load_button.tooltip_text = "Wczytaj biuro   Ctrl+L" if not load_button.disabled else "Nie ma jeszcze zapisu"
	status.text = "Zespół  %d     /     Wolne miejsca  %d z %d" % [
		WorkerManager.employees.size(), WorkerManager.free_workers, WorkerManager.workplace_capacity]
	hint.get_parent().get_node("Reset").visible = mode == 0
	if mode == 0:
		hint.text = "PPM  Przesuń widok      Kółko  Zoom"
		if game.placed_furniture.is_empty():
			hint.text = "Zacznij od biurka w zakładce Budowa   [B]"
	elif mode == 2:
		hint.text = "B  Przejdź do budowy      Esc  Zamknij"
	else:
		if game.object:
			hint.text = "R  Odbij       LPM  Zatwierdź       Esc  Anuluj"
			if game.targetCell and not game.isValid:
				hint.text = "Zajęte pole    /    Wybierz inne miejsce"
		elif CatalogManager.selected_furniture:
			hint.text = "LPM  Podgląd na polu      PPM  Edytuj mebel      Esc  Wyjdź"
		else:
			hint.text = "Wybierz mebel z katalogu      PPM  Edytuj mebel      Esc  Wyjdź"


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
	dialog.popup_centered()


func request_load() -> void:
	if dialog.visible or not game.storage.exists():
		return
	loading = true
	dialog.title = "Wczytywanie biura"
	dialog.dialog_text = "Wczytać ostatni zapis? Niezapisane zmiany zostaną utracone."
	dialog.ok_button_text = "Wczytaj"
	dialog.popup_centered()


func _confirm() -> void:
	var result: Error = game.storage.load_office(game) if loading else game.storage.save_office(game)
	if result == OK:
		notice.text = "Wczytano biuro" if loading else "Zapisano biuro"
	else:
		notice.text = "Nieprawidłowy zapis. Biuro bez zmian." if loading else "Nie udało się zapisać biura."
	notice.add_theme_color_override("font_color", UI.MINT if result == OK else UI.GOLD)
	notice.show()
	timeout.start(3)
	refresh()
