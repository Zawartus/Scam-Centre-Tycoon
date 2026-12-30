extends Control

signal close_requested
signal profile_selected
signal locate_requested(worker: WorkerData)
signal break_requested(worker: WorkerData)
signal auto_breaks_toggled(worker: WorkerData, enabled: bool)
signal assignment_requested(worker: WorkerData)
const UI = preload("res://Skrypty/ui_style.gd")

@export var employee_card_scene: PackedScene
@onready var window_panel: PanelContainer = $CenterContainer/PanelContainer
@onready var column: VBoxContainer = window_panel.get_node("MarginContainer/VBoxContainer")
@onready var drag_handle: Label = column.get_node("Label")
@onready var tabs: TabContainer = column.get_node("Taby")
@onready var candidate_list: VBoxContainer = tabs.get_node("Kandydaci/CandidateList")
@onready var worker_list: VBoxContainer = tabs.get_node("Pracownicy/WorkerList")
@onready var empty_team: Label = tabs.get_node("Pracownicy/EmptyTeam")

var cleaning := preload("res://Sceny/Workers/cleaning_panel.gd").new()
var locate_button: Button
var dragging := false
var drag_offset := Vector2.ZERO
var selection: Array[int] = [0, 0]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("9caeb8"))


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	window_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	UI.font(drag_handle, 20, UI.DEEP)
	UI.font(empty_team, 20, UI.DEEP)
	var close: Button = drag_handle.get_node("Close")
	UI.button(close, UI.BLUE, UI.TEXT, 20)
	close.pressed.connect(func(): close_requested.emit())
	locate_button = UI.action(drag_handle, "Pokaż w biurze", 204, 34)
	locate_button.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	locate_button.position = Vector2(drag_handle.size.x - 257, (drag_handle.size.y - 34) / 2)
	locate_button.pressed.connect(_locate)
	tabs.tab_changed.connect(func(_tab):
		_update_summary()
		if visible:
			profile_selected.emit())
	var blank := StyleBoxEmpty.new()
	blank.content_margin_top = 12
	tabs.add_theme_stylebox_override("panel", blank)
	for state in ["selected", "unselected", "hovered"]:
		var bg := UI.box(UI.PAPER if state == "selected" else UI.BLUE, UI.EDGE)
		bg.set_content_margin_all(7)
		bg.content_margin_left = 16
		bg.content_margin_right = 16
		tabs.add_theme_stylebox_override("tab_" + state, bg)
	tabs.add_theme_color_override("font_selected_color", UI.DEEP)
	tabs.add_theme_color_override("font_unselected_color", UI.MUTED)
	tabs.add_theme_font_override("font", UI.PixelFont.get_font())
	tabs.add_theme_font_size_override("font_size", 20)
	tabs.add_theme_constant_override("h_separation", 6)
	WorkerManager.employees_changed.connect(refresh_lists)
	WorkerManager.worker_stats_changed.connect(_refresh_statuses)
	refresh_lists()
	drag_handle.mouse_filter = Control.MOUSE_FILTER_STOP
	drag_handle.mouse_default_cursor_shape = Control.CURSOR_MOVE
	drag_handle.gui_input.connect(_on_drag_handle_gui_input)
	resized.connect(_center_window)
	visibility_changed.connect(_on_window_visibility_changed)
	_center_window.call_deferred()


func setup_cleaning(game) -> void:
	cleaning.setup(game)
	tabs.add_child(cleaning)


func _center_window() -> void:
	dragging = false
	window_panel.reset_size()
	var fit := (size - Vector2(24, 16)) / window_panel.size
	window_panel.scale = Vector2.ONE * clampf(minf(fit.x, fit.y), 0.1, 1.0)
	window_panel.position = ((size - window_panel.size * window_panel.scale) / 2).round()


func _on_window_visibility_changed() -> void:
	dragging = false
	if visible:
		_update_summary()
		_refresh_statuses()


func _locate() -> void:
	if selection[1] < worker_list.get_child_count():
		locate_requested.emit(worker_list.get_child(selection[1]).worker_data)


