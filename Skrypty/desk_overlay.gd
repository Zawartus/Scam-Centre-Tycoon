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
var values: Array[Label] = []
var details: Label
var staff: Button
var action: Button
var rest: Button
var tracked: WorkerData
var bars: Dictionary = {}
var alerts := {}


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
	UI.panel(card)
	title = UI.label(card, "", 18, UI.TEXT, true)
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
	person = _label(91, 56, 240, 32, 16, UI.TEXT, true)
	role = _label(91, 86, 242, 28, 13, UI.MUTED)
	job = _label(18, 130, 312, 28, 16, UI.MINT, true)
	meter = ProgressBar.new()
	stats.add_child(meter)
	meter.position = Vector2(18, 166)
	meter.max_value = 1.0
	meter.step = 0.0
	meter.show_percentage = false
	meter.add_theme_font_size_override("font_size", 1)
	meter.add_theme_stylebox_override("background", UI.box(UI.TILE))
	meter.add_theme_stylebox_override("fill", UI.box(UI.MINT))
	meter.size = Vector2(310, 9)
	countdown = _label(18, 181, 312, 28, 14, UI.GOLD)
	for i in 3:
		values.append(_label(18, 218 + i * 28, 314, 26, 14, UI.TEXT))
	details = _label(18, 306, 312, 87, 13, UI.MUTED)
	levels = _label(18, 396, 212, 28, 13, UI.GOLD, true)
	staff = UI.action(stats,"Kadry",85,29)
	staff.position = Vector2(243,396)
	staff.pressed.connect(_open_staff)
	rest = UI.action(stats, "Daj przerwę", 158, 38)
	rest.position = Vector2(170, 437)
	rest.tooltip_text = "Przerwa zachowuje stanowisko i postęp rozmowy. Zakończ ją, aby wrócić do pracy."
	rest.pressed.connect(_toggle_break)
	action = UI.action(stats, "Scamy   C", 144, 38)
	action.position = Vector2(18, 437)
	UI.button(action, UI.MINT, UI.DEEP)
	action.pressed.connect(_open_action)


func _label(x: int, y: int, width: int, height: int, px: int, ink: Color, bold := false) -> Label:
	var label := UI.label(stats, "", px, ink, bold)
	label.position = Vector2(x, y)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size = Vector2(width, height)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label


func _open_staff() -> void:
	if is_instance_valid(selected) and selected.has_worker():
		game.toolbar.company_panel.staff_id = selected.assigned_worker.employee_id
		game.toolbar.company_panel.tab = 2
		game.toolbar._company()


func _toggle_break() -> void:
	if is_instance_valid(selected) and selected.has_worker():
		game._on_break_requested(selected.assigned_worker)
		_refresh_card()


func _open_action() -> void:
	var occupied: bool = is_instance_valid(selected) and selected.has_worker()
	clear()
	if occupied:
		game.toolbar._toggle_cases()
	elif WorkerManager.employees.is_empty():
		game._set_views(false, true)
	else:
		game._set_views(true, false)


func clear() -> void:
	selected = null
	tracked = null
	card.hide()


func pick() -> void:
	var point := get_local_mouse_position()
	for index in alerts:
		if alerts[index].has_point(point):
			game.console.open_file(index)
			return
	for desk in bars:
		if is_instance_valid(desk) and bars[desk].has_point(point):
			_select(desk)
			return
	var hit: Sprite2D
	var cell_hit: Sprite2D
	for desk in game.placed_furniture:
		if not game._is_workplace(desk):
			continue
		if desk.is_pixel_opaque(desk.get_local_mouse_position()):
			if not hit or desk.global_position.y >= hit.global_position.y:
				hit = desk
		var distance: Vector2 = game.grid.get_global_transform().affine_inverse().basis_xform(desk.get_global_mouse_position() - desk.global_position)
		if absf(distance.x) <= game.gridSize.x / 2 and absf(distance.y) <= game.gridSize.y / 2:
			cell_hit = desk
	_select(hit if hit else cell_hit)


func _select(desk: Sprite2D) -> void:
	if not desk or selected == desk:
		clear()
		return
	selected = desk
	var center := desk.get_global_transform_with_canvas().origin
	card.position = Vector2(18 if center.x > size.x / 2 else size.x - card.size.x - 18, 85)
	card.show()
	_switch(false)


