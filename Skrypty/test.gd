extends Node2D

const OfficeSave = preload("res://Skrypty/office_save.gd")
const Hint = preload("res://Grid/grid_cell.gd").Hint
const UI = preload("res://Skrypty/ui_style.gd")
const Shadow = preload("res://Skrypty/contact_shadow.gd")
var storage := OfficeSave.new()
var sfx := preload("res://Skrypty/office_audio.gd").new()
var walks := preload("res://Skrypty/Workers/office_walks.gd").new()
@onready var toolbar = $HUD/Toolbar
@onready var picker = $HUD/DeskPicker
@onready var camera = $Camera/Camera2D

@onready var grid: GridContainer = $Grid_Node_2D/Grid
@onready var grid_node_2d: Node2D = $Grid_Node_2D
@onready var workers: Control = $HUD/Workers

@export var worker_data: WorkerData

@onready var catalog: Control = $HUD/Catalog_UI

#pop up menu
@onready var furniture_menu: PopupMenu = $HUD/FurnitureMenu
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
var _range_cells: Array[Control] = []
var isValid = false
var can_open_build_view = true
var can_open_emplyee_view = true


func _ready() -> void:
	# Okna dialogowe rysują tytuły w nadrzędnym widoku.
	get_viewport().canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	gridSize = Vector2(grid.cellWidth,grid.cellHeight)
	grid.mouse_exited.connect(_clear_target)
	CatalogManager.furniture_selected.connect(_on_furniture_selected)
	grid_node_2d.hide()
	workers.hide()
	catalog.hide()
	_sync_workplace_capacity()
	add_child(walks)
	walks.setup(self)
	workers.locate_requested.connect(walks.locate)
	WorkerManager.employees_changed.connect(_on_employees_changed)
	workers.break_requested.connect(_on_break_requested)
	workers.auto_breaks_toggled.connect(_set_auto_breaks)
	workers.assignment_requested.connect(_begin_assignment)
	picker.canceled.connect(_set_views.bind(false, true))
	picker.chosen.connect(_choose_desk)
	$WorkerStatsTimer.timeout.connect(update_worker_stats)
	furniture_menu.id_pressed.connect(_on_furniture_menu_pressed)
	furniture_menu.popup_hide.connect(_release_menu, CONNECT_DEFERRED)
	add_child(sfx)
	sfx.setup(self)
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
			set_facing(object, previous_flip_h)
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
	toolbar.refresh()


func _set_views(build_open: bool, workers_open: bool, with_sound := true) -> void:
	if with_sound and (picker.visible or catalog.visible != build_open or workers.visible != workers_open):
		if workers_open:
			sfx.play(&"paper")
		else:
			sfx.play(&"open" if build_open else &"close")
	if picker.visible:
		picker.close()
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
	if picker.visible:
		if event.is_action_pressed("ESC_Key") or event.is_action_pressed("RightMouse") or event.is_action_pressed("V_Key"):
			_set_views(false, true)
		elif event.is_action_pressed("B_Key"):
			_set_views(true, false)
		elif event.is_action_pressed("LeftMouse"):
			_choose_desk(_furniture_at(event.position))
		return
	if event is InputEventMouseButton and event.is_action_pressed("RightMouse") and not object and not can_open_build_view:
		open_furniture_menu(event.position)
	elif event.is_action_pressed("B_Key"):
		_set_views(can_open_build_view, false)
	elif event.is_action_pressed("V_Key"):
		_set_views(false, can_open_emplyee_view)
	elif event.is_action_pressed("ESC_Key"):
		_set_views(false, false)
	elif event.is_action_pressed("R_Key") and object and not can_open_build_view:
		set_facing(object, not object.flip_h)
		sfx.play(&"key")


func _on_furniture_selected() -> void:
	if CatalogManager.selected_furniture:
		sfx.play(&"click")
	if object:
		cancel_placement()
	catalog.refresh_selection()
	toolbar.refresh()


