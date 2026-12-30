extends Control

const UI = preload("res://Skrypty/ui_style.gd")
const Portrait = preload("res://Skrypty/Workers/portrait.gd")
const Finance = preload("res://Skrypty/finance_panel.gd")
const Economy = preload("res://Skrypty/economy.gd")

const Gear = preload("res://Skrypty/station_gear.gd")
var stats := Control.new()
var shop := Control.new()
var conditions := Control.new()
var conditions_tab: Button
var score: Label
var bonus: Label
var factors: Array[Dictionary] = []
var clean_button: Button
var refresh_left := 0.0
var stats_tab: Button
var shop_tab: Button
var levels: Label
var upgrades: Array[Dictionary] = []
var cash: Label
var resale: Label
var empty_icon: Texture2D
var game
var book: Economy
var selected: Sprite2D
var card := Panel.new()
var title: Label
var face := TextureRect.new()
var person: Label
var role: Label
var job: Label
var countdown: Label
var meter: ProgressBar
var readings: Array[Label] = []
var gauges: Array[ProgressBar] = []
var profile: Button
var free_staff := ScrollContainer.new()
var roster := VBoxContainer.new()
var roster_dirty := true
var recommendation: Button
var talents: Button
var offer_id := 0
var details: Label
var action: Button
var rest: Button
var tracked: WorkerData
var bars: Dictionary = {}


func setup(scene) -> void:
	game = scene
	book = scene.book
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(card)
	card.size = Vector2(346, 544)
	card.hide()
	card.mouse_filter = MOUSE_FILTER_STOP
	card.mouse_force_pass_scroll_events = false
	UI.panel(card, UI.PANEL)
	WorkerManager.employees_changed.connect(_mark_roster_dirty)
	WorkerManager.worker_stats_changed.connect(_mark_roster_dirty)
	title = UI.label(card, "", 21, UI.TEXT, true)
	title.position = Vector2(18, 12)
	title.size = Vector2(258, 32)
	var close := UI.action(card, "×", 32, 30)
	close.position = Vector2(296, 13)
	close.pressed.connect(clear)
	stats_tab = UI.action(card, "Statystyki", 99, 34)
	stats_tab.position = Vector2(18, 53)
	stats_tab.pressed.connect(_switch.bind(false))
	shop_tab = UI.action(card, "Ulepszenia", 105, 34)
	shop_tab.position = Vector2(223, 53)
	shop_tab.pressed.connect(_switch.bind(true))
	conditions_tab = UI.action(card, "Warunki", 94, 34)
	conditions_tab.position = Vector2(123, 53)
	conditions_tab.pressed.connect(_switch.bind(false, true))
	for page in [stats, shop, conditions]:
		card.add_child(page)
		page.position = Vector2(0, 49)
		page.size = Vector2(346, 495)
		page.mouse_filter = MOUSE_FILTER_IGNORE
	_build_shop()
	_build_conditions()
	empty_icon = UI.icon("desk", UI.MINT, 5)
	stats.add_child(face)
	face.texture_filter = TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.position = Vector2(18, 57)
	face.size = Vector2(60, 60)
	person = _label(90, 55, 163, 30, 18, UI.TEXT, true)
	person.autowrap_mode = TextServer.AUTOWRAP_OFF
	person.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	role = _label(90, 87, 238, 25, 15, UI.MUTED)
	profile = UI.action(stats, "Teczka", 72, 30)
	profile.position = Vector2(256, 55)
	UI.button(profile, UI.SKY, UI.DEEP, 16)
	profile.pressed.connect(_open_profile)
	job = _label(18, 123, 310, 29, 18, UI.MINT, true)
	meter = _gauge(stats, Vector2(18, 156), 310, UI.MINT)
	meter.max_value = 1.0
	countdown = _label(18, 167, 310, 26, 15, UI.GOLD)
	var colors := [UI.MINT, UI.GOLD, Color("f591a1"), UI.SKY, Color("c2abff"), Finance.LOSS]
	for i in 6:
		var x := 18 + (i % 2) * 161
		var y := 202 + (i >> 1) * 41
		readings.append(_label(x, y, 149, 22, 15, UI.TEXT))
		gauges.append(_gauge(stats, Vector2(x, y + 24), 149, colors[i]))
	details = _label(18, 323, 312, 78, 14, UI.MUTED)
	levels = _label(18, 402, 312, 26, 15, UI.GOLD, true)
	stats.add_child(free_staff)
	free_staff.position = Vector2(18, 164)
	free_staff.size = Vector2(310, 228)
	free_staff.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	free_staff.add_child(roster)
	roster.size_flags_horizontal = SIZE_EXPAND_FILL
	roster.add_theme_constant_override("separation", 6)
	rest = UI.action(stats, "Daj przerwę", 158, 38)
	rest.position = Vector2(170, 437)
	rest.tooltip_text = "Przerwa zachowuje stanowisko i postęp rozmowy. Zakończ ją, aby wrócić do pracy."
	rest.pressed.connect(_toggle_break)
	UI.button(rest, UI.BLUE, UI.TEXT, 17)
	action = UI.action(stats, "Zadanie  C", 144, 38)
	action.position = Vector2(18, 437)
	UI.button(action, UI.MINT, UI.DEEP)
	action.pressed.connect(_open_action)


