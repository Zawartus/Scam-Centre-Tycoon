extends Node2D

const OfficeSave = preload("res://Skrypty/office_save.gd")
const Shadow = preload("res://Skrypty/contact_shadow.gd")
var storage := OfficeSave.new()
@onready var toolbar = $HUD/Toolbar
@onready var camera = $Camera/Camera2D

@onready var grid: GridContainer = $Grid_Node_2D/Grid
@onready var grid_node_2d: Node2D = $Grid_Node_2D
@onready var workers: Control = $HUD/Workers

@export var worker_data: WorkerData

@onready var catalog: Control = $HUD/Catalog_UI

#pop up menu
@onready var furniture_menu: PopupMenu = $FurnitureMenu
var placed_furniture: Array = []
var selected_object
var next_workplace_id := 1
var assigned_workers: Array[WorkerData]:
	get:
		return WorkerManager.employees.filter(func(worker: WorkerData): return worker.has_workplace())

var worker_menu_choices: Dictionary = {}


#przenoszenie mebli
var moving_furniture: bool = false
var previous_position: Vector2
var previous_cells: Array = []
var previous_flip_h: bool


var gridSize: Vector2
var object
var targetCell
var objectCells: Array = []
var isValid = false
var can_open_build_view = true
var can_open_emplyee_view = true


func _ready() -> void:
	gridSize = Vector2(grid.cellWidth,grid.cellHeight)
	grid.mouse_exited.connect(_clear_target)
	CatalogManager.furniture_selected.connect(_on_furniture_selected)
	grid_node_2d.hide()
	workers.hide()
	catalog.hide()
	_sync_workplace_capacity()
	WorkerManager.employees_changed.connect(_on_employees_changed)
	workers.break_requested.connect(_on_break_requested)
	$WorkerStatsTimer.timeout.connect(update_worker_stats)
	furniture_menu.id_pressed.connect(_on_furniture_menu_pressed)
	toolbar.setup(self)
	workers.close_requested.connect(_set_views.bind(false, false))
	catalog.close_requested.connect(_set_views.bind(false, false))


func cancel_placement() -> void:
	_reset_highlight()
	if is_instance_valid(object):

		if moving_furniture:
			# Przywracanie starego mebla
			object.show()
			object.global_position = previous_position
			object.flip_h = previous_flip_h
			object.occupied_cells = previous_cells.duplicate()
			object.modulate = Color.WHITE
			object.set_on_place()

			for cell in previous_cells:
				cell.full = true

		else:
			# Usuwanie nowego, niepostawionego mebla
			object.queue_free()

	moving_furniture = false
	previous_cells.clear()

	object = null
	targetCell = null
	objectCells = []
	isValid = false


func _set_views(build_open: bool, workers_open: bool) -> void:
	if not build_open and not can_open_build_view:
		furniture_menu.hide()
		cancel_placement()
	can_open_build_view = not build_open
	can_open_emplyee_view = not workers_open
	grid_node_2d.visible = build_open
	catalog.visible = build_open
	workers.visible = workers_open
	camera.frame_office()
	toolbar.refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed:
		if event.keycode == KEY_S:
			toolbar.request_save()
		elif event.keycode == KEY_L:
			toolbar.request_load()
		return
	if event.is_action_pressed("RightMouse") and not object and not can_open_build_view:
		open_furniture_menu()
	elif event.is_action_pressed("B_Key"):
		_set_views(can_open_build_view, false)
	elif event.is_action_pressed("V_Key"):
		_set_views(false, can_open_emplyee_view)
	elif event.is_action_pressed("ESC_Key"):
		_set_views(false, false)
	elif event.is_action_pressed("R_Key") and object and not can_open_build_view:
		object.flip_h = not object.flip_h


func _on_furniture_selected() -> void:
	if object:
		cancel_placement()
	catalog.refresh_selection()
	toolbar.refresh()


func _on_grid_gui_input(event: InputEvent) -> void:
	if can_open_build_view or not event is InputEventMouse:
		return
	if event.is_action_pressed("RightMouse") and not object:
		grid.accept_event()
		open_furniture_menu()
		return

	var clicked := event.is_action_pressed("LeftMouse")
	if not clicked and not (object and event is InputEventMouseMotion):
		return

	# gui_input podaje pozycję w lokalnym układzie obróconej siatki.
	var cell := _get_target_cell(event.position)
	if cell == null:
		_clear_target()
		return

	var starting := object == null
	if starting:
		var selected := CatalogManager.selected_furniture
		if selected == null or selected.furniture_scene == null:
			return
		object = create_furniture(selected)
		object.modulate.a = 0.7

	# Każdy klik ponownie sprawdza zajętość, także bez ruchu myszy.
	if clicked or cell != targetCell:
		_reset_highlight()
		targetCell = cell
		object.show()
		object.global_position = anchor_position(cell)
		objectCells = _get_object_cells()
		isValid = _check_and_highlight_cells(objectCells)
		object.modulate = Color(1, 1, 1, 0.78) if isValid else Color(1, 0.47, 0.47, 0.76)
		toolbar.refresh()

	if clicked and not starting and isValid:
		_place_placement(objectCells)