func _refresh_card() -> void:
	title.text = tr("Stanowisko  /  %02d") % selected.workplace_id
	levels.text = tr("Biurko  %d/5      •      Komputer  %d/5") % [selected.gear.desk_level, selected.gear.pc_level]
	var worker: WorkerData = selected.assigned_worker
	staff.visible = worker != null
	rest.visible = worker != null
	if worker == null:
		if action.size.x != 310:
			action.size.x = 310
		tracked = null
		face.texture = empty_icon
		person.text = "Wolne stanowisko"
		role.text = tr("Komfort  %d/100") % roundi(game.calculate_comfort(selected))
		job.text = "Brak pracownika"
		meter.value = 0
		countdown.text = ""
		for label in values:
			label.text = ""
		var hire: bool = WorkerManager.employees.is_empty()
		details.text = "Zatrudnij pracownika w zakładce Zespół." if hire else "W trybie Budowa kliknij biurko prawym przyciskiem, aby przypisać pracownika."
		action.text = "Otwórz rekrutację" if hire else "Przejdź do budowy"
		return
	if tracked != worker:
		tracked = worker
		face.texture = Portrait.new().make(worker)
		person.text = worker.employee_name
		action.text = "Scamy   C"
		action.size.x = 144
	rest.text = "Zakończ przerwę" if worker.on_break else "Daj przerwę"
	role.text = tr("Poz. %d    •    Pensja %d zł / dzień") % [worker.level(), worker.salary]
	var scenario: ScamDefinition = book.cases.get(worker.scam_id)
	job.text = scenario.display_name if scenario else "Zwykła obsługa"
	meter.value = worker.job_seconds / scenario.duration_seconds if scenario else 0.0
	if worker.on_break:
		var activity: String = {"wc":"Toaleta","food":"Posiłek","drink":"Napoje","game":"Gry","rest":"Odpoczynek"}.get(worker.activity,"Regeneracja energii")
		countdown.text = "Przerwa    •    " + activity
	elif worker.walk_left > 0.0:
		countdown.text = tr("W drodze do biurka    •    %.1f s") % worker.walk_left
	elif scenario:
		var left := worker.seconds_left(scenario.duration_seconds)
		countdown.text = tr("Pozostało %.1f s    •    Premia +%d zł") % [left, scenario.completion_bonus]
	else:
		countdown.text = tr("Przychód  %.2f zł/s") % book.base_rate(worker)
	values[0].text = tr("Energia  %d/100     Komfort  %d/100") % [roundi(worker.energy), roundi(worker.komfort)]
	values[1].text = tr("Morale  %d/100    Perswazja  %d/100") % [roundi(worker.hapiness), worker.sila_perswazji]
	values[2].text = tr("Pod presją  %d/100") % worker.praca_pod_presja
	if scenario:
		values[2].text += tr("    •    Ryzyko wpadki  %d%%") % roundi(book.mistake_chance(worker) * 100)
	details.text = tr("Udane rozmowy   %d     •     Wpadki   %d\nOstatnia wypłata za rozmowę   %s\nŁączny przychód   %s") % [
		worker.completed, worker.mistakes, Finance.dollars(worker.last_payout), Finance.dollars(worker.earned_total)]
	details.text += "\n" + worker.character_text()


func _process(delta: float) -> void:
	visible = game.office_visible()
	if not visible or not is_instance_valid(selected):
		clear()
	elif card.visible and conditions.visible:
		refresh_left -= delta
		if refresh_left <= 0.0:
			_refresh_conditions()
	elif card.visible and shop.visible:
		_refresh_shop()
	elif card.visible:
		_refresh_card()
	if visible:
		queue_redraw()


func _draw() -> void:
	bars.clear()
	alerts.clear()
	var story = book.campaign.story
	var mail_desk := -1
	if not book.campaign.inbox.is_empty() and not game.assigned_workers.is_empty():
		mail_desk = game.assigned_workers[book.campaign.inbox[0] % game.assigned_workers.size()].employee_id
	for desk in game.placed_furniture:
		if not game._is_workplace(desk):
			continue
		var transform_2d: Transform2D = desk.get_global_transform_with_canvas()
		var anchor := transform_2d.origin
		if desk == selected:
			draw_arc(anchor, 13, 0, TAU, 28, UI.GOLD, 2.0, true)
		var worker: WorkerData = desk.assigned_worker
		if not worker:
			continue
		var file: int = story.TYPES.get(worker.scam_id,-1)
		if file >= 0 and story.answers[file]<0 and story.losses[file]>0 and not alerts.has(file):
			_alert(transform_2d * Vector2(0,desk.get_rect().position.y-14),file)
		elif worker.employee_id == mail_desk:
			_alert(transform_2d * Vector2(0,desk.get_rect().position.y-14),-1)
		if worker.scam_id.is_empty():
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


func _alert(top: Vector2,index: int) -> void:
	var p := (top + Vector2(0,-62+roundf(3*sin(book.elapsed*4)))).round()
	if p.y<8 or p.y>size.y-100:
		return
	alerts[index] = Rect2(p-Vector2(20,5),Vector2(40,52))
	var pieces := [[-13,0,26,6],[-11,6,22,6],[-8,12,16,6],[-5,18,10,6],[-2,24,4,4],[-4,33,8,7]]
	for item in pieces:
		var r := Rect2(p+Vector2(item[0],item[1]),Vector2(item[2],item[3]))
		draw_rect(r.grow(2),Color("523a4c"))
	for item in pieces:
		draw_rect(Rect2(p+Vector2(item[0],item[1]),Vector2(item[2],item[3])),Color("ffea25"))


