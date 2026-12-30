extends Control

const UI = preload("res://Skrypty/ui_style.gd")
const Finance = preload("res://Skrypty/finance_panel.gd")
const Economy = preload("res://Skrypty/economy.gd")
var finance := Finance.new()
var talents: Control
var cases := preload("res://Scripts/case_panel.gd").new()
var company_panel := preload("res://Skrypty/company_panel.gd").new()
var hud := preload("res://Skrypty/retro_hud.gd").new()
var mail := preload("res://Skrypty/police_mail.gd").new()
var book: Economy
var game
var dialog := ConfirmationDialog.new()
var notice := Label.new()
var timeout := Timer.new()
var loading := false


func setup(scene) -> void:
	game = scene
	book = ScamManager.economy
	add_child(hud)
	hud.setup(self,game)
	book.office_grew.connect(_on_office_grew)
	talents = preload("res://Sceny/talent_tree.tscn").instantiate()
	talents.hide()
	add_child(talents)
	book.talents.point_earned.connect(_point_earned)
	add_child(finance)
	finance.setup(book)
	finance.mouse_force_pass_scroll_events = false
	add_child(cases)
	cases.setup()
	cases.team_requested.connect(_switch.bind(2))
	cases.file_requested.connect(game.console.open_file)
	book.day_closed.connect(_day_report)
	add_child(dialog)
	dialog.confirmed.connect(_confirm)
	dialog.canceled.connect(func(): loading = false)
	dialog.cancel_button_text = "Anuluj"
	add_child(notice)
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.set_anchors_preset(Control.PRESET_CENTER_TOP)
	notice.position = Vector2((size.x - 540.0) / 2.0, 76)
	notice.size = Vector2(540, 42)
	notice.add_theme_stylebox_override("normal", UI.box(UI.NAVY, UI.MINT))
	UI.font(notice, 15, UI.MINT, true)
	notice.hide()
	add_child(timeout)
	timeout.one_shot = true
	timeout.timeout.connect(notice.hide)
	add_child(company_panel)
	company_panel.setup(game)
	add_child(mail)
	mail.setup(game, book)
	var popup: PopupMenu = scene.furniture_menu
	popup.add_theme_stylebox_override("panel", UI.box(UI.NAVY, UI.EDGE))
	popup.add_theme_stylebox_override("hover", UI.box(UI.TILE))
	popup.add_theme_constant_override("v_separation", 13)
	popup.add_theme_color_override("font_hover_color", UI.MINT)
	refresh()


func _switch(i: int) -> void:
	game._set_views(i == 1, i == 2)


func refresh() -> void:
	if game:
		hud.refresh()


func _on_office_grew(amount: int, old_level: int) -> void:
	var level := book.office_level()
	var message := tr("+%d XP    •    Poziom biura %d") % [amount, level]
	if level > old_level:
		message = tr("+%d XP    •    Awans na poziom %d!") % [amount, level]
		for scenario: ScamDefinition in book.cases.values():
			if scenario.required_level > old_level and scenario.required_level <= level:
				message += "    •    %s   [C]" % scenario.display_name
	else:
		message += "    •    %d / %d XP" % [book.office.fraction(), book.office.cost(level)]
	notify_player(message, UI.GOLD if level > old_level else UI.MINT)


func _point_earned() -> void:
	if not cases.visible and not talents.visible and not finance.visible and not dialog.visible:
		notify_player("Zespół zdobył punkt talentów!    Rozwój biura   [T]", UI.GOLD)


func _toggle_cases() -> void:
	if dialog.visible or game.furniture_menu.visible:
		return
	talents.hide()
	finance.hide()
	notice.hide()
	cases.open()


func _toggle_talents() -> void:
	if dialog.visible or game.furniture_menu.visible:
		return
	finance.hide()
	notice.hide()
	talents.visible = not talents.visible


func _toggle_finance() -> void:
	if dialog.visible or game.furniture_menu.visible:
		return
	talents.hide()
	finance.visible = not finance.visible
	notice.hide()


func _company() -> void:
	if dialog.visible or game.furniture_menu.visible or book.blocked() or cases.visible:
		return
	game._set_views(false,false)
	finance.hide()
	talents.hide()
	notice.hide()
	company_panel.open()


func _input(event: InputEvent) -> void:
	if not game or game.console.visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if book.blocked():
		if event.keycode in [KEY_TAB, KEY_LEFT, KEY_RIGHT]:
			var target: Button = mail.decline if mail.accept.disabled or mail.accept.has_focus() else mail.accept
			target.grab_focus()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and (mail.accept.has_focus() or mail.decline.has_focus()):
			return
		get_viewport().set_input_as_handled()
		return
	if company_panel.visible:
		if event.keycode == KEY_ESCAPE:
			company_panel.hide()
			get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_M and not cases.visible:
		game.console.open("mail")
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_G:
		_company()
		get_viewport().set_input_as_handled()
		return
	if cases.visible:
		if event.keycode in [KEY_ESCAPE, KEY_C]:
			cases.go_back()
		if event.keycode in [KEY_ESCAPE, KEY_C, KEY_F, KEY_T, KEY_B, KEY_V, KEY_R, KEY_S, KEY_L]:
			get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_C and not event.ctrl_pressed and not event.alt_pressed:
		_toggle_cases()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_T and not event.ctrl_pressed and not event.alt_pressed:
		_toggle_talents()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F and not event.ctrl_pressed and not event.alt_pressed:
		_toggle_finance()
		get_viewport().set_input_as_handled()
	elif finance.visible or talents.visible:
		if event.keycode == KEY_ESCAPE:
			talents.hide()
			finance.hide()
		if event.keycode in [KEY_ESCAPE, KEY_B, KEY_V, KEY_R, KEY_S, KEY_L]:
			get_viewport().set_input_as_handled()


func notify_player(message: String, color := UI.MINT) -> void:
	notice.text = message
	notice.add_theme_color_override("font_color", color)
	notice.show()
	timeout.start(2.6)


func _day_report(number: int, net: int, payroll: int) -> void:
	if not cases.visible and not talents.visible and not finance.visible and not dialog.visible and (net != 0 or payroll > 0):
		notify_player(tr("Dzień %d    /    Bilans %s    •    Pensje %s") % [
			number, Finance.dollars(net, true), Finance.dollars(payroll)], Finance.tint(net))


func request_save() -> void:
	if book.blocked() or dialog.visible:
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
	if book.blocked() or dialog.visible or not game.storage.exists():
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
	loading = false
	refresh()
