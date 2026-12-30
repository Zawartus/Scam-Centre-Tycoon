extends Control

# Ten widok podaje tylko wybór gracza. Przydział zatwierdza główna scena.
signal chosen(desk: Sprite2D)
signal canceled
const ROUTE := Color("87edbf")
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
var routes := {}
var preview_desk: Sprite2D
var _office
var _phase := 0.0
var _line := PackedVector2Array()


func _ready() -> void:
	set_process(false)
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
	_office = game
	worker = person_data
	portrait.texture = Portrait.new().make(worker)
	person.text = worker.employee_name
	person.tooltip_text = worker.employee_name
	_refresh_summary()
	show()
	for item in game.placed_furniture:
		if game._is_workplace(item) and not item.has_worker():
			desks.append(item)
	routes = game.walks.desk_routes(worker, desks)
	var first: Sprite2D = null
	for desk in desks:
		_add_desk(desk, roundi(game.calculate_comfort(desk)))
		if not first and not routes[desk].is_empty():
			first = desk
	heading.text = "Wolne biurka   (%d)" % desks.size()
	var message := "Kliknij biurko albo jego numer."
	if desks.is_empty():
		message = "Brak wolnych biurek."
	inform(message, UI.MUTED)
	scroll.scroll_vertical = 0
	_arrange()
	if not desks.is_empty():
		preview(first if first else desks[0])


func _refresh_summary() -> void:
	if worker:
		summary.text = "Energia  %d/100" % roundi(worker.energy)
		summary.add_theme_color_override("font_color", UI.GOLD if worker.is_tired() else UI.MUTED)


func inform(message: String, tint := UI.GOLD) -> void:
	prompt.text = message
	prompt.add_theme_color_override("font_color", tint)


func _add_desk(desk, comfort: int) -> void:
	var path: Array = routes[desk]
	var reachable := not path.is_empty()
	var color := ROUTE if reachable else UI.GOLD
	desk.occupied_cells[0].show_hint(Hint.AFFECTED if reachable else Hint.CAUTION)
	var id := str(desk.workplace_id)
	var row := UI.action(list, "", 0, 62)
	UI.button(row, UI.PANEL, UI.TEXT, 18)
	var icon := TextureRect.new()
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.texture = UI.icon("desk", color)
	icon.position = Vector2(10,21)
	row.add_child(icon)
	var title := UI.label(row, "Biurko " + id, 18)
	title.position = Vector2(40,8)
	var status := UI.label(row, _distance_text(path.size()), 15, color)
	status.position = Vector2(40,32)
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
	var badge := UI.action(badges, id if reachable else "! " + id, 34 if reachable else 46, 24)
	UI.button(badge, color, UI.DEEP, 16)
	badge.tooltip_text = "Biurko " + id + "   •   Komfort %d/100" % comfort
	if not reachable:
		badge.tooltip_text += "\nPrzydział bez marszu"
	for button in [badge, row]:
		button.pressed.connect(chosen.emit.bind(desk))
		button.mouse_entered.connect(preview.bind(desk))
		button.focus_entered.connect(preview.bind(desk))


# Liczymy przejścia między środkami pól, bez krótkiego ruchu przy krześle.
func _distance_text(cells: int) -> String:
	if cells == 0:
		return "Brak drogi"
	var count := cells - 1
	if count == 0:
		return "Tuż obok"
	if count == 1:
		return "1 pole"
	if count % 10 in [2,3,4] and count % 100 not in [12,13,14]:
		return "%d pola" % count
	return "%d pól" % count


func preview(desk: Sprite2D) -> void:
	if not desk or not routes.has(desk):
		return
	var reachable: bool = not routes[desk].is_empty()
	if reachable:
		inform("Kliknij biurko albo jego numer.", UI.MUTED)
	else:
		inform("Przydział bez marszu.")
	if preview_desk == desk:
		return
	preview_desk = desk
	for i in desks.size():
		var active := desks[i] == desk
		var tint := UI.GOLD if routes[desks[i]].is_empty() else ROUTE
		var row: Button = list.get_child(i)
		var badge: Button = badges.get_child(i)
		var style := UI.box(UI.TILE if active else UI.PANEL, tint if active else UI.EDGE, 4, 2)
		row.add_theme_stylebox_override("normal", style)
		row.add_theme_stylebox_override("hover", UI.box(UI.TILE, tint, 4, 2))
		badge.scale = Vector2.ONE * (1.15 if active else 1.0)
		badge.add_theme_stylebox_override("normal", UI.box(tint, UI.DEEP, 5, 2))
	_phase = 0
	_route_line()


# Punkty wyliczamy z tej samej siatki co chód. Ruch zatrzymuje się na czas
# wyboru, więc podgląd pokazuje drogę z bieżącej pozycji pracownika.
func _route_line() -> void:
	_line.clear()
	if preview_desk and not routes[preview_desk].is_empty():
		var canvas: Transform2D = _office.get_canvas_transform()
		var actor = _office.walks.actors[worker]
		_line = canvas * actor.approach_guide(routes[preview_desk], preview_desk)
	set_process(_line.size() > 1)
	queue_redraw()


func _process(delta: float) -> void:
	_phase = fmod(_phase + delta * 42.0, 22.0)
	queue_redraw()


func _draw() -> void:
	if _line.size() < 2:
		return
	draw_polyline(_line, UI.DEEP, 7.0)
	draw_polyline(_line, ROUTE, 3.0)
	var offset := _phase
	for i in range(1, _line.size()):
		var begin := _line[i-1]
		var segment := _line[i] - begin
		var length := segment.length()
		while offset < length:
			var dot := (begin + segment.normalized() * offset).round()
			draw_rect(Rect2(dot - Vector2(3,3), Vector2(6,6)), UI.DEEP)
			draw_rect(Rect2(dot - Vector2(2,2), Vector2(4,4)), Color.WHITE)
			offset += 22.0
		offset -= length
	draw_circle(_line[0], 8, UI.DEEP)
	draw_circle(_line[0], 5, ROUTE)
	draw_circle(_line[-1], 7, UI.DEEP)
	draw_circle(_line[-1], 4, Color.WHITE)


func _arrange() -> void:
	panel.position = Vector2(size.x - 302, 68)
	panel.size = Vector2(286, size.y - 136)
	for i in desks.size():
		var marker: Button = badges.get_child(i)
		marker.pivot_offset = marker.size / 2.0
		var point := desks[i].get_global_transform_with_canvas().origin
		marker.position = (point + Vector2(0, 12) - marker.pivot_offset).round()
	_route_line()


func close() -> void:
	hide()
	preview_desk = null
	_office = null
	routes.clear()
	_route_line()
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