func _clear_target() -> void:
	if not object:
		return
	_reset_highlight()
	targetCell = null
	objectCells = []
	isValid = false
	object.hide()
	toolbar.refresh()


func _get_target_cell(local_mouse: Vector2) -> Control:
	for child: Control in grid.get_children():
		if child.get_rect().has_point(local_mouse):
			return child
	return null


func _reset_highlight() -> void:
	var neutral := Color(0.5, 0.5, 0.5, 0.5)
	if targetCell and objectCells.is_empty():
		targetCell.change_color(neutral)
	for cell in objectCells:
		cell.change_color(neutral)


func create_furniture(data: FurnitureData) -> Sprite2D:
	var sprite = data.furniture_scene.instantiate()
	sprite.furniture_data = data
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Punkt sortowania leży na podłodze, grafika wyrasta ponad niego.
	sprite.offset.y = -sprite.texture.get_height() * 0.5 + (12 if data.worker_slots > 0 else 4)
	var shadow := Shadow.new()
	shadow.show_behind_parent = true
	sprite.add_child(shadow)
	$Furnitures.add_child(sprite)
	return sprite


func anchor_position(cell: Control) -> Vector2:
	# Ukryty GridContainer jeszcze nie ustawił dzieci przy pierwszym wczytaniu.
	var index := cell.get_index()
	var coords := Vector2(index % grid.columns, floori(float(index) / grid.columns))
	var pitch := gridSize + Vector2.ONE * float(grid.borderSize)
	return grid.get_global_transform() * (coords * pitch + gridSize * 0.5)


func cells_at(index: int, footprint: Vector2) -> Array:
	if index < 0 or footprint.x <= 0 or footprint.y <= 0:
		return []
	var width := ceili(footprint.x / gridSize.x)
	var height := ceili(footprint.y / gridSize.y)
	if index % grid.columns + width > grid.columns:
		return []
	var cells := []
	for row in height:
		for col in width:
			var i := index + row * grid.columns + col
			if i >= grid.get_child_count():
				return []
			cells.append(grid.get_child(i))
	return cells


func _get_object_cells() -> Array:
	return cells_at(targetCell.get_index(), object.rect.size)


func _check_and_highlight_cells(cells: Array) -> bool:
	if cells.is_empty():
		targetCell.change_color(Color.RED)
		return false

	var required := ceili(object.rect.size.x / gridSize.x) * ceili(object.rect.size.y / gridSize.y)
	var valid := required == cells.size()
	for cell in cells:
		if cell.full:
			valid = false
	for cell in cells:
		cell.change_color(Color.GREEN if valid else Color.RED)
	return valid


func _place_placement(cells: Array) -> void:
	_reset_highlight()
	object.occupied_cells = cells.duplicate()
	object.modulate = Color.WHITE
	object.set_on_place()

	for cell in cells:
		cell.full = true

	# Tylko przy stawianiu NOWEGO mebla
	if not moving_furniture:
		if _is_workplace(object):
			object.workplace_id = next_workplace_id
			next_workplace_id += 1
		placed_furniture.append(object)
		_sync_workplace_capacity()

	moving_furniture = false
	previous_cells.clear()

	object = null
	isValid = false
	targetCell = null
	objectCells = []
	_refresh_comfort()
	toolbar.refresh()


func open_furniture_menu() -> void:
	var ordered := placed_furniture.duplicate()
	ordered.reverse()
	ordered.sort_custom(func(a, b): return a.global_position.y > b.global_position.y)
	var cell := _get_target_cell(grid.get_local_mouse_position())
	var hit = null
	for furniture in ordered:
		if furniture.is_pixel_opaque(furniture.get_local_mouse_position()):
			hit = furniture
			break
		if hit == null and furniture.occupied_cells.has(cell):
			hit = furniture
	if hit == null:
		return
	selected_object = hit
	refresh_furniture_menu()
	furniture_menu.position = Vector2i(get_viewport().get_mouse_position())
	furniture_menu.popup()


func _sync_workplace_capacity() -> void:
	var capacity := 0
	for furniture in placed_furniture:
		capacity += furniture.furniture_data.worker_slots
	WorkerManager.workplace_capacity = capacity
	if toolbar.is_node_ready():
		toolbar.refresh()


func _is_workplace(furniture) -> bool:
	return (is_instance_valid(furniture)
		and furniture.furniture_data != null
		and furniture.furniture_data.worker_slots > 0
		and furniture.has_method("has_worker"))


func assign_employee(worker: WorkerData) -> void:
	if not _is_workplace(selected_object) or not placed_furniture.has(selected_object):
		return

	if selected_object.has_worker():
		return

	if not WorkerManager.employees.has(worker) or worker.has_workplace():
		return

	selected_object.assign_worker(worker)
	_refresh_comfort(true)

	print("Assigned: ", worker.employee_name)



func _on_break_requested(worker: WorkerData) -> void:
	if WorkerManager.employees.has(worker):
		unassign_employee(get_worker_workplace(worker))


func unassign_employee(workplace = selected_object) -> void:
	if not _is_workplace(workplace) or not workplace.has_worker():
		return
	workplace.unassign_worker()
	_refresh_comfort(true)