func _gauge(parent: Control, at: Vector2, width: int, tint: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	parent.add_child(bar)
	bar.position = at
	bar.max_value = 100
	bar.step = 0.0
	bar.show_percentage = false
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.add_theme_font_size_override("font_size", 1)
	bar.add_theme_stylebox_override("background", UI.box(UI.DEEP, Color.TRANSPARENT, 2))
	bar.add_theme_stylebox_override("fill", UI.box(tint, Color.TRANSPARENT, 2))
	bar.size = Vector2(width, 8)
	return bar


func _label(x: int, y: int, width: int, height: int, px: int, ink: Color, bold := false) -> Label:
	var label := UI.label(stats, "", px, ink, bold)
	label.position = Vector2(x, y)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size = Vector2(width, height)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label


func _toggle_break() -> void:
	if is_instance_valid(selected) and selected.has_worker():
		game.toggle_desk_break(selected)
		_refresh_card()


func _open_profile() -> void:
	if is_instance_valid(selected) and selected.has_worker():
		game.show_profile(selected.assigned_worker)


func _open_action() -> void:
	if not is_instance_valid(selected):
		return
	if selected.has_worker():
		game.toolbar._toggle_cases(selected.assigned_worker)
	else:
		game.hire_for_station(selected)


func _mark_roster_dirty() -> void:
	if not is_instance_valid(selected) or selected.has_worker():
		return
	# Zmiana statystyk nie powinna wymieniać przycisku w trakcie kliknięcia.
	var available := WorkerManager.employees.filter(func(w): return not w.has_workplace())
	roster_dirty = roster.get_child_count() != available.size()
	if not roster_dirty:
		for i in available.size():
			if roster.get_child(i).get_meta("worker") != available[i]:
				roster_dirty = true
				break


func _fill_roster() -> void:
	roster_dirty = false
	for row in roster.get_children():
		roster.remove_child(row)
		row.queue_free()
	for worker in WorkerManager.employees:
		if worker.has_workplace():
			continue
		var row := UI.action(roster, worker.employee_name + "    →", 280, 52)
		row.icon = Portrait.new().make(worker)
		row.expand_icon = true
		row.add_theme_constant_override("icon_max_width", 42)
		row.set_meta("worker", worker)
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.clip_text = true
		UI.button(row, UI.BLUE, UI.TEXT, 18)
		row.tooltip_text = "Przypisz do biurka %02d" % selected.workplace_id
		row.pressed.connect(_assign.bind(worker))


func _assign(worker: WorkerData) -> void:
	if game.office_visible() and is_instance_valid(selected) and game.assign_employee(worker, selected):
		_refresh_card()


func clear() -> void:
	if game and selected:
		game.get_node("Office").highlight(Vector2.INF)
	selected = null
	tracked = null
	roster_dirty = true
	for row in roster.get_children():
		roster.remove_child(row)
		row.queue_free()
	card.hide()


func pick(point: Vector2) -> void:
	for desk in bars:
		if is_instance_valid(desk) and bars[desk].has_point(point):
			_select(desk)
			return
	var hit: Sprite2D = game._furniture_at(point)
	_select(hit if game._is_workplace(hit) else null)


func _select(desk: Sprite2D) -> void:
	if not desk or selected == desk:
		clear()
		return
	selected = desk
	game.get_node("Office").highlight(desk.global_position)
	roster_dirty = true
	var center := desk.get_global_transform_with_canvas().origin
	card.position = Vector2(18 if center.x > size.x / 2 else size.x - card.size.x - 18, 85)
	card.show()
	_switch(false)


func _refresh_card() -> void:
	title.text = "Stanowisko  /  %02d" % selected.workplace_id
	levels.text = "Biurko  %d/3      •      Komputer  %d/3" % [selected.gear.desk_level, selected.gear.pc_level]
	var worker: WorkerData = selected.assigned_worker
	var occupied := worker != null
	free_staff.visible = not occupied
	for control in [rest, profile, meter, countdown]:
		control.visible = occupied
	for i in gauges.size():
		gauges[i].visible = occupied
		readings[i].visible = occupied
	if not occupied:
		if roster_dirty:
			_fill_roster()
			free_staff.scroll_vertical = 0
		tracked = null
		face.texture = empty_icon
		person.text = "Wolne biurko"
		role.text = "Komfort  %d/100" % roundi(game.calculate_comfort(selected))
		var available := roster.get_child_count()
		job.text = "Wybierz osobę z zespołu" if available else "Brak osób bez przydziału"
		details.visible = available == 0
		details.position.y = 191
		details.text = "Podpisz umowę w kadrach. Nowa osoba od razu podejdzie do tego biurka."
		action.visible = WorkerManager.free_workers > 0
		action.text = "Zatrudnij do tego biurka"
		action.size.x = 310
		return
	action.visible = true
	details.visible = true
	details.position.y = 323
	if tracked != worker:
		tracked = worker
		face.texture = Portrait.new().make(worker)
		person.text = worker.employee_name
		action.text = "Zadanie  C"
		action.size.x = 144
	rest.text = "Zakończ przerwę" if not worker.is_working() else "Daj przerwę"
	role.text = "Poz. %d    •    Pensja $%d / dzień" % [worker.level(), worker.salary]
	var scenario: ScamDefinition = book.cases.get(worker.scam_id)
	job.text = scenario.display_name if scenario else "Zwykła obsługa"
	meter.value = worker.job_seconds / scenario.duration_seconds if scenario else 0.0
	if worker.on_auto_break:
		countdown.text = "Przerwa   •   Powrót przy %d energii" % WorkerData.RESUME_ENERGY
	elif not worker.is_working():
		countdown.text = "Przerwa    •    Pełna energia" if worker.energy >= 100 else "Przerwa    •    Regeneracja energii"
	elif worker.travelling:
		countdown.text = "W drodze do biurka"
	elif scenario:
		var left := worker.seconds_left(scenario.duration_seconds)
		countdown.text = "Pozostało %.1f s    •    Premia +$%d" % [left, scenario.completion_bonus]
	else:
		countdown.text = "Przychód  $%.2f/s" % book.base_rate(worker)
	var labels := ["Energia", "Komfort", "Morale", "Perswazja", "Pod presją", "Ryzyko"]
	var numbers := [worker.energy, worker.komfort, worker.hapiness, worker.sila_perswazji,
		worker.praca_pod_presja, book.mistake_chance(worker) * 100 if scenario else 0]
	for i in gauges.size():
		readings[i].text = "%s  %d%%" % [labels[i], roundi(numbers[i])]
		gauges[i].value = numbers[i]
	if not scenario:
		readings[5].text = "Ryzyko  —"
	details.text = "Rozmowy  %d    •    Wpadki  %d\nOstatnia  %s    •    Razem  %s\n%s" % [
		worker.completed, worker.mistakes, Finance.dollars(worker.last_payout),
		Finance.dollars(worker.earned_total), worker.character_text()]


func _process(delta: float) -> void:
	visible = game.office_visible()
	if not visible:
		refresh_left = 0
		return
	if not is_instance_valid(selected) or not game.placed_furniture.has(selected):
		if card.visible:
			clear()
	elif card.visible:
		refresh_left -= delta
		if refresh_left <= 0.0:
			refresh_left = 0.1
			if conditions.visible:
				_refresh_conditions()
			elif shop.visible:
				_refresh_shop()
			else:
				_refresh_card()
	queue_redraw()


func _draw() -> void:
	bars.clear()
	for desk in game.placed_furniture:
		if not game._is_workplace(desk):
			continue
		var transform_2d: Transform2D = desk.get_global_transform_with_canvas()
		var worker: WorkerData = desk.assigned_worker
		if not worker or worker.scam_id.is_empty():
			continue
		var scenario: ScamDefinition = book.cases.get(worker.scam_id)
		if not scenario:
			continue
		var width := clampf(transform_2d.x.length() * 32, 30, 94)
		var top := transform_2d * Vector2(0, desk.get_rect().position.y - 14)
		var rect := Rect2(roundf(top.x - width / 2), roundf(top.y - 12), width, 9)
		if rect.position.y < 65 or rect.end.y > size.y - 46:
			continue
		bars[desk] = rect.grow(3)
		var color := UI.MINT if worker.working() else UI.GOLD
		draw_rect(rect, UI.DEEP)
		draw_rect(rect.grow(-2), UI.EDGE)
		draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2((width - 4) * worker.job_seconds / scenario.duration_seconds, 5)), color)