func _update_summary() -> void:
	drag_handle.text = "Dział kadr      /      Zespół: %d      •      Stanowiska: %d      •      Wolne etaty: %d" % [
		WorkerManager.employees.size(), WorkerManager.workplace_capacity, WorkerManager.free_workers
	]
	var empty := WorkerManager.employees.is_empty()
	locate_button.visible = tabs.current_tab == 1 and not empty
	if not empty:
		empty_team.hide()
	worker_list.visible = not empty
	tabs.get_node("Pracownicy/Scroll").visible = not empty
	empty_team.visible = empty


func _on_drag_handle_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		if dragging:
			drag_offset = get_local_mouse_position() - window_panel.position
	elif event is InputEventMouseMotion and dragging:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			dragging = false
			return
		var limit := size - window_panel.size * window_panel.scale
		window_panel.position = (get_local_mouse_position() - drag_offset).clamp(Vector2.ZERO, limit).round()


func refresh_lists() -> void:
	_update_summary()
	_fill(candidate_list, WorkerManager.candidates, 0)
	_fill(worker_list, WorkerManager.employees, 1)


func _fill(list: VBoxContainer, people: Array[WorkerData], page: int) -> void:
	var roster: VBoxContainer = list.get_node("../Scroll/Roster")
	for container in [list, roster]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	for i in people.size():
		var worker := people[i]
		var card = employee_card_scene.instantiate()
		list.add_child(card)
		card.setup(worker, page == 0)
		card.break_requested.connect(break_requested.emit)
		card.auto_breaks_toggled.connect(auto_breaks_toggled.emit)
		card.assignment_requested.connect(assignment_requested.emit)
		var entry := UI.action(roster, "", 230, 72)
		entry.icon = card.portrait.texture
		entry.texture_filter = TEXTURE_FILTER_NEAREST
		entry.expand_icon = true
		entry.add_theme_constant_override("icon_max_width", 50)
		entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
		entry.clip_text = true
		entry.pressed.connect(_select.bind(list, page, i, true))
		_update_entry(entry, worker, page)
	_select(list, page, mini(selection[page], people.size()-1))


func _refresh_statuses() -> void:
	var roster: VBoxContainer = worker_list.get_node("../Scroll/Roster")
	for i in roster.get_child_count():
		_update_entry(roster.get_child(i), worker_list.get_child(i).worker_data, 1)


func _update_entry(entry: Button, worker: WorkerData, page: int) -> void:
	var detail := "Obsługa klienta" if worker.job == "Caller" else worker.job
	if page == 1:
		detail = "Biurko %d" % worker.workplace_id if worker.has_workplace() else "Przerwa"
		if worker.coffee_place > 1:
			detail = "Kolejka do kawy • %d" % worker.coffee_place
		elif worker.coffee_place == 1:
			detail = "Czas na kawę"
		elif worker.on_auto_break or worker.on_break:
			detail = "Przerwa • B%d" % worker.workplace_id
		elif worker.travelling:
			detail = "W drodze • B%d" % worker.workplace_id
		elif worker.is_tired():
			detail += " • Mało energii"
	var caption := worker.employee_name + "\n" + detail
	if entry.text != caption:
		entry.text = caption


func _select(list: VBoxContainer, page: int, index: int, from_click := false) -> void:
	if from_click and selection[page] != index:
		profile_selected.emit()
	selection[page] = maxi(0, index)
	var roster: VBoxContainer = list.get_node("../Scroll/Roster")
	for i in list.get_child_count():
		var active := i == selection[page]
		list.get_child(i).visible = active
		var button: Button = roster.get_child(i)
		var fill := UI.PAPER if active else UI.BLUE
		UI.button(button, fill, UI.INK if active else UI.TEXT, 18)
		var normal := UI.box(fill, Color("947b52") if active else UI.EDGE, 4, 2)
		normal.content_margin_left = 12
		button.add_theme_stylebox_override("normal", normal)
