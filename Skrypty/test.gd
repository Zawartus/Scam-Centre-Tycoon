extends Node2D

@onready var grid: GridContainer = $Grid_Node_2D/Grid
@onready var grid_node_2d: Node2D = $Grid_Node_2D
@onready var workers: Control = $Workers

@export var worker_data: WorkerData

@onready var catalog: Control = $Catalog_UI

# sloty dla pracownikow z catalog_data
var placing_furniture : FurnitureData
@export var worker_slots: int = 0



#pop up menu
@onready var furniture_menu: PopupMenu = $FurnitureMenu
var placed_furniture: Array = []
var selected_object
var assigned_workers: Array[WorkerData] = []
var worker_menu_choices: Dictionary = {}


#przenoszenie mebli
var moving_furniture: bool = false
var previous_position: Vector2
var previous_cells: Array = []
var previous_flip_h: bool


var gridSize: Vector2
var object
var targetCell
var objectCells
var isValid = false
var can_open_build_view = true
var can_open_emplyee_view = true


func _ready() -> void:
	gridSize = Vector2(grid.cellWidth,grid.cellHeight)
	grid_node_2d.hide()
	workers.hide()
	catalog.hide()
	WorkerManager.employees_changed.connect(_on_employees_changed)
	#poppupik



	furniture_menu.id_pressed.connect(_on_furniture_menu_pressed)


func cancel_placement() -> void:
	if is_instance_valid(object):

		if moving_furniture:
			# Przywracanie starego mebla
			object.global_position = previous_position
			object.flip_h = previous_flip_h
			object.occupied_cells = previous_cells.duplicate()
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

	_reset_highlight()


func _unhandled_input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("LeftMouse") and not object and not can_open_build_view:
		
		var selected = CatalogManager.selected_furniture
		
		if selected == null:
			return
		placing_furniture = selected

		var newPlacemnt = selected.furniture_scene.instantiate()
		newPlacemnt.furniture_data = selected

		
		add_child(newPlacemnt)
		newPlacemnt.global_position = get_global_mouse_position()
		object = newPlacemnt
	elif Input.is_action_just_pressed("LeftMouse") and isValid and not can_open_build_view:
		_place_placement(objectCells)
		
		
		WorkerManager.free_workers += placing_furniture.worker_slots #dodawanie slota pracownika
		print(WorkerManager.free_workers)


	#buliing_ui
	if Input.is_action_just_pressed("B_Key") and can_open_build_view:
		print("Building view was opened!")
		can_open_build_view = false
		catalog.show()
		grid_node_2d.show()
	
	
	
		
	elif Input.is_action_just_pressed("B_Key") or Input.is_action_just_pressed("ESC_Key") and not can_open_build_view:
		cancel_placement()
		grid_node_2d.hide()
		catalog.hide()
		print("Closing building view!")
		can_open_build_view = true
		
	#employee_ui
	if Input.is_action_just_pressed("V_Key") and can_open_emplyee_view:
		workers.show()
		print("Emplyee view was opened!")
		can_open_emplyee_view = false
		
	elif Input.is_action_just_pressed("V_Key") or Input.is_action_just_pressed("ESC_Key") and not can_open_emplyee_view:
		
		workers.hide()
		
		print("Closing emplyee view!")
		can_open_emplyee_view = true
		
	#obracanie
	if event.is_action_pressed("R_Key"):
		if object and not can_open_build_view:
			object.flip_h = not object.flip_h

	

func _on_grid_gui_input(event: InputEvent) -> void:
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			print("PPM wykryte!")
			print("can_open_build_view: ", can_open_build_view)
			print("object: ", object)

			if not can_open_build_view and not object:
				print("Otwieram menu!")
				open_furniture_menu()
				return
	
	if not object: return
	
	var newTargetCell = _get_target_cell()
	
	if newTargetCell and newTargetCell != targetCell:
		targetCell = newTargetCell
		object.global_position = targetCell.get_global_transform() * (targetCell.size / 3)		
		_reset_highlight()
		objectCells = _get_object_cells()
		isValid = _check_and_highlight_cells(objectCells)


func _get_target_cell(_unused = null):
	var local_mouse := grid.get_local_mouse_position()
	for child:Control in grid.get_children():
		if child.get_rect().has_point(local_mouse):
			return child
	pass 