func _switch(show_shop: bool, show_conditions := false) -> void:
	stats.visible = not show_shop and not show_conditions
	shop.visible = show_shop
	conditions.visible = show_conditions
	for pair in [[stats_tab, stats], [shop_tab, shop], [conditions_tab, conditions]]:
		var active: bool = pair[1].visible
		UI.button(pair[0], UI.MINT if active else UI.TILE, UI.DEEP if active else UI.MUTED, 16)
	refresh_left = 0.0
	if show_shop:
		_refresh_shop()
	elif show_conditions:
		_refresh_conditions()
	else:
		_refresh_card()


func _build_conditions() -> void:
	score = UI.label(conditions, "", 18, UI.MINT, true)
	score.position = Vector2(18, 54)
	bonus = UI.label(conditions, "", 13, UI.MUTED)
	bonus.position = Vector2(18, 83)
	var names := ["Hałas", "Brud", "Temperatura", "Tłok", "Światło"]
	for i in names.size():
		var tile := Panel.new()
		conditions.add_child(tile)
		tile.position = Vector2(18, 109 + 55 * i)
		tile.size = Vector2(310, 50)
		tile.add_theme_stylebox_override("panel", UI.box(UI.DEEP))
		var caption := UI.label(tile, names[i], 16, UI.TEXT, true)
		caption.position = Vector2(12, 5)
		var loss := UI.label(tile, "", 14, UI.MINT, true)
		loss.position = Vector2(243, 4)
		loss.size = Vector2(55, 22)
		loss.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var hint := UI.label(tile, "", 14, UI.MUTED)
		hint.position = Vector2(12, 26)
		factors.append({"loss": loss, "hint": hint})
	recommendation = UI.action(conditions, "", 178, 38)
	recommendation.position = Vector2(18, 390)
	UI.button(recommendation, UI.GOLD, UI.DEEP, 16)
	recommendation.pressed.connect(_open_catalog)
	talents = UI.action(conditions, "Talenty  T", 122, 38)
	talents.position = Vector2(206, 390)
	talents.pressed.connect(game.toolbar._toggle_talents)
	UI.button(talents, UI.BLUE, UI.TEXT, 16)
	clean_button = UI.action(conditions, "", 310, 38)
	clean_button.position = Vector2(18, 437)
	UI.button(clean_button, UI.MINT, UI.DEEP)
	clean_button.pressed.connect(_clean_desk)


