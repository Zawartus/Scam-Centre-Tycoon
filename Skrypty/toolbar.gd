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
var overview := HBoxContainer.new()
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
	book = ScamManager.economy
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

	_setup_overview()
	add_child(controls)
	controls.title = "Sterowanie i dźwięk"
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	controls.add_child(body)
	UI.label(body, "Biuro    PPM przesuwa widok, kółko zmienia zoom\nB    Budowa               V    Zespół\nLPM    Podgląd, potem ustawienie mebla\nR    Odbicie mebla        PPM    Menu mebla\n!    Biurko bez dojścia. Zostaw wolny bok.\nT    Talenty    F    Finanse    C    Scamy\nEsc    Wróć do biura\nCtrl+S    Zapisz          Ctrl+L    Wczytaj\n\nDymki nad biurkami\nBateria    Niska energia, daj przerwę\nSmutna buźka    Szczęście poniżej 40\nRoślina    Popraw komfort stanowiska\nSerce    Komfort wzrósł do 70 lub więcej", 20)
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
	dialog.canceled.connect(func(): loading = false)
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
	notice.position = Vector2((size.x - 540.0) / 2.0, 72)
	notice.size = Vector2(540, 42)
	notice.clip_text = true
	notice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	notice.add_theme_stylebox_override("normal", UI.box(UI.BLUE, UI.SKY))
	UI.font(notice, 17, UI.TEXT)
	notice.hide()
	add_child(timeout)
	timeout.one_shot = true
	timeout.timeout.connect(notice.hide)
	add_child(mail)
	mail.setup(game, book)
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
	notice.position.y = 72.0 if (access.visible and access.banner.visible) or game.can_open_build_view else 12.0
	var mode := 1 if not game.can_open_build_view else (2 if not game.can_open_emplyee_view else 0)
	if game.picker.visible:
		mode = 2
	overview.visible = mode == 0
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
		hint.text = "B  Budowa     V  Zespół\nLPM  Biurko    PPM  Widok"
		if book.recovery_income() > 0:
			hint.text = "Brak biurka\nWłaściciel dorabia +$5/s"
		elif game.placed_furniture.is_empty():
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
	if modal_open():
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
	if modal_open() or not game.storage.exists():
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
	loading = false
	refresh()


func modal_open() -> bool:
	return book.blocked() or cases.visible or talents.visible or finance.visible or dialog.visible or controls.visible


