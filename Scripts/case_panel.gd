extends ColorRect

const UI = preload("res://Skrypty/ui_style.gd")
const Portrait = preload("res://Skrypty/Workers/portrait.gd")
const Economy = preload("res://Skrypty/economy.gd")
const RED := Color("ff9389")
var animation: Control
var elapsed := 0.0
signal team_requested

var book: Economy
var assignee: WorkerData
var team_rows: Array[Dictionary] = []
var assignment_info: Label
var board: Panel
var page: Control
var back: Button
var section := "list"
var current: ScamDefinition
var encounter: ScamEncounter
var xp: Label
var face: TextureRect
var speech: Label
var chapter: Label
var meter: ProgressBar
var risk: Label
var amount: Label
var actions: VBoxContainer
var writing: Tween
var busy := false
var previous := 0


var sfx


func setup(audio) -> void:
	sfx = audio
	book = ScamManager.economy
	set_process(false)
	color = Color("080f1ade")
	mouse_force_pass_scroll_events = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board = Panel.new()
	add_child(board)
	UI.panel(board)
	board.set_anchors_preset(Control.PRESET_CENTER)
	board.position = (size - Vector2(980, 562)) / 2
	board.size = Vector2(980, 562)
	back = UI.action(board, "Zamknij   Esc", 144, 36)
	back.position = Vector2(806, 24)
	back.size = back.custom_minimum_size
	back.pressed.connect(go_back)
	book.changed.connect(_tick)
	visibility_changed.connect(func():
		if not visible:
			assignee = null)
	WorkerManager.employees_changed.connect(_refresh_staff)
	hide()


func open(worker: WorkerData = null) -> void:
	assignee = worker if WorkerManager.employees.has(worker) else null
	show()
	_list()


func go_back() -> void:
	if section == "list":
		hide()
	else:
		_list()


func _page(mode: String, title: String, accent: Color) -> void:
	team_rows.clear()
	if writing:
		writing.kill()
	if page:
		board.remove_child(page)
		page.queue_free()
	page = Control.new()
	board.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = MOUSE_FILTER_IGNORE
	section = mode
	set_process(false)
	back.text = "Zamknij   Esc" if mode == "list" else "Wróć   Esc"
	_label(title, 30, 20, 750, 44, 24, accent, true)
	_block(30, 79, 920, 2, UI.TILE, 0)
	encounter = null
	busy = false


func _label(text: String, x: int, y: int, w: int, h: int, px: int, ink: Color, bold := false) -> Label:
	var item := UI.label(page, text, px, ink, bold)
	item.position = Vector2(x, y)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.size = Vector2(w, h)
	item.mouse_filter = MOUSE_FILTER_IGNORE
	return item


func _block(x: int, y: int, w: int, h: int, fill: Color, radius := 8) -> Panel:
	var panel := Panel.new()
	page.add_child(panel)
	panel.position = Vector2(x, y)
	panel.size = Vector2(w, h)
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UI.box(fill, Color.TRANSPARENT, radius))
	return panel


func _action(text: String, x: int, y: int, w: int, callback: Callable, accent := UI.MINT) -> Button:
	var button := UI.action(page, text, w, 42)
	button.position = Vector2(x, y)
	button.size = button.custom_minimum_size
	button.pressed.connect(callback)
	UI.button(button, accent, UI.DEEP)
	return button


func _client(def: ScamDefinition, x: int, y: int, side: int) -> TextureRect:
	var data := WorkerData.new()
	data.employee_id = 1001 + book.cases.values().find(def)
	data.employee_name = def.client
	var portrait := TextureRect.new()
	portrait.texture = Portrait.new().make(data)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.position = Vector2(x, y)
	portrait.size = Vector2(side, side)
	portrait.pivot_offset = portrait.size / 2
	portrait.mouse_filter = MOUSE_FILTER_IGNORE
	page.add_child(portrait)
	return portrait


func _refresh_staff() -> void:
	if not visible:
		return
	if assignee and not WorkerManager.employees.has(assignee):
		assignee = null
	if section == "list":
		_list()
	elif section == "team":
		_team()


func _tick() -> void:
	if visible and section == "list" and xp.get_meta("total") != book.office.total():
		_list()