func _open_catalog() -> void:
	if game.office_visible() and is_instance_valid(selected) and offer_id > 0:
		game.build_item(offer_id, selected.workplace_id)


func _clean_desk() -> void:
	if is_instance_valid(selected):
		game.conditions.clean_once(game, selected)
		_refresh_conditions()


func _refresh_conditions() -> void:
	refresh_left = 0.25
	var r: Dictionary = game.conditions.report(game, selected)
	# Podpowiedź używa tych samych warunków, które wpływają na pracę.
	if r.light > 0:
		offer_id = CatalogManager.LAMP_ID
		recommendation.text = "Wybierz lampę"
	elif r.heat > 0:
		offer_id = CatalogManager.COOLER_ID
		recommendation.text = "Klimatyzacja"
	else:
		offer_id = CatalogManager.PLANT_ID
		recommendation.text = "Dodaj roślinę"
	recommendation.tooltip_text = "Otwórz katalog i sprawdź zasięg przy tym stanowisku."
	talents.tooltip_text = "Ergonomia daje teraz +%d komfortu." % (book.talents.ranks[4] * 3)
	score.text = "Komfort   %d / 100" % r.total
	score.add_theme_color_override("font_color", UI.MINT if r.total >= 70 else (UI.GOLD if r.total >= 50 else Finance.LOSS))
	bonus.text = "Baza i premie  %d     •     Straty  %d" % [r.base, r.noise + r.dirt + r.heat + r.crowd + r.light]
	var hints := [
		"Sąsiedzi przy pracy  %d   •   Rozsuń biurka" % r.noisy if r.noise else "Brak pracujących osób tuż obok",
		"%d%%   •   Sprzątaczka w zakładce Zespół" % floori(selected.dirt),
		"%d°C   •   %s" % [r.degrees, "Klimatyzacja" if r.cooled else ("Przyda się klimatyzator" if r.heat else "Aktywne komputery  %d" % r.pcs)],
		"Meble wokół  %d/8   •   Do 3 bez kary" % r.nearby,
		"Światło dzienne" if r.daylight else ("W zasięgu lampy" if r.lamp else "Postaw lampę do 2 pól od biurka")
	]
	var losses := [r.noise, r.dirt, r.heat, r.crowd, r.light]
	for i in factors.size():
		var loss: Label = factors[i].loss
		loss.text = "−%d" % losses[i] if losses[i] else "OK"
		loss.add_theme_color_override("font_color", Finance.LOSS if losses[i] else UI.MINT)
		factors[i].hint.text = hints[i]
	var price: int = game.conditions.CLEAN_PRICE
	clean_button.disabled = selected.dirt < 5.0 or book.balance < price
	clean_button.text = "Zleć sprzątanie    $%d" % price if selected.dirt >= 5.0 else "Sprzątanie od 5% brudu"


