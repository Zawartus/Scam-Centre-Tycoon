extends Node2D

const Economy = preload("res://Skrypty/economy.gd")
@onready var book: Economy = ScamManager.economy
const OfficeSave = preload("res://Skrypty/office_save.gd")
const Hint = preload("res://Grid/grid_cell.gd").Hint
const UI = preload("res://Skrypty/ui_style.gd")
const Shadow = preload("res://Skrypty/contact_shadow.gd")
var storage := OfficeSave.new()
var sfx := preload("res://Skrypty/office_audio.gd").new()
var conditions := preload("res://Skrypty/office_conditions.gd").new()
var crew := preload("res://Skrypty/Workers/office_crew.gd").new()
var desk_overlay := preload("res://Skrypty/desk_overlay.gd").new()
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
var advised_desk := -1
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
	workers.desk_requested.connect(show_station)
	workers.task_requested.connect(toolbar._toggle_cases)
	workers.build_requested.connect(build_item.bind(CatalogManager.DESK_ID))
	WorkerManager.worker_hired.connect(_assign_new_hire)
	WorkerManager.employees_changed.connect(_on_employees_changed)
	workers.break_requested.connect(_on_break_requested)
	workers.auto_breaks_toggled.connect(_set_auto_breaks)
	workers.assignment_requested.connect(_begin_assignment)
	picker.canceled.connect(_set_views.bind(false, true))
	picker.chosen.connect(_choose_desk)
	book.completed.connect(_on_completed)
	book.mistake.connect(_on_mistake)
	furniture_menu.id_pressed.connect(_on_furniture_menu_pressed)
	furniture_menu.popup_hide.connect(_release_menu, CONNECT_DEFERRED)
	add_child(sfx)
	sfx.setup(self)
	toolbar.setup(self)
	workers.setup_cleaning(self)
	$HUD.add_child(desk_overlay)
	$HUD.move_child(desk_overlay, 0)
	desk_overlay.setup(self)
	book.talents.ranks_changed.connect(_refresh_comfort.bind(true))
	walks.seating_changed.connect(_refresh_comfort.bind(true))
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
	desk_overlay.clear()
	advised_desk = -1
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
	if build_open:
		catalog.refresh_selection()
	workers.visible = workers_open
	camera.frame_office()
	toolbar.refresh()


func _unhandled_input(event: InputEvent) -> void:
	if toolbar.modal_open():
		return
	if event is InputEventMouseButton and event.is_action_pressed("LeftMouse") and office_visible():
		desk_overlay.pick(event.position)
		return
	if event.is_action_pressed("ESC_Key") and desk_overlay.card.visible:
		desk_overlay.clear()
		return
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
	advised_desk = -1
	if CatalogManager.selected_furniture:
		sfx.play(&"click")
	if object:
		cancel_placement()
	catalog.refresh_selection()
	toolbar.refresh()


func _on_grid_gui_input(event: InputEvent) -> void:
	if can_open_build_view or toolbar.modal_open() or not event is InputEventMouse:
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
		if selected.price > book.balance:
			toolbar.notify_player("Do zakupu brakuje $%d" % (selected.price - book.balance), UI.GOLD)
			sfx.play(&"blocked")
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
		var value: int = conditions.report(self, object, targetCell).total
		catalog.show_preview("Komfort biurka   %d / 100" % roundi(value), UI.TEXT)
		return
	var radius := maxi(data.light_range, data.cooling_range)
	if data.comfort_bonus == 0 and radius == 0:
		return
	# Kolor liczymy od miejsca podglądu. Statystyki nadal używają ostatniej pozycji.
	var affected := 0
	var reaches_target := false
	for cell in grid.get_children():
		if objectCells.has(cell):
			continue
		var distance := (grid_coords(cell) - grid_coords(targetCell)).abs()
		var inside := maxi(distance.x, distance.y) <= radius if radius > 0 else _in_range(data, object.global_position, anchor_position(cell))
		if inside:
			cell.show_hint(Hint.RANGE)
			_range_cells.append(cell)
	for desk in placed_furniture:
		if _is_workplace(desk) and _range_cells.has(desk.occupied_cells[0]):
			desk.occupied_cells[0].show_hint(Hint.AFFECTED)
			affected += 1
			if desk.workplace_id == advised_desk:
				reaches_target = true
	if advised_desk > 0:
		var message := "Biurko %02d w zasięgu" if reaches_target else "Biurko %02d poza zasięgiem"
		catalog.show_preview(message % advised_desk, UI.MINT if reaches_target else UI.GOLD)
	else:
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


func grid_coords(cell: Control) -> Vector2i:
	var index := cell.get_index()
	return Vector2i(index % grid.columns, floori(float(index) / grid.columns))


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
	if not moving_furniture and not book.purchase(object.furniture_data.price):
		cancel_placement()
		toolbar.notify_player("Za mało gotówki na ten zakup.", UI.GOLD)
		sfx.play(&"blocked")
		return
	advised_desk = -1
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
	catalog.refresh_selection()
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
	var counts := Vector3i(0, WorkerManager.employees.size(), 0)
	for furniture in placed_furniture:
		var data: FurnitureData = furniture.furniture_data
		capacity += data.worker_slots
		if data.worker_slots > 0:
			counts.x += 1
		elif data.category == "Decorations":
			counts.z += 1
	WorkerManager.workplace_capacity = capacity
	if toolbar.is_node_ready() and toolbar.game:
		book.sync_office(counts)
		toolbar.refresh()


func _is_workplace(furniture) -> bool:
	return (is_instance_valid(furniture)
		and furniture.furniture_data != null
		and furniture.furniture_data.worker_slots > 0
		and furniture.has_method("has_worker"))


