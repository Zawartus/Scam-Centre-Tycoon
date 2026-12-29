extends Control

# Ten widok podaje tylko wybór gracza. Przydział zatwierdza główna scena.
signal chosen(desk: Sprite2D)
signal canceled
const UI = preload("res://Skrypty/ui_style.gd")
const Portrait = preload("res://Skrypty/Workers/portrait.gd")
const Hint = preload("res://Grid/grid_cell.gd").Hint
var worker: WorkerData
var panel := PanelContainer.new()
var portrait := TextureRect.new()
var person: Label
var summary: Label
var heading: Label
var prompt: Label
var list := VBoxContainer.new()
var scroll := ScrollContainer.new()
var badges := Control.new()
var desks: Array[Sprite2D] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(badges)
	badges.mouse_filter = MOUSE_FILTER_IGNORE
	badges.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(panel)
	UI.panel(panel)
	var margin := MarginContainer.new()
	for side in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 13)
	margin.add_child(column)
	UI.label(column, "Wybierz biurko", 24, UI.TEXT)
	var row := UI.row(column, 12)
	portrait.custom_minimum_size = Vector2(54, 54)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = TEXTURE_FILTER_NEAREST
	row.add_child(portrait)
	var bio := VBoxContainer.new()
	bio.alignment = BoxContainer.ALIGNMENT_CENTER
	bio.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(bio)
	person = UI.label(bio, "", 20, UI.TEXT)
	person.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	summary = UI.label(bio, "", 15, UI.MUTED)
	column.add_child(HSeparator.new())
	heading = UI.label(column, "", 20, UI.TEXT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(scroll)
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	prompt = UI.label(column, "", 15, UI.MUTED)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var back := UI.action(column, "Wróć do karty    Esc", 0, 36)
	back.pressed.connect(canceled.emit)
	resized.connect(_arrange, CONNECT_DEFERRED)
	WorkerManager.worker_stats_changed.connect(_refresh_summary)


func open(game, person_data: WorkerData) -> void:
	worker = person_data
	portrait.texture = Portrait.new().make(worker)
	person.text = worker.employee_name
	person.tooltip_text = worker.employee_name
	_refresh_summary()
	show()
	for item in game.placed_furniture:
		if game._is_workplace(item) and not item.has_worker():
			_add_desk(item, roundi(game.calculate_comfort(item)))
	heading.text = "Wolne biurka   (%d)" % desks.size()
	var message := "Kliknij biurko albo jego numer."
	if desks.is_empty():
		message = "Brak wolnych biurek."
	inform(message, UI.MUTED)
	scroll.scroll_vertical = 0
	_arrange()


func _refresh_summary() -> void:
	if worker:
		summary.text = "Energia  %d/100" % roundi(worker.energy)
		summary.add_theme_color_override("font_color", UI.GOLD if worker.is_tired() else UI.MUTED)


func inform(message: String, tint := UI.GOLD) -> void:
	prompt.text = message
	prompt.add_theme_color_override("font_color", tint)


func _add_desk(desk, comfort: int) -> void:
	desks.append(desk)
	desk.occupied_cells[0].show_hint(Hint.AFFECTED)
	var id := str(desk.workplace_id)
	var row := UI.action(list, "Biurko " + id, 0, 52)
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.icon = UI.icon("desk", UI.SKY)
	UI.button(row, UI.PANEL, UI.TEXT, 18)
	var score := UI.label(row, "Komfort  %d" % comfort, 15, UI.MUTED)
	score.set_anchors_preset(PRESET_CENTER_RIGHT)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score.offset_left = -103
	score.offset_right = -13
	score.offset_top = -16
	score.offset_bottom = 4
	var meter := ProgressBar.new()
	meter.mouse_filter = MOUSE_FILTER_IGNORE
	meter.show_percentage = false
	meter.add_theme_stylebox_override("background", UI.box(UI.EDGE))
	meter.add_theme_stylebox_override("fill", UI.box(UI.SKY))
	meter.value = comfort
	row.add_child(meter)
	meter.set_anchors_preset(PRESET_CENTER_RIGHT)
	meter.offset_left = -92
	meter.offset_right = -13
	meter.offset_top = 8
	meter.offset_bottom = 13
	var badge := UI.action(badges, id, 34, 22)
	UI.button(badge, UI.SKY, UI.DEEP, 16)
	var frame := UI.box(UI.SKY, UI.DEEP, 6, 2)
	badge.add_theme_stylebox_override("normal", frame)
	badge.tooltip_text = "Biurko " + id + "   •   Komfort %d/100" % comfort
	for button in [badge, row]:
		button.pressed.connect(chosen.emit.bind(desk))
		button.mouse_entered.connect(_emphasize.bind(row, badge, true))
		button.mouse_exited.connect(_emphasize.bind(row, badge, false))


func _emphasize(row: Button, badge: Button, active: bool) -> void:
	row.self_modulate = Color("ffe6ac") if active else Color.WHITE
	badge.scale = Vector2.ONE * (1.15 if active else 1.0)


func _arrange() -> void:
	panel.position = Vector2(size.x - 302, 68)
	panel.size = Vector2(286, size.y - 136)
	for i in desks.size():
		var marker: Button = badges.get_child(i)
		marker.pivot_offset = marker.size / 2.0
		var point := desks[i].get_global_transform_with_canvas().origin
		marker.position = (point + Vector2(0, 12) - marker.pivot_offset).round()


func close() -> void:
	hide()
	for desk in desks:
		if is_instance_valid(desk) and not desk.occupied_cells.is_empty():
			desk.occupied_cells[0].show_hint(Hint.CLEAR)
	desks.clear()
	worker = null
	portrait.texture = null
	for container in [list, badges]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