func _build_shop() -> void:
	for pc in [false, true]:
		var tile := Panel.new()
		shop.add_child(tile)
		tile.position = Vector2(18, 238 if pc else 55)
		tile.size = Vector2(310, 171)
		tile.add_theme_stylebox_override("panel", UI.box(UI.DEEP, UI.TILE, 8))
		var accent := UI.GOLD if pc else UI.MINT
		var icon := TextureRect.new()
		icon.texture = UI.icon("monitor" if pc else "desk", accent, 3)
		icon.position = Vector2(14, 14)
		tile.add_child(icon)
		var heading := UI.label(tile, "", 16, accent, true)
		heading.position = Vector2(55, 16)
		var dots: Array[Panel] = []
		for i in Gear.MAX_LEVEL:
			var dot := Panel.new()
			dot.position = Vector2(226 + 24 * i, 21)
			dot.size = Vector2(20, 9)
			tile.add_child(dot)
			dots.append(dot)
		var effects := UI.label(tile, "", 14, UI.TEXT)
		effects.position = Vector2(14, 49)
		effects.size = Vector2(282, 57)
		var buy := UI.action(tile, "", 282, 38)
		buy.position = Vector2(14, 118)
		UI.button(buy, accent, UI.DEEP)
		buy.pressed.connect(_buy.bind(pc))
		upgrades.append({"pc": pc, "heading": heading, "effects": effects, "dots": dots,
			"buy": buy, "accent": accent, "level": 0})
	cash = UI.label(shop, "", 14, UI.TEXT, true)
	cash.position = Vector2(19, 424)
	resale = UI.label(shop, "", 13, UI.MUTED)
	resale.position = Vector2(19, 451)