func _switch(show_shop: bool, show_conditions := false) -> void:
	stats.visible = not show_shop and not show_conditions
	shop.visible = show_shop
	conditions.visible = show_conditions
	for pair in [[stats_tab, stats], [shop_tab, shop], [conditions_tab, conditions]]:
		var active: bool = pair[1].visible
		UI.button(pair[0], UI.MINT if active else UI.TILE, UI.DEEP if active else UI.MUTED, 13)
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
		tile.position = Vector2(18, 114 + 62 * i)
		tile.size = Vector2(310, 56)
		tile.add_theme_stylebox_override("panel", UI.box(UI.DEEP))
		var caption := UI.label(tile, names[i], 14, UI.TEXT, true)
		caption.position = Vector2(12, 5)
		var loss := UI.label(tile, "", 14, UI.MINT, true)
		loss.position = Vector2(243, 4)
		loss.size = Vector2(55, 22)
		loss.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var hint := UI.label(tile, "", 12, UI.MUTED)
		hint.position = Vector2(12, 29)
		factors.append({"loss": loss, "hint": hint})
	clean_button = UI.action(conditions, "", 310, 38)
	clean_button.position = Vector2(18, 437)
	UI.button(clean_button, UI.MINT, UI.DEEP)
	clean_button.pressed.connect(_clean_desk)


func _clean_desk() -> void:
	if is_instance_valid(selected):
		game.conditions.clean_once(game, selected)
		_refresh_conditions()


func _refresh_conditions() -> void:
	refresh_left = 0.25
	var r: Dictionary = game.conditions.report(game, selected)
	score.text = tr("Komfort   %d / 100") % r.total
	score.add_theme_color_override("font_color", UI.MINT if r.total >= 70 else (UI.GOLD if r.total >= 50 else Finance.LOSS))
	bonus.text = tr("Baza i premie  %d     •     Straty  %d") % [r.base, r.noise + r.dirt + r.heat + r.crowd + r.light]
	var hints := [
		tr("Sąsiedzi przy pracy  %d   •   Rozsuń biurka") % r.noisy if r.noise else "Brak pracujących osób tuż obok",
		tr("%d%%   •   Sprzątaczka w zakładce Zespół") % floori(selected.dirt),
		"%d°C   •   %s" % [r.degrees, "Klimatyzacja" if r.cooled else ("Przyda się klimatyzator" if r.heat else tr("Aktywne komputery  %d") % r.pcs)],
		tr("Meble wokół  %d/8   •   Do 3 bez kary") % r.nearby,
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
	clean_button.text = tr("Zleć sprzątanie    %d zł") % price if selected.dirt >= 5.0 else "Sprzątanie od 5% brudu"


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
			dot.position = Vector2(206 + 19 * i, 21)
			dot.size = Vector2(15, 9)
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
			row.heading.text = ("Komputer" if pc else "Biurko") + "   " + str(level) + "/5"
			for i in Gear.MAX_LEVEL:
				var ink: Color = row.accent if i < level else UI.EDGE
				row.dots[i].add_theme_stylebox_override("panel", UI.box(ink, Color.TRANSPARENT, 2))
		if pc:
			var speed := roundi(gear.speed() * 100)
			var next_speed := roundi(Gear.SPEED[target] * 100)
			var line := tr("Wydajność PC   %d%%") % speed
			if not maxed:
				line += "   →   %d%%" % next_speed
			if scenario:
				line += tr("\nRozmowa   %.1f s") % (scenario.duration_seconds / worker.work_speed())
				if not maxed:
					line += "   →   %.1f s" % (scenario.duration_seconds / worker.speed_at(Gear.SPEED[target]))
			else:
				line += "\nSzybsze rozmowy i zwykła obsługa"
			row.effects.text = line
		else:
			var drain := roundi(gear.drain() * 100)
			var comfort := tr("Premia do komfortu   +%d") % Gear.COMFORT[idx]
			var energy := tr("Zużycie przy biurku   %d%%") % drain
			if not maxed:
				comfort += "   →   +%d" % Gear.COMFORT[target]
				energy += "   →   %d%%" % roundi(Gear.DRAIN[target] * 100)
			row.effects.text = comfort + "\n" + energy
		var button: Button = row.buy
		button.disabled = maxed or price > book.balance
		if maxed:
			button.text = "Maksymalny poziom"
		elif button.disabled:
			button.text = tr("Koszt %d zł   •   Brakuje %d zł") % [price, price - book.balance]
		else:
			button.text = tr("Ulepsz do poz. %d    •    %d zł") % [level + 1, price]
	cash.text = tr("Saldo    %s") % Finance.dollars(book.balance)
	resale.text = tr("Wartość przy sprzedaży    %s") % Finance.dollars(book.sell_price(game.station_value(selected)))


func _buy(pc: bool) -> void:
	if not is_instance_valid(selected) or not shop.is_visible_in_tree():
		return
	var cost: int = selected.gear.price(pc)
	if game.upgrade_station(selected, pc):
		var name_text := "Komputer" if pc else "Biurko"
		var level: int = selected.gear.pc_level if pc else selected.gear.desk_level
		game.toolbar.notify_player(tr("%s    •    Poziom %d    •    −%d zł") % [name_text, level, cost])
	_refresh_shop()
