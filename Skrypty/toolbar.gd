extends Control

const UI = preload("res://Skrypty/ui_style.gd")
const Finance = preload("res://Skrypty/finance_panel.gd")
const Economy = preload("res://Skrypty/economy.gd")
var finance := Finance.new()
var talents: Control
var talent_button: Button
var cases := preload("res://Scripts/case_panel.gd").new()
var cases_button: Button
var xp_bar := ProgressBar.new()
var wallet: Button
var forecast: Label
var clock: ProgressBar
var mail := preload("res://Skrypty/police_mail.gd").new()
var police := Button.new()
var gauge := ProgressBar.new()
var last_heat := -1
var book: Economy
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
	book = ScamManager.economy
	var top := _bar(true)
	var logo := TextureRect.new()
	logo.texture = UI.icon("office", UI.MINT, 3)
	logo.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	top.add_child(logo)
	logo.tooltip_text = "Scam Center Tycoon"
	UI.spacer(top)
	wallet = UI.action(top, "", 205, 40)
	wallet.tooltip_text = "Finanse i tempo pracy   [F]"
	wallet.pressed.connect(_toggle_finance)
	UI.spacer(top)
	for i in 3:
		var b := UI.action(top, ["Biuro", "Budowa   B", "Zespół   V"][i], [92, 123, 113][i], 38)
		b.pressed.connect(_switch.bind(i))
		links.append(b)
	talent_button = UI.action(top, "", 122, 38)
	talent_button.pressed.connect(_toggle_talents)
	cases_button = UI.action(top, "", 144, 38)
	cases_button.pressed.connect(_toggle_cases)
	UI.button(cases_button, UI.GOLD, UI.DEEP)
	cases_button.add_child(xp_bar)
	xp_bar.show_percentage = false
	xp_bar.mouse_filter = MOUSE_FILTER_IGNORE
	xp_bar.max_value = Economy.OfficeProgress.PER_LEVEL
	xp_bar.add_theme_stylebox_override("background", UI.box(Color("bd8547"), Color.TRANSPARENT, 2))
	xp_bar.add_theme_stylebox_override("fill", UI.box(UI.DEEP, Color.TRANSPARENT, 2))
	xp_bar.position = Vector2(9, 31)
	xp_bar.size = Vector2(126, 4)
	book.office_grew.connect(_on_office_grew)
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
	clock = ProgressBar.new()
	clock.show_percentage = false
	clock.max_value = Economy.DAY_SECONDS
	clock.step = 0.0
	clock.custom_minimum_size = Vector2(64, 7)
	clock.add_theme_stylebox_override("background", UI.box(UI.TILE))
	clock.add_theme_stylebox_override("fill", UI.box(UI.GOLD))
	bottom.add_child(clock)
	forecast = UI.label(bottom, "", 14, UI.GOLD, true)
	UI.spacer(bottom)
	status = UI.label(bottom, "", 14, UI.MINT, true)
	UI.spacer(bottom)
	bottom.add_child(police)
	police.custom_minimum_size = Vector2(157, 36)
	police.pressed.connect(_toggle_finance)
	police.add_child(gauge)
	gauge.mouse_filter = MOUSE_FILTER_IGNORE
	gauge.position = Vector2(8, 29)
	gauge.show_percentage = false
	gauge.add_theme_font_size_override("font_size", 1)
	gauge.max_value = Economy.HEAT_LIMIT
	gauge.add_theme_stylebox_override("background", UI.box(UI.EDGE))
	gauge.add_theme_stylebox_override("fill", UI.box(UI.MINT))
	gauge.size = Vector2(141, 5)
	UI.spacer(bottom)
	hint = UI.label(bottom, "", 13, UI.MUTED)
	hint.clip_text = true
	hint.size_flags_horizontal = SIZE_EXPAND_FILL
	hint.custom_minimum_size.x = 318
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var reset := UI.action(bottom, "Wyśrodkuj", 108, 30)
	reset.pressed.connect(game.camera.reset_view)
	reset.name = "Reset"

	talents = preload("res://Sceny/talent_tree.tscn").instantiate()
	talents.hide()
	add_child(talents)
	book.talents.changed.connect(_talent_count)
	book.talents.point_earned.connect(_point_earned)
	_talent_count()
	add_child(finance)
	finance.setup(book)
	finance.mouse_force_pass_scroll_events = false
	add_child(cases)
	cases.setup()
	cases.team_requested.connect(_switch.bind(2))
	book.changed.connect(_refresh_balance)
	book.day_closed.connect(_day_report)
	WorkerManager.employees_changed.connect(_refresh_balance)
	WorkerManager.worker_stats_changed.connect(_refresh_balance)
	_refresh_balance()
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
	add_child(mail)
	mail.setup(game, book)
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
	status.text = "Zespół  %d    /    Wolne  %d z %d" % [
		WorkerManager.employees.size() + int(WorkerManager.cleaner_hired), WorkerManager.free_workers, WorkerManager.workplace_capacity]
	hint.get_parent().get_node("Reset").visible = mode == 0
	if mode == 0:
		hint.text = "LPM Biurko    PPM Przesuń    Kółko Zoom"
		if WorkerManager.workplace_capacity == 0:
			hint.text = "Postaw biurko w zakładce Budowa   [B]"
		elif WorkerManager.employees.is_empty():
			hint.text = "Zatrudnij pracownika w zakładce Zespół   [V]"
		elif game.assigned_workers.is_empty():
			hint.text = "Budowa [B]  ›  PPM na biurku  ›  Przypisz"
		if book.recovery_income() > 0:
			hint.text = "Właściciel dorabia do biurka   +$5/s"
	elif mode == 2:
		hint.text = "B  Przejdź do budowy      Esc  Zamknij"
	else:
		if game.object:
			hint.text = "R  Odbij       LPM  Zatwierdź       Esc  Anuluj"
			if game.targetCell and not game.isValid:
				hint.text = "Zajęte pole    /    Wybierz inne miejsce"
		elif CatalogManager.selected_furniture:
			hint.text = "LPM Podgląd    PPM Edytuj    Esc Wyjdź"
		else:
			hint.text = "Wybierz mebel    PPM Edytuj    Esc Wyjdź"