func _refresh_shop() -> void:
	var gear: Gear = selected.gear
	var worker: WorkerData = selected.assigned_worker
	var scenario: ScamDefinition = book.cases.get(worker.scam_id) if worker else null
	for row in upgrades:
		var pc: bool = row.pc
		var level := gear.pc_level if pc else gear.desk_level
		var price := gear.price(pc)
		var maxed := price == 0
		var idx := level - 1
		var target := mini(level, Gear.MAX_LEVEL - 1)
		if row.level != level:
			row.level = level
			row.heading.text = ("Komputer" if pc else "Biurko") + "   " + str(level) + "/3"
			for i in Gear.MAX_LEVEL:
				var ink: Color = row.accent if i < level else UI.EDGE
				row.dots[i].add_theme_stylebox_override("panel", UI.box(ink, Color.TRANSPARENT, 2))
		if pc:
			var speed := roundi(gear.speed() * 100)
			var next_speed := roundi(Gear.SPEED[target] * 100)
			var line := "Wydajność PC   %d%%" % speed
			if not maxed:
				line += "   →   %d%%" % next_speed
			if scenario:
				line += "\nRozmowa   %.1f s" % (scenario.duration_seconds / worker.work_speed())
				if not maxed:
					line += "   →   %.1f s" % (scenario.duration_seconds / worker.speed_at(Gear.SPEED[target]))
			else:
				line += "\nSzybsze rozmowy i zwykła obsługa"
			row.effects.text = line
		else:
			var drain := roundi(gear.drain() * 100)
			var comfort := "Premia do komfortu   +%d" % Gear.COMFORT[idx]
			var energy := "Zużycie przy biurku   %d%%" % drain
			if not maxed:
				comfort += "   →   +%d" % Gear.COMFORT[target]
				energy += "   →   %d%%" % roundi(Gear.DRAIN[target] * 100)
			row.effects.text = comfort + "\n" + energy
		var button: Button = row.buy
		button.disabled = maxed or price > book.balance
		if maxed:
			button.text = "Maksymalny poziom"
		elif button.disabled:
			button.text = "Koszt $%d   •   Brakuje $%d" % [price, price - book.balance]
		else:
			button.text = "Ulepsz do poz. %d    •    $%d" % [level + 1, price]
	cash.text = "Saldo    %s" % Finance.dollars(book.balance)
	resale.text = "Wartość przy sprzedaży    %s" % Finance.dollars(book.sell_price(game.station_value(selected)))


func _buy(pc: bool) -> void:
	if not is_instance_valid(selected) or not shop.is_visible_in_tree():
		return
	var cost: int = selected.gear.price(pc)
	if game.upgrade_station(selected, pc):
		var name_text := "Komputer" if pc else "Biurko"
		var level: int = selected.gear.pc_level if pc else selected.gear.desk_level
		game.toolbar.notify_player("%s    •    Poziom %d    •    −$%d" % [name_text, level, cost])
	_refresh_shop()