func _setup_overview() -> void:
	add_child(overview)
	overview.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	overview.grow_horizontal = GROW_DIRECTION_BOTH
	overview.offset_top = 8
	overview.offset_bottom = 58
	overview.add_theme_constant_override("separation", 6)
	var calendar := VBoxContainer.new()
	overview.add_child(calendar)
	calendar.custom_minimum_size.x = 170
	calendar.alignment = BoxContainer.ALIGNMENT_CENTER
	forecast = UI.label(calendar, "", 16, UI.GOLD)
	forecast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	forecast.add_theme_stylebox_override("normal", UI.box(UI.PANEL, UI.DEEP))
	forecast.custom_minimum_size.y = 29
	clock = ProgressBar.new()
	clock.show_percentage = false
	clock.max_value = Economy.DAY_SECONDS
	clock.step = 0.0
	clock.custom_minimum_size.y = 8
	clock.add_theme_stylebox_override("background", UI.box(UI.TILE))
	clock.add_theme_stylebox_override("fill", UI.box(UI.GOLD))
	calendar.add_child(clock)
	wallet = UI.action(overview, "", 186, 46)
	wallet.pressed.connect(_toggle_finance)
	talent_button = UI.action(overview, "", 148, 46)
	talent_button.pressed.connect(_toggle_talents)
	cases_button = UI.action(overview, "", 172, 46)
	cases_button.pressed.connect(_toggle_cases)
	UI.button(cases_button, UI.BLUE, UI.TEXT, 17)
	cases_button.add_child(xp_bar)
	xp_bar.show_percentage = false
	xp_bar.mouse_filter = MOUSE_FILTER_IGNORE
	xp_bar.max_value = Economy.OfficeProgress.PER_LEVEL
	xp_bar.add_theme_stylebox_override("background", UI.box(UI.DEEP, Color.TRANSPARENT, 2))
	xp_bar.add_theme_stylebox_override("fill", UI.box(UI.GOLD, Color.TRANSPARENT, 2))
	xp_bar.position = Vector2(10, 39)
	xp_bar.size = Vector2(152, 5)
	book.office_grew.connect(_on_office_grew)
	overview.add_child(police)
	police.custom_minimum_size = Vector2(157, 36)
	police.pressed.connect(_toggle_finance)
	police.add_child(gauge)
	gauge.mouse_filter = MOUSE_FILTER_IGNORE
	gauge.position = Vector2(8, 39)
	gauge.show_percentage = false
	gauge.add_theme_font_size_override("font_size", 1)
	gauge.max_value = Economy.HEAT_LIMIT
	gauge.add_theme_stylebox_override("background", UI.box(UI.EDGE))
	gauge.add_theme_stylebox_override("fill", UI.box(UI.MINT))
	gauge.size = Vector2(141, 5)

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
	cases.setup(game.sfx)
	cases.team_requested.connect(_switch.bind(2))
	book.changed.connect(_refresh_balance)
	book.day_closed.connect(_day_report)
	WorkerManager.employees_changed.connect(_refresh_balance)
	WorkerManager.worker_stats_changed.connect(_refresh_balance)
	_refresh_balance()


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
		UI.button(police, UI.PANEL, tint, 17)
		police.text = "Policja  %d/100" % book.heat
		police.tooltip_text = "Wpadka pracownika  +%d–%d pkt i −%d morale.\nZgłoszenie klienta  +%d pkt. Noc  −%d pkt.\nPrzy 100 pkt dostaniesz mail. Łapówka $%d albo więzienie." % [
			Economy.HEAT_MIN, Economy.HEAT_MAX, Economy.MORALE_LOSS, Economy.HEAT_REPORT, Economy.HEAT_NIGHT, Economy.BRIBE]
		gauge.value = book.heat
		gauge.add_theme_stylebox_override("fill", UI.box(tint))
	var level := book.office_level()
	cases_button.text = "Scamy C  •  Poz. %d" % level
	xp_bar.value = book.office.total() % Economy.OfficeProgress.PER_LEVEL
	cases_button.tooltip_text = "Poziom biura %d    •    %d / %d XP\nRozmowy i rozwój biura   [C]" % [
		level, int(xp_bar.value), Economy.OfficeProgress.PER_LEVEL]
	var net := book.projected_net()
	wallet.text = "Finanse F  %s" % Finance.dollars(book.balance)
	wallet.tooltip_text = "Finanse i tempo pracy   [F]\nPrognozowane saldo po wypłatach: %s" % Finance.dollars(book.balance + net - book.sales - book.bonuses - book.resale + book.purchases + book.fines)
	UI.button(wallet, UI.BLUE, Finance.LOSS if book.balance < book.payroll() else UI.GOLD, 17)
	forecast.text = "Dzień %d  •  %s" % [book.day, Finance.dollars(net, true)]
	forecast.add_theme_color_override("font_color", Finance.tint(net))
	clock.value = book.elapsed
	clock.tooltip_text = "Do wypłaty: %d s" % ceili(Economy.DAY_SECONDS - book.elapsed)


func _talent_count() -> void:
	var points := book.talents.available()
	var caption := "Talenty T" if points == 0 else "Talenty T  •  %d" % points
	if talent_button.text != caption:
		talent_button.text = caption
		talent_button.tooltip_text = "Rozwój biura   [T]   •   Wolne punkty: %d" % points
		UI.button(talent_button, UI.BLUE, UI.GOLD if points else UI.TEXT, 17)


func _point_earned() -> void:
	if not cases.visible and not talents.visible and not finance.visible and not dialog.visible:
		notify_player("Zespół zdobył punkt talentów!    Rozwój biura   [T]", UI.GOLD)


func _toggle_cases() -> void:
	if controls.visible or dialog.visible or book.blocked() or game.furniture_menu.visible:
		return
	talents.hide()
	finance.hide()
	notice.hide()
	cases_button.release_focus()
	game.sfx.play(&"open")
	cases.open()


func _toggle_talents() -> void:
	if controls.visible or dialog.visible or book.blocked() or game.furniture_menu.visible:
		return
	finance.hide()
	notice.hide()
	talents.visible = not talents.visible
	game.sfx.play(&"open" if talents.visible else &"close")
	talent_button.release_focus()


func _toggle_finance() -> void:
	if controls.visible or dialog.visible or book.blocked() or game.furniture_menu.visible:
		return
	talents.hide()
	finance.visible = not finance.visible
	notice.hide()
	game.sfx.play(&"open" if finance.visible else &"close")
	wallet.release_focus()


func _input(event: InputEvent) -> void:
	if not game or controls.visible or dialog.visible or not event is InputEventKey or not event.pressed or event.echo:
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
	notice.tooltip_text = message
	notice.add_theme_color_override("font_color", color)
	notice.show()
	timeout.start(2.6)


func _day_report(number: int, net: int, payroll: int) -> void:
	if not cases.visible and not talents.visible and not finance.visible and not dialog.visible and (net != 0 or payroll > 0):
		notify_player("Dzień %d    /    Bilans %s    •    Pensje %s" % [
			number, Finance.dollars(net, true), Finance.dollars(payroll)], Finance.tint(net))