func _on_grid_gui_input(event: InputEvent) -> void:
	if can_open_build_view or not event is InputEventMouse:
		return
	if picker.visible:
		var point: Vector2 = grid.get_global_transform_with_canvas() * event.position
		if event is InputEventMouseMotion:
			picker.preview(_furniture_at(point))
		elif event.is_action_pressed("LeftMouse"):
			grid.accept_event()
			_choose_desk(_furniture_at(point))
		elif event.is_action_pressed("RightMouse"):
			grid.accept_event()
			_set_views(false, true)
		return
	if event.is_action_pressed("RightMouse") and not object:
		grid.accept_event()
		open_furniture_menu(grid.get_global_transform_with_canvas() * event.position)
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
		_preview_comfort()
		object.modulate = Color(1, 1, 1, 0.78) if isValid else Color(1, 0.47, 0.47, 0.76)
		toolbar.refresh()

	if clicked and not starting:
		if isValid:
			_place_placement(objectCells)
		else:
			sfx.play(&"blocked")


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
	if targetCell and objectCells.is_empty():
		targetCell.show_hint(Hint.CLEAR)
	for cell in objectCells:
		cell.show_hint(Hint.CLEAR)
	for cell in _range_cells:
		cell.show_hint(Hint.CLEAR)
	_range_cells.clear()
	catalog.show_preview()


func _preview_comfort() -> void:
	if not isValid:
		catalog.show_preview("Nie można tu postawić mebla", UI.GOLD)
		return
	var data: FurnitureData = object.furniture_data
	if _is_workplace(object):
		var value := _comfort_at(object, object.global_position)
		catalog.show_preview("Komfort biurka   %d / 100" % roundi(value), UI.TEXT)
		return
	if data.comfort_bonus == 0:
		return
	# Kolor liczymy od miejsca podglądu. Statystyki nadal używają ostatniej pozycji.
	var affected := 0
	for cell in grid.get_children():
		if objectCells.has(cell):
			continue
		if _in_range(data, object.global_position, anchor_position(cell)):
			cell.show_hint(Hint.RANGE)
			_range_cells.append(cell)
	for desk in placed_furniture:
		if _is_workplace(desk) and _range_cells.has(desk.occupied_cells[0]):
			desk.occupied_cells[0].show_hint(Hint.AFFECTED)
			affected += 1
	catalog.show_preview("Biurka w zasięgu   %d" % affected, UI.TEXT)


func create_furniture(data: FurnitureData) -> Sprite2D:
	var sprite = data.furniture_scene.instantiate()
	sprite.furniture_data = data
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Punkt sortowania leży na podłodze, grafika wyrasta ponad niego.
	sprite.offset.y = -sprite.texture.get_height() * 0.5 + sprite.floor_offset
	# Biurko ma cień we własnym PNG.
	if data.worker_slots == 0:
		var shadow := Shadow.new()
		shadow.show_behind_parent = true
		sprite.add_child(shadow)
	$Furnitures.add_child(sprite)
	return sprite


func set_facing(item, flipped: bool) -> void:
	if item.has_method("set_facing"):
		item.set_facing(flipped)
	else:
		item.flip_h = flipped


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
		targetCell.show_hint(Hint.BLOCKED)
		return false

	var required := ceili(object.rect.size.x / gridSize.x) * ceili(object.rect.size.y / gridSize.y)
	var valid := required == cells.size()
	for cell in cells:
		if cell.full:
			valid = false
	for cell in cells:
		cell.show_hint(Hint.VALID if valid else Hint.BLOCKED)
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
	_layout_changed()
	toolbar.refresh()
	sfx.play(&"place")