func _list() -> void:
	var heading := "Zadanie    /    " + assignee.employee_name if assignee else "Scamy    /    Lista rozmów"
	_page("list", heading, UI.TEXT)
	var total := book.office.total()
	var step := Economy.OfficeProgress.PER_LEVEL
	var value := total % step
	xp = _label("Biuro   •   Poz. %d" % book.office_level(), 30, 86, 164, 34, 17, UI.GOLD, true)
	xp.set_meta("total", total)
	_block(192, 99, 210, 9, UI.TILE, 4)
	if value > 0:
		_block(192, 99, roundi(210.0 * value / step), 9, UI.GOLD, 4)
	_label("%d / %d XP" % [value, step], 418, 86, 135, 34, 15, UI.TEXT, true)
	var next := "Wszystkie rozmowy są dostępne"
	for scenario: ScamDefinition in book.cases.values():
		if scenario.required_level > book.office_level():
			next = "Następna rozmowa za %d XP    •    Poz. %d" % [
				Economy.OfficeProgress.required(scenario.required_level) - total, scenario.required_level]
			break
	var goal := _label(next, 545, 86, 405, 34, 15, UI.MINT, true)
	goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if assignee:
		var job: ScamDefinition = book.cases.get(assignee.scam_id)
		var place := "Biurko %02d" % assignee.workplace_id if assignee.has_workplace() else "Bez stanowiska"
		_label("%s    •    Obecne zadanie    /    %s" % [place, job.display_name if job else "Zwykła obsługa"],
			30, 118, 920, 25, 16, UI.SKY)
	else:
		_label("XP za nowy rekord w każdej kategorii     •     Biurka +%d     /     Pracownicy +%d     /     Dekoracje +%d" % [
			Economy.OfficeProgress.DESK, Economy.OfficeProgress.HIRE, Economy.OfficeProgress.DECOR],
			30, 118, 920, 25, 14, UI.MUTED)
	var y := 155
	for def: ScamDefinition in book.cases.values():
		var won: bool = ScamManager.is_unlocked(def)
		var locked := book.office_level() < def.required_level
		var tint := UI.MUTED if locked else (UI.MINT if won else UI.GOLD)
		_block(30, y, 920, 80, UI.DEEP if locked else UI.PANEL)
		var avatar := _client(def, 44, y + 12, 60)
		if locked:
			avatar.modulate = Color("818ca2")
		_label(def.display_name, 124, y + 10, 392, 30, 18, UI.TEXT if not locked else UI.MUTED, true)
		var detail := "%s    •    Nagroda do $%d" % [def.client, def.base_payout]
		if won:
			detail = "Zespół %d/%d    •    Bazowo %d s    •    +$%d" % [
				ScamManager.assigned_count(String(def.id)), ScamManager.MAX_ASSIGNED, def.duration_seconds, def.completion_bonus]
		_label(detail, 124, y + 42, 405, 28, 14, UI.MUTED)
		var state := "Odblokowano" if won else "Do rozegrania"
		if locked:
			state = "Poz. %d   •   za %d XP" % [def.required_level, Economy.OfficeProgress.required(def.required_level) - total]
		_label(state, 540, y + 20, 170, 45, 15, tint, true)
		if won and assignee:
			var same := assignee.scam_id == String(def.id)
			var full := ScamManager.assigned_count(String(def.id)) >= ScamManager.MAX_ASSIGNED
			var caption := "Odepnij" if same else ("Limit miejsc" if full else "Przypisz")
			var shortcut := _action(caption, 735, y + 21, 192, _choose_task.bind(def), UI.GOLD if same else tint)
			shortcut.disabled = full and not same
		else:
			var button := _action("Zarządzaj" if won else ("Zablokowany" if locked else "Rozpocznij"), 735, y + 21, 192, _select.bind(def), tint)
			button.disabled = locked
		y += 89
	if assignee:
		_label("Zadanie rozpocznie się po zajęciu biurka. Zmiana zadania zeruje postęp bieżącej rozmowy.", 30, 510, 915, 34, 15, UI.MUTED)
	else:
		_label("Osiągnij wymagany poziom i wygraj rozmowę, aby przypisać scam nawet 3 pracownikom.", 30, 510, 915, 34, 14, UI.MUTED)