func _reset_highlight():
	for child:Control in grid.get_children():
		child.change_color(Color(0.5,0.5,0.5,0.5))


func _get_object_cells() -> Array:
	
	var cells = [] 
	var footprint := Rect2(targetCell.position, object.rect.size) 
	
	for child:Control in grid.get_children():
		if child.get_rect().intersects(footprint):
			cells.append(child)
	return cells

func _check_and_highlight_cells(objectCells: Array):
	
	var isValid = true
	var objectCellCount = ceili(object.rect.size.x / gridSize.x - 0.001) * ceili(object.rect.size.y / gridSize.y - 0.001)


	if objectCellCount != objectCells.size():
		isValid = false
	
	for cell in objectCells:
		if cell.full:
			isValid = false
			cell.change_color(Color.RED)
		else:
			cell.change_color(Color.GREEN)
	
	return isValid



func _place_placement(cells: Array) -> void:
	object.occupied_cells = cells.duplicate()
	object.set_on_place()

	for cell in cells:
		cell.full = true

	# Tylko przy stawianiu NOWEGO mebla
	if not moving_furniture:
		placed_furniture.append(object)
		WorkerManager.free_workers += object.furniture_data.worker_slots

	moving_furniture = false
	previous_cells.clear()

	object = null
	isValid = false
	targetCell = null
	objectCells = []

	_reset_highlight()


#popoup i funckje popoupu



func open_furniture_menu() -> void:
	for furniture in placed_furniture:
		var mouse_pos = furniture.get_local_mouse_position()

		if furniture.get_rect().has_point(mouse_pos):
			selected_object = furniture

			refresh_furniture_menu()

			furniture_menu.position = Vector2i(
				get_viewport().get_mouse_position()
			)

			furniture_menu.popup()
			return



func assign_employee(worker: WorkerData) -> void:
	if selected_object.has_worker():
		return

	if assigned_workers.has(worker):
		return

	if not WorkerManager.employees.has(worker):
		return

	selected_object.assign_worker(worker)
	assigned_workers.append(worker)

	print("Assigned: ", worker.employee_name)



func unassign_employee() -> void:
	if not selected_object.has_worker():
		return

	assigned_workers.erase(selected_object.assigned_worker)
	selected_object.unassign_worker()

	print("Employee unassigned!")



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
	object.modulate.a = 0.5

	targetCell = null
	objectCells = []
	isValid = false
	selected_object = null

	_reset_highlight()


func remove_furniture(furniture) -> void:
	var slots = furniture.furniture_data.worker_slots

	if WorkerManager.free_workers < slots:
		print("Not enough free workplaces!")
		return

	for cell in furniture.occupied_cells:
		cell.full = false

	WorkerManager.free_workers -= slots

	placed_furniture.erase(furniture)
	furniture.queue_free()

	selected_object = null
	_reset_highlight()


func refresh_furniture_menu() -> void:
	
	
	furniture_menu.clear()
	worker_menu_choices.clear()

	furniture_menu.add_item("Move", 0)
	furniture_menu.add_item("Rotate", 1)
	furniture_menu.add_item("Remove", 2)

	if selected_object.furniture_data.worker_slots <= 0:
		return

	if selected_object.has_worker():
		furniture_menu.add_separator()
		furniture_menu.add_item(
			"Unassign: " + selected_object.assigned_worker.employee_name,
			3
		)
	else:
		furniture_menu.add_separator("Assign employee")

		var id = 100

		for worker in WorkerManager.employees:
			if assigned_workers.has(worker):
				continue

			furniture_menu.add_item(worker.employee_name, id)
			worker_menu_choices[id] = worker
			id += 1

		if worker_menu_choices.is_empty():
			furniture_menu.add_item("No available employees", 4)
			furniture_menu.set_item_disabled(
				furniture_menu.get_item_index(4), true
			)



func _on_employees_changed() -> void:
	for furniture in placed_furniture:
		if not is_instance_valid(furniture):
			continue

		if not furniture.has_worker():
			continue

		var worker = furniture.assigned_worker

		if not WorkerManager.employees.has(worker):
			assigned_workers.erase(worker)
			furniture.unassign_worker()

			print("Employee removed from workplace!")