func _furniture_at(point: Vector2) -> Sprite2D:
	# Wszystkie trafienia sprawdzamy w miejscu otrzymanego zdarzenia.
	# Odczyt bieżącego kursora może wskazywać już inny obiekt.
	var ordered := placed_furniture.duplicate()
	ordered.reverse()
	ordered.sort_custom(func(a, b): return a.global_position.y > b.global_position.y)
	var cell := _get_target_cell(grid.get_global_transform_with_canvas().affine_inverse() * point)
	var hit = null
	for furniture in ordered:
		var local: Vector2 = furniture.get_global_transform_with_canvas().affine_inverse() * point
		var hit_worker: bool = furniture.has_method("hits_employee") and furniture.hits_employee(local)
		if hit_worker or furniture.is_pixel_opaque(local):
			hit = furniture
			break
		if hit == null and furniture.occupied_cells.has(cell):
			hit = furniture
	return hit


func open_furniture_menu(point: Vector2) -> void:
	var hit := _furniture_at(point)
	if hit == null:
		return
	selected_object = hit
	refresh_furniture_menu()
	furniture_menu.position = Vector2i(point)
	furniture_menu.popup()
	sfx.play(&"click")


func _release_menu() -> void:
	# PopupMenu potrafi ukryć się przed emisją id_pressed.
	if not furniture_menu.visible:
		worker_menu_choices.clear()
		selected_object = null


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


func _begin_assignment(worker: WorkerData) -> void:
	if not WorkerManager.employees.has(worker) or worker.has_workplace():
		return
	_set_views(true, false)
	catalog.hide()
	picker.open(self, worker)
	toolbar.refresh()


func _choose_desk(desk: Sprite2D) -> void:
	if not picker.visible:
		return
	var candidate: WorkerData = picker.worker
	if not WorkerManager.employees.has(candidate) or candidate.has_workplace():
		_set_views(false, true)
		return
	if not _is_workplace(desk) or not placed_furniture.has(desk):
		picker.inform("Wybierz oznaczone biurko.")
		sfx.play(&"blocked")
		return
	if desk.has_worker():
		picker.inform("To biurko jest już zajęte.")
		sfx.play(&"blocked")
		return
	if assign_employee(candidate, desk):
		_set_views(false, true, false)


# PPM i karta korzystają z identycznych zabezpieczeń.
func assign_employee(worker: WorkerData, desk = selected_object) -> bool:
	if not _is_workplace(desk) or not placed_furniture.has(desk) or desk.has_worker():
		return false
	if not WorkerManager.employees.has(worker) or worker.has_workplace():
		return false
	desk.assign_worker(worker)
	walks.return_to(worker, desk)
	_refresh_comfort(true)
	sfx.play(&"key")
	return true


func _set_auto_breaks(worker: WorkerData, enabled: bool) -> void:
	if not WorkerManager.employees.has(worker):
		return
	if worker.auto_breaks_enabled != enabled:
		sfx.play(&"click")
	worker.auto_breaks_enabled = enabled
	if worker.on_auto_break and not enabled:
		_resume_work(worker, get_worker_workplace(worker))
	WorkerManager.notify_stats_changed()


func _resume_work(worker: WorkerData, desk: Sprite2D) -> void:
	worker.on_auto_break = false
	if desk:
		walks.return_to(worker, desk)


func _on_break_requested(worker: WorkerData) -> void:
	if WorkerManager.employees.has(worker):
		unassign_employee(get_worker_workplace(worker))


func unassign_employee(workplace = selected_object) -> void:
	if not _is_workplace(workplace) or not workplace.has_worker():
		return
	var worker: WorkerData = workplace.assigned_worker
	workplace.unassign_worker()
	walks.depart(worker, workplace)
	_refresh_comfort(true)
	sfx.play(&"close")


func _on_furniture_menu_pressed(id: int) -> void:
	if not is_instance_valid(selected_object):
		return

	match id:
		0:
			move_furniture(selected_object)
		1:
			set_facing(selected_object, not selected_object.flip_h)
			walks.layout_changed()
			sfx.play(&"key")
		2:
			remove_furniture(selected_object)
		3:
			unassign_employee()
		_:
			if worker_menu_choices.has(id):
				assign_employee(worker_menu_choices[id])