func _choose_task(def: ScamDefinition) -> void:
	if not visible or not assignee or not WorkerManager.employees.has(assignee):
		return
	var id := "" if assignee.scam_id == String(def.id) else String(def.id)
	if not assignee.scam_id.is_empty() and assignee.job_seconds > 0.0:
		_page("confirm", "Zadanie    /    " + assignee.employee_name, UI.TEXT)
		var task := "Zwykła obsługa" if id.is_empty() else def.display_name
		_label("Nowe zadanie    •    " + task, 62, 151, 860, 62, 26, UI.GOLD)
		_label("Zmiana zadania przerwie trwającą rozmowę i wyzeruje jej postęp. Przerwa przy biurku pozwala go zachować.", 62, 222, 780, 80, 19, UI.TEXT)
		_action("Potwierdź zmianę", 62, 340, 224, _apply_task.bind(id))
		_action("Wróć", 302, 340, 145, _list, UI.MUTED)
		return
	_apply_task(id)


func _apply_task(id: String) -> void:
	if not visible or not assignee:
		return
	if ScamManager.assign(assignee, id):
		sfx.play(&"key")
		hide()
	else:
		sfx.play(&"blocked")
		_list()


func _select(def: ScamDefinition) -> void:
	current = def
	if ScamManager.is_unlocked(def):
		_team()
	elif ScamManager.available(def):
		_begin()