func station_value(furniture) -> int:
	var price: int = furniture.furniture_data.price
	if _is_workplace(furniture):
		price += furniture.gear.investment()
	return price


func upgrade_station(desk, pc: bool) -> bool:
	if not office_visible() or not _is_workplace(desk) or not placed_furniture.has(desk):
		return false
	var cost: int = desk.gear.price(pc)
	if cost <= 0 or not book.purchase(cost):
		return false
	if pc:
		desk.gear.pc_level += 1
	else:
		desk.gear.desk_level += 1
	desk.queue_redraw()
	_refresh_comfort(true)
	return true


# Skróty między panelami przechodzą przez ten sam kontroler co przydział z mapy.
func show_station(worker: WorkerData) -> void:
	var desk := get_worker_workplace(worker)
	if not desk or not WorkerManager.employees.has(worker):
		return
	_set_views(false, false)
	camera.reset_view()
	desk_overlay._select(desk)


func show_profile(worker: WorkerData) -> void:
	if not WorkerManager.employees.has(worker):
		return
	_set_views(false, true)
	workers.focus_employee(worker)


func hire_for_station(desk: Sprite2D) -> void:
	if not placed_furniture.has(desk) or not _is_workplace(desk) or desk.has_worker() or WorkerManager.free_workers < 1:
		return
	_set_views(false, true)
	workers.begin_hiring(desk.workplace_id)


func _assign_new_hire(worker: WorkerData) -> void:
	# Zamknięcie rekrutacji, zmiana zakładki lub wczytanie gry anulują skrót.
	var number: int = workers.hiring_for
	if number < 1 or not workers.visible or workers.tabs.current_tab != 0:
		return
	workers.hiring_for = -1
	for desk in placed_furniture:
		if _is_workplace(desk) and desk.workplace_id == number:
			if assign_employee(worker, desk):
				show_station(worker)
			return


func build_item(id: int, station_id := -1) -> void:
	for data in CatalogManager.furniture_list:
		if data.furniture_id == id:
			_set_views(true, false)
			catalog.filter_category(data.category)
			CatalogManager.select_furniture(data)
			advised_desk = station_id
			toolbar.refresh()
			return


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
	worker.on_break = false
	if desk:
		walks.return_to(worker, desk)


# Panel stanowiska pozostawia rezerwację. Karta i PPM nadal odłączają pracownika.
func toggle_desk_break(desk: Sprite2D) -> void:
	if not _is_workplace(desk) or not desk.has_worker() or not office_visible():
		return
	var worker: WorkerData = desk.assigned_worker
	if worker.on_break or worker.on_auto_break:
		_resume_work(worker, desk)
	else:
		worker.on_break = true
		walks.depart(worker, desk)
	_refresh_comfort(true)
	sfx.play(&"click")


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
	advised_desk = -1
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
	if _is_workplace(furniture) and furniture.workplace_id == advised_desk:
		advised_desk = -1

	for cell in furniture.occupied_cells:
		cell.full = false

	placed_furniture.erase(furniture)
	book.sell(station_value(furniture))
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
	var refund := book.sell_price(station_value(selected_object))
	furniture_menu.add_item("Sprzedaj  +$%d" % refund, 2)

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
			("Odłącz od biurka • " if not selected_object.assigned_worker.is_working() else "Daj przerwę • ") + selected_object.assigned_worker.employee_name,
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
	_sync_workplace_capacity()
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
	conditions.tick(self, 0.0)
	_refresh_comfort()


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

	return conditions.report(self, workplace).total


# Zmiana wyposażenia wpływa na komfort od razu, bez dodatkowego upływu czasu.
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


func office_visible() -> bool:
	return can_open_build_view and can_open_emplyee_view and not toolbar.modal_open()


func simulation_paused() -> bool:
	return (book.blocked() or toolbar.dialog.visible or toolbar.controls.visible or furniture_menu.visible
		or (toolbar.cases.visible and toolbar.cases.section in ["encounter", "confirm"]))


func _process(delta: float) -> void:
	if not simulation_paused():
		update_worker_stats(delta)


# Jeden zegar. Domyślne 5 s odpowiada pojedynczemu krokowi starszego biura.
func update_worker_stats(delta := 5.0) -> void:
	if book.blocked() or delta <= 0.0:
		return
	var recovering := book.recovery_income() > 0
	crew.sync_breaks(self)
	book.advance(delta)
	crew.sync_breaks(self)
	conditions.tick(self, delta)
	toolbar.clock.value = book.elapsed
	if recovering != (book.recovery_income() > 0):
		toolbar.refresh()


func _on_mistake(worker: WorkerData, loss: int, gain: int) -> void:
	if book.blocked():
		return
	toolbar.notify_player("%s    •    Wpadka!    Morale −%d    •    Policja +%d" % [
		worker.employee_name, loss, gain], Color("ff9389"))
	if office_visible():
		var desk := get_worker_workplace(worker)
		if desk:
			_show_earnings(desk, 0)


func _on_completed(worker: WorkerData, amount: int) -> void:
	if office_visible():
		var desk := get_worker_workplace(worker)
		if desk:
			_show_earnings(desk, amount)


func _show_earnings(desk: Sprite2D, amount: int) -> void:
	var label := Label.new()
	label.text = "+$%d" % amount if amount > 0 else "Wpadka!"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color("91ffcf") if amount > 0 else Color("ff9389"))
	label.add_theme_color_override("font_outline_color", Color("112237"))
	label.add_theme_constant_override("outline_size", 5)
	desk_overlay.add_child(label)
	var top := desk.get_global_transform_with_canvas() * Vector2(0, desk.get_rect().position.y - 14)
	label.position = top - Vector2(24, 40)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 26, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.55).set_delay(0.6)
	tween.tween_callback(label.queue_free)