func move_furniture(furniture) -> void:
	moving_furniture = true
	sfx.play(&"click")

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
	_layout_changed()
	toolbar.refresh()
	furniture.queue_free()
	sfx.play(&"close")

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
	if walks.closed_desks().has(selected_object):
		desk_name += " • brak dojścia"
	if selected_object.has_worker():
		furniture_menu.add_separator(desk_name)
		furniture_menu.add_item(
			("Odłącz od biurka • " if selected_object.assigned_worker.on_auto_break else "Daj przerwę • ") + selected_object.assigned_worker.employee_name,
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
	if picker.visible:
		_set_views(false, true)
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
	walks.sync_staff()
	_arrange_bubbles()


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


func _in_range(data: FurnitureData, source: Vector2, dest: Vector2) -> bool:
	return source.distance_squared_to(dest) <= data.comfort_radius * data.comfort_radius


func calculate_comfort(workplace) -> float:
	if not _is_workplace(workplace):
		return 0.0

	return _comfort_at(workplace, _committed_position(workplace))


func _comfort_at(workplace, origin: Vector2) -> float:
	var comfort: float = 50.0 + workplace.furniture_data.comfort_bonus
	for furniture in placed_furniture:
		if not is_instance_valid(furniture) or furniture == workplace:
			continue
		var data: FurnitureData = furniture.furniture_data
		if data == null or data.comfort_bonus == 0:
			continue
		if _in_range(data, _committed_position(furniture), origin):
			comfort += data.comfort_bonus
	return clampf(comfort, 0.0, 100.0)


# Przeliczamy układ po zmianie obsady lub mebli, nie w każdej klatce.
func _arrange_bubbles() -> void:
	var desks := {}
	for item in placed_furniture:
		if not _is_workplace(item) or not item.has_worker():
			continue
		var cells: Array = previous_cells if moving_furniture and item == object else item.occupied_cells
		if not cells.is_empty():
			var index: int = cells[0].get_index()
			desks[Vector2i(index % grid.columns, floori(float(index) / grid.columns))] = item
	for pos: Vector2i in desks:
		var adjacent := desks.has(pos + Vector2i.LEFT) or desks.has(pos + Vector2i.RIGHT) \
			or desks.has(pos + Vector2i.UP) or desks.has(pos + Vector2i.DOWN)
		desks[pos].set_compact_bubble(adjacent)


# Zmiana wyposażenia wpływa na komfort od razu, bez dodatkowego upływu czasu.
func _layout_changed() -> void:
	walks.layout_changed()
	_refresh_comfort()


func _refresh_comfort(assignment_changed := false) -> void:
	_arrange_bubbles()
	var changed := assignment_changed
	for worker in WorkerManager.employees:
		var comfort := calculate_comfort(get_worker_workplace(worker))
		if worker.komfort != comfort:
			worker.komfort = comfort
			changed = true
	if changed:
		WorkerManager.notify_stats_changed()


func update_worker_stats() -> void:
	if WorkerManager.employees.is_empty():
		return
	for worker in WorkerManager.employees:
		var workplace := get_worker_workplace(worker)
		worker.komfort = calculate_comfort(workplace)
		# Tylko ten zegar zmienia doświadczenie i energię. Próg osiągnięty
		# podczas pracy nie dodaje drugiego kroku regeneracji w tej samej turze.
		var can_switch := workplace != null and not moving_furniture and worker.auto_breaks_enabled
		var needs_break := can_switch and worker.energy <= WorkerData.BREAK_ENERGY
		worker.advance_stats(workplace != null and worker.is_working() and not needs_break)
		if not can_switch:
			continue
		if worker.on_auto_break and worker.energy >= WorkerData.RESUME_ENERGY:
			_resume_work(worker, workplace)
		elif not worker.on_auto_break and (needs_break or worker.energy <= WorkerData.BREAK_ENERGY):
			worker.on_auto_break = true
			walks.depart(worker, workplace)
	WorkerManager.notify_stats_changed()