func _begin() -> void:
	_page("encounter", current.display_name, UI.TEXT)
	encounter = ScamManager.start_encounter(current)
	if encounter == null:
		_list()
		return
	back.text = "Przerwij   Esc"
	previous = 0
	_block(30, 104, 264, 422, UI.DEEP)
	face = _client(current, 52, 126, 220)
	animation = Control.new()
	face.add_child(animation)
	animation.mouse_filter = MOUSE_FILTER_IGNORE
	animation.draw.connect(_animate_call)
	elapsed = 0.0
	set_process(true)
	face.scale = Vector2(0.88, 0.88)
	face.create_tween().tween_property(face, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_label(current.client, 50, 354, 230, 36, 20, UI.TEXT, true)
	_label(current.brief, 50, 395, 225, 118, 14, UI.MUTED)
	chapter = _label("", 324, 100, 620, 30, 14, UI.MINT, true)
	speech = _label("", 324, 140, 610, 98, 21, UI.TEXT, true)
	actions = VBoxContainer.new()
	page.add_child(actions)
	actions.position = Vector2(324, 254)
	actions.size = Vector2(615, 154)
	actions.add_theme_constant_override("separation", 9)
	meter = ProgressBar.new()
	page.add_child(meter)
	meter.position = Vector2(324, 460)
	meter.size = Vector2(615, 11)
	meter.max_value = current.max_suspicion
	meter.show_percentage = false
	meter.add_theme_stylebox_override("background", UI.box(UI.TILE))
	risk = _label("", 324, 417, 615, 35, 15, UI.TEXT, true)
	amount = _label("", 324, 481, 620, 42, 15, UI.GOLD, true)
	_meter(0, current.max_suspicion)
	encounter.step_started.connect(_step)
	encounter.choice_made.connect(_reaction)
	encounter.suspicion_changed.connect(_meter)
	encounter.finished.connect(_finish)
	sfx.play(&"dial")
	encounter.start()


func _process(delta: float) -> void:
	elapsed += delta
	animation.queue_redraw()


func _animate_call() -> void:
	# Portrety zespołu mają stałą siatkę 40 × 40 pikseli.
	var scale_px := face.size.x / 40.0
	var talking := speech.visible_ratio < 1.0
	var ink := Color("292638")
	if talking and sin(elapsed * 24.0) > -0.15:
		animation.draw_rect(Rect2(Vector2(17, 23) * scale_px, Vector2(6, 2) * scale_px), ink)
	if previous > current.safe_suspicion:
		for i in 3:
			animation.draw_rect(Rect2(Vector2(13 + i * 2, 14 + i) * scale_px, Vector2(2, 1) * scale_px), ink)
			animation.draw_rect(Rect2(Vector2(25 - i * 2, 14 + i) * scale_px, Vector2(2, 1) * scale_px), ink)
	animation.draw_rect(Rect2(0, 193, 220, 27), Color("10192acc"))
	var tint := RED if previous > current.safe_suspicion else UI.MINT
	for i in 34:
		var wave := absf(sin(i * 0.91 + elapsed * 6.0) * cos(i * 0.37 - elapsed * 9.0))
		var h := 2.0 + wave * (18.0 if talking else 3.0)
		animation.draw_rect(Rect2(9 + i * 6, 206 - h / 2, 3, h), tint)


func _clear_actions() -> void:
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()


func _say(line: String) -> void:
	if writing:
		writing.kill()
	speech.text = line
	speech.visible_ratio = 0
	writing = speech.create_tween()
	writing.tween_property(speech, "visible_ratio", 1.0, clampf(line.length() * 0.018, 0.25, 1.5))


func _step(step: ScamStep, index: int) -> void:
	busy = false
	_clear_actions()
	chapter.add_theme_color_override("font_color", UI.MINT)
	chapter.text = "ROZMOWA   %d / %d     •     %s" % [index + 1, current.steps.size(), current.client.to_upper()]
	_say(step.prompt)
	for i in step.choices.size():
		var b := UI.action(actions, "    %d     %s" % [i + 1, step.choices[i].text], 600, 44)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UI.button(b, UI.TILE, UI.TEXT, 15)
		b.pressed.connect(_choose.bind(i))


func _choose(index: int) -> void:
	if busy or not encounter:
		return
	busy = true
	encounter.choose(index)


func _reaction(choice: ScamChoice) -> void:
	sfx.play(&"click")
	if encounter.suspicion >= current.max_suspicion:
		return
	_clear_actions()
	_say(choice.client_reaction)
	var delta := encounter.suspicion - previous
	previous = encounter.suspicion
	var ink := RED if delta > 0 else UI.MINT
	chapter.text = "REAKCJA    /    Podejrzliwość %+d" % delta
	chapter.add_theme_color_override("font_color", ink)
	var pulse := face.create_tween()
	pulse.tween_property(face, "modulate", Color.WHITE.lerp(ink, 0.45), 0.15)
	pulse.tween_property(face, "modulate", Color.WHITE, 0.35)
	var line := UI.label(actions, "Ty: „%s”" % choice.text, 15, UI.MUTED)
	line.custom_minimum_size.y = 56
	var next := UI.action(actions, "Dalej", 600, 44)
	UI.button(next, UI.MINT, UI.DEEP, 15)
	next.pressed.connect(encounter.advance, CONNECT_ONE_SHOT)


func _meter(value: int, maximum: int) -> void:
	var chance := roundi(current.report_chance(value) * 100)
	var ink := UI.MINT if chance == 0 else (RED if chance >= 50 else UI.GOLD)
	meter.add_theme_stylebox_override("fill", UI.box(ink))
	meter.create_tween().tween_property(meter, "value", value, 0.32)
	risk.text = "Podejrzliwość   %d / %d          Ryzyko porażki   %d%%" % [value, maximum, chance]
	amount.text = "Możliwa wypłata   $%d     •     Porażka   $0" % (0 if value >= maximum else current.payout_for(value))


func _finish(reported: bool, payout: int, suspicion: int) -> void:
	if reported:
		sfx.play(&"vibrate")
	elif payout > 0:
		sfx.play(&"money")
	_page("result", current.display_name, UI.TEXT)
	var ink := RED if reported else UI.MINT
	_client(current, 56, 149, 260)
	_label("Klient się rozłączył" if reported else "Scam odblokowany", 357, 151, 565, 55, 27, ink, true)
	_label("Podejrzliwość  %d / %d    •    Wypłata  $%d" % [suspicion, current.max_suspicion, payout], 357, 219, 560, 44, 19, UI.GOLD, true)
	var summary := "Klient zgłosił rozmowę. Zainteresowanie policji wynosi %d/100." % book.heat
	if not reported:
		summary = "Wypłata trafiła na konto. Przypisz do 3 osób. Każda dostanie premię $%d za ukończoną rozmowę (bazowo %d s)." % [current.completion_bonus, current.duration_seconds]
	_label(summary, 357, 276, 535, 85, 17, UI.MUTED)
	if assignee and not reported:
		_action("Przypisz zadanie", 357, 389, 258, _choose_task.bind(current))
	else:
		_action("Spróbuj ponownie" if reported else "Przypisz pracownikowi", 357, 389, 258, _begin if reported else _team)
	_action("Lista rozmów", 633, 389, 190, _list, UI.MUTED)


func _team() -> void:
	_page("team", current.display_name + "    /    Zespół", UI.TEXT)
	assignment_info = _label("", 30, 94, 920, 38, 16, UI.GOLD, true)
	_refresh_assignments()
	if WorkerManager.employees.is_empty():
		_label("Nie masz jeszcze pracowników. Scenariusz pozostaje odblokowany.", 90, 202, 800, 70, 20, UI.TEXT, true)
		_action("Otwórz rekrutację", 90, 300, 240, _recruit)
		return
	var scroll := ScrollContainer.new()
	page.add_child(scroll)
	scroll.position = Vector2(30, 145)
	scroll.size = Vector2(920, 347)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var roster := VBoxContainer.new()
	scroll.add_child(roster)
	roster.size_flags_horizontal = SIZE_EXPAND_FILL
	roster.add_theme_constant_override("separation", 8)
	for worker in WorkerManager.employees:
		var panel := PanelContainer.new()
		roster.add_child(panel)
		var style := UI.box(UI.PANEL)
		style.set_content_margin_all(12)
		panel.add_theme_stylebox_override("panel", style)
		var row := UI.row(panel, 15)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture = Portrait.new().make(worker)
		icon.texture_filter = TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = Vector2(52, 52)
		row.add_child(icon)
		var name_label := UI.label(row, worker.employee_name, 16, UI.TEXT, true)
		name_label.custom_minimum_size.x = 195
		name_label.clip_text = true
		var status := UI.label(row, "", 14, UI.MUTED)
		status.size_flags_horizontal = SIZE_EXPAND_FILL
		var button := UI.action(row, "", 165, 40)
		button.size_flags_vertical = SIZE_SHRINK_CENTER
		team_rows.append({"person": worker, "status": status, "button": button})
		button.pressed.connect(_assign.bind(worker))
	_refresh_assignments()
	_label("Przerwa zatrzymuje postęp. Zmiana lub odpięcie scamu anuluje niedokończoną rozmowę.", 30, 499, 920, 45, 14, UI.MUTED)


func _refresh_assignments() -> void:
	var count: int = ScamManager.assigned_count(String(current.id))
	var full: bool = count >= ScamManager.MAX_ASSIGNED
	assignment_info.text = "Przypisano %d/%d    •    Bazowo %d s na rozmowę    •    Premia +$%d" % [
		count, ScamManager.MAX_ASSIGNED, current.duration_seconds, current.completion_bonus]
	if full:
		assignment_info.text += "    •    Brak wolnych miejsc"
	for row in team_rows:
		_row(row.person, row.status, row.button, full)


func _row(worker: WorkerData, status: Label, button: Button, full: bool) -> void:
	var active: ScamDefinition = book.cases.get(worker.scam_id)
	var same := active == current
	status.text = active.display_name if active else "Bez scamu"
	if worker.on_break or worker.on_auto_break:
		status.text += "    •    Przerwa"
	elif not worker.has_workplace():
		status.text += "    •    Bez biurka"
	else:
		status.text += "    •    Biurko %d" % worker.workplace_id
		status.text += "    •    %.1f s" % (current.duration_seconds / worker.work_speed())
	status.add_theme_color_override("font_color", UI.MINT if same else UI.MUTED)
	button.text = "Odepnij" if same else ("Zmień scam" if active else "Przypisz")
	button.disabled = full and not same
	if button.disabled:
		button.text = "Limit 3/3"
	UI.button(button, UI.TILE if same else UI.MINT, UI.TEXT if same else UI.DEEP)


func _assign(worker: WorkerData) -> void:
	var id := "" if worker.scam_id == String(current.id) else String(current.id)
	ScamManager.assign(worker, id)
	_refresh_assignments()


func _recruit() -> void:
	hide()
	team_requested.emit()
