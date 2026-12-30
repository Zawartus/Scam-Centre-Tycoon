extends Control

signal close_requested
signal break_requested(worker: WorkerData)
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
var dragging := false
var drag_offset := Vector2.ZERO
var selection: Array[int] = [0, 0]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("080f1ab8"))


func _ready() -> void:
	UI.panel(window_panel)
	UI.font(drag_handle, 16, UI.TEXT, true)
	UI.font(empty_team, 16, UI.MUTED)
	var close: Button = drag_handle.get_node("Close")
	UI.button(close, UI.TILE, UI.TEXT, 18)
	close.pressed.connect(func(): close_requested.emit())
	var blank := StyleBoxEmpty.new()
	blank.content_margin_top = 12
	tabs.add_theme_stylebox_override("panel", blank)
	for state in ["selected", "unselected", "hovered"]:
		var bg := UI.box(UI.MINT if state == "selected" else UI.TILE)
		bg.set_content_margin_all(7)
		bg.content_margin_left = 19
		bg.content_margin_right = 19
		tabs.add_theme_stylebox_override("tab_" + state, bg)
	tabs.add_theme_color_override("font_selected_color", UI.DEEP)
	tabs.add_theme_color_override("font_unselected_color", UI.MUTED)
	tabs.add_theme_font_size_override("font_size", 15)
	tabs.add_theme_constant_override("h_separation", 6)
	WorkerManager.employees_changed.connect(refresh_lists)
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
	var fit := (size - Vector2(32, 126)) / window_panel.size
	window_panel.scale = Vector2.ONE * clampf(minf(fit.x, fit.y), 0.1, 1.0)
	window_panel.position = (size - window_panel.size * window_panel.scale) / 2 + Vector2(0, 9)


func _on_window_visibility_changed() -> void:
	dragging = false
	if visible:
		_update_summary()


func _update_summary() -> void:
	drag_handle.text = tr("Dział kadr      /      Zespół: %d      •      Stanowiska: %d      •      Wolne: %d") % [
		WorkerManager.employees.size() + int(WorkerManager.cleaner_hired), WorkerManager.workplace_capacity, WorkerManager.free_workers
	]
	var empty: bool = WorkerManager.employees.is_empty()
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
		var limit := size - window_panel.size * window_panel.scale - Vector2(0,46)
		window_panel.position = (get_local_mouse_position() - drag_offset).clamp(Vector2(0,64), limit)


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
		var entry := UI.action(roster, "", 230, 72)
		entry.icon = card.portrait.texture
		entry.texture_filter = TEXTURE_FILTER_NEAREST
		entry.expand_icon = true
		entry.add_theme_constant_override("icon_max_width", 48)
		entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
		entry.clip_text = true
		entry.pressed.connect(_select.bind(list, page, i))
		var role := "Obsługa klienta" if worker.job == "Caller" else worker.job
		entry.text = worker.employee_name + "\n" + tr(role)
	_select(list, page, mini(selection[page], people.size()-1))


func _select(list: VBoxContainer, page: int, index: int) -> void:
	selection[page] = maxi(0, index)
	var roster: VBoxContainer = list.get_node("../Scroll/Roster")
	for i in list.get_child_count():
		var active := i == selection[page]
		list.get_child(i).visible = active
		var button: Button = roster.get_child(i)
		UI.button(button, Color("294c50") if active else UI.PANEL, UI.MINT if active else UI.TEXT)
		var normal := UI.box(Color("294c50") if active else UI.PANEL, UI.MINT if active else UI.EDGE)
		normal.content_margin_left = 12
		button.add_theme_stylebox_override("normal", normal)