func _on_furniture_menu_pressed(id: int) -> void:
	if not is_instance_valid(selected_object):
		return

	match id:
		0:
			move_furniture(selected_object)
		1:
			selected_object.flip_h = not selected_object.flip_h
		2:
			remove_furniture(selected_object)
		3:
			unassign_employee()
		_:
			if worker_menu_choices.has(id):
				assign_employee(worker_menu_choices[id])



func move_furniture(furniture) -> void:
	moving_furniture = true

	#zapisujemy stara pozycje
	previous_position = furniture.global_position
	previous_cells = furniture.occupied_cells.duplicate()
	previous_flip_h = furniture.flip_h

	#Zwalnianie starych komorek
	for cell in previous_cells:
		cell.full = false

	furniture.occupied_cells.clear()

	# Przekazanie mebla do systemu budowania
	object = furniture
	object.modulate.a = 0.7
	toolbar.refresh()

	targetCell = null
	objectCells = []
	isValid = false
	selected_object = null

	_reset_highlight()


func _can_remove_furniture(furniture) -> bool:
	if not is_instance_valid(furniture) or not placed_furniture.has(furniture):
		return false
	if _is_workplace(furniture) and furniture.has_worker():
		return false
	return WorkerManager.free_workers >= furniture.furniture_data.worker_slots


func remove_furniture(furniture) -> void:
	if not _can_remove_furniture(furniture):
		return

	for cell in furniture.occupied_cells:
		cell.full = false

	placed_furniture.erase(furniture)
	_sync_workplace_capacity()
	_refresh_comfort()
	furniture.queue_free()

	selected_object = null
	_reset_highlight()


func refresh_furniture_menu() -> void:
	
	
	furniture_menu.clear()
	worker_menu_choices.clear()

	furniture_menu.add_item("Przenieś", 0)
	furniture_menu.add_item("Odbij", 1)
	furniture_menu.add_item("Usuń", 2)

	furniture_menu.set_item_disabled(
		furniture_menu.get_item_index(2), not _can_remove_furniture(selected_object)
	)

	if not _is_workplace(selected_object):
		return

	var desk_name := "Biurko %d" % selected_object.workplace_id
	if selected_object.has_worker():
		furniture_menu.add_separator(desk_name)
		furniture_menu.add_item(
			"Odepnij: " + selected_object.assigned_worker.employee_name,
			3
		)
	else:
		furniture_menu.add_separator(desk_name + " — przypisz")

		var id = 100

		for worker in WorkerManager.employees:
			if worker.has_workplace():
				continue

			furniture_menu.add_item(worker.employee_name, id)
			worker_menu_choices[id] = worker
			id += 1

		if worker_menu_choices.is_empty():
			furniture_menu.add_item("Brak dostępnych pracowników", 4)
			furniture_menu.set_item_disabled(
				furniture_menu.get_item_index(4), true
			)



func _on_employees_changed() -> void:
	toolbar.refresh()
	for furniture in placed_furniture:
		if not _is_workplace(furniture):
			continue

		if not furniture.has_worker():
			continue

		var worker = furniture.assigned_worker

		if not WorkerManager.employees.has(worker):
			furniture.unassign_worker()

			print("Employee removed from workplace!")


func get_worker_workplace(worker: WorkerData) -> Sprite2D:
	for furniture in placed_furniture:
		if _is_workplace(furniture) and furniture.assigned_worker == worker:
			return furniture
	return null


func _committed_position(furniture: Sprite2D) -> Vector2:
	# Podczas Move podgląd przesuwa się, ale symulacja czeka na zatwierdzenie.
	if moving_furniture and furniture == object:
		return previous_position
	return furniture.global_position


func calculate_comfort(workplace) -> float:
	if not _is_workplace(workplace):
		return 0.0

	var comfort: float = 50.0 + workplace.furniture_data.comfort_bonus
	var origin := _committed_position(workplace)
	for furniture in placed_furniture:
		if not is_instance_valid(furniture) or furniture == workplace:
			continue
		var data: FurnitureData = furniture.furniture_data
		if data == null or data.comfort_bonus == 0:
			continue
		if origin.distance_to(_committed_position(furniture)) <= data.comfort_radius:
			comfort += data.comfort_bonus
	return clampf(comfort, 0.0, 100.0)


# Zmiana wyposażenia wpływa na komfort od razu, bez dodatkowego upływu czasu.
func _refresh_comfort(assignment_changed := false) -> void:
	var changed := assignment_changed
	for worker in WorkerManager.employees:
		var comfort := calculate_comfort(get_worker_workplace(worker))
		if worker.komfort != comfort:
			worker.komfort = comfort
			changed = true
	if changed:
		WorkerManager.worker_stats_changed.emit()


func update_worker_stats() -> void:
	if WorkerManager.employees.is_empty():
		return
	for worker in WorkerManager.employees:
		var workplace := get_worker_workplace(worker)
		worker.komfort = calculate_comfort(workplace)
		worker.advance_stats(workplace != null)
	WorkerManager.worker_stats_changed.emit()