func _on_office_grew(amount: int, old_level: int) -> void:
	var level := book.office_level()
	var message := "+%d XP    •    Poziom biura %d" % [amount, level]
	if level > old_level:
		message = "+%d XP    •    Awans na poziom %d!" % [amount, level]
		for scenario: ScamDefinition in book.cases.values():
			if scenario.required_level > old_level and scenario.required_level <= level:
				message += "    •    %s   [C]" % scenario.display_name
	else:
		message += "    •    %d / %d XP" % [book.office.total() % Economy.OfficeProgress.PER_LEVEL, Economy.OfficeProgress.PER_LEVEL]
	notify_player(message, UI.GOLD if level > old_level else UI.MINT)


func _refresh_balance() -> void:
	if last_heat != book.heat:
		last_heat = book.heat
		var tint := Finance.LOSS if book.heat >= 80 else (UI.GOLD if book.heat >= 50 else UI.MINT)
		UI.button(police, UI.NAVY, tint, 13)
		police.text = "Policja    %d / 100" % book.heat
		police.tooltip_text = "Wpadka pracownika  +%d–%d pkt i −%d morale.\nZgłoszenie klienta  +%d pkt. Noc  −%d pkt.\nPrzy 100 pkt dostaniesz mail. Łapówka $%d albo więzienie." % [
			Economy.HEAT_MIN, Economy.HEAT_MAX, Economy.MORALE_LOSS, Economy.HEAT_REPORT, Economy.HEAT_NIGHT, Economy.BRIBE]
		gauge.value = book.heat
		gauge.add_theme_stylebox_override("fill", UI.box(tint))
	var level := book.office_level()
	cases_button.text = "Scamy   C   ·   Poz. %d" % level
	xp_bar.value = book.office.total() % Economy.OfficeProgress.PER_LEVEL
	cases_button.tooltip_text = "Poziom biura %d    •    %d / %d XP\nRozmowy i rozwój biura   [C]" % [
		level, int(xp_bar.value), Economy.OfficeProgress.PER_LEVEL]
	var net := book.projected_net()
	wallet.text = "Finanse   %s   [F]" % Finance.dollars(book.balance)
	wallet.tooltip_text = "Finanse i tempo pracy   [F]\nPrognozowane saldo po wypłatach: %s" % Finance.dollars(book.balance + net - book.sales - book.bonuses - book.resale + book.purchases + book.fines)
	UI.button(wallet, UI.TILE, Finance.LOSS if book.balance < book.payroll() else UI.GOLD, 15)
	forecast.text = "Dzień %d    /    Prognoza  %s" % [book.day, Finance.dollars(net, true)]
	forecast.add_theme_color_override("font_color", Finance.tint(net))
	clock.value = book.elapsed
	clock.tooltip_text = "Do wypłaty: %d s" % ceili(Economy.DAY_SECONDS - book.elapsed)


func _talent_count() -> void:
	var points := book.talents.available()
	var caption := "Talenty   T" if points == 0 else "Talenty   T  ·  %d" % points
	if talent_button.text != caption:
		talent_button.text = caption
		talent_button.tooltip_text = "Rozwój biura   [T]   •   Wolne punkty: %d" % points
		UI.button(talent_button, UI.NAVY, UI.GOLD if points else UI.MUTED)


func _point_earned() -> void:
	if not cases.visible and not talents.visible and not finance.visible and not dialog.visible:
		notify_player("Zespół zdobył punkt talentów!    Rozwój biura   [T]", UI.GOLD)


func _toggle_cases() -> void:
	if dialog.visible or game.furniture_menu.visible:
		return
	talents.hide()
	finance.hide()
	notice.hide()
	cases_button.release_focus()
	cases.open()


func _toggle_talents() -> void:
	if dialog.visible or game.furniture_menu.visible:
		return
	finance.hide()
	notice.hide()
	talents.visible = not talents.visible
	talent_button.release_focus()


func _toggle_finance() -> void:
	if dialog.visible or game.furniture_menu.visible:
		return
	talents.hide()
	finance.visible = not finance.visible
	notice.hide()
	wallet.release_focus()


func _input(event: InputEvent) -> void:
	if not game or not event is InputEventKey or not event.pressed or event.echo:
		return
	if book.blocked():
		if event.keycode in [KEY_TAB, KEY_LEFT, KEY_RIGHT]:
			var target: Button = mail.decline if mail.accept.disabled or mail.accept.has_focus() else mail.accept
			target.grab_focus()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and (mail.accept.has_focus() or mail.decline.has_focus()):
			return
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
		notify_player("Dzień %d    /    Bilans %s    •    Pensje %s" % [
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
