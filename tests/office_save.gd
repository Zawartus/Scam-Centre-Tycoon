extends SceneTree
# Osobny proces i plik tymczasowy. Nie nadpisuje biura gracza.
# godot --headless --script res://tests/office_save.gd

const DESK = preload("res://Sceny/Catalog/Furnitures/basic_desk.tres")
const PLANT = preload("res://Sceny/Catalog/Furnitures/plant_1.tres")
const Hint = preload("res://Grid/grid_cell.gd").Hint
var game
var manager
var catalog
var test_path := ""
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _finish() -> void:
	if not test_path.is_empty():
		for suffix in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(test_path + suffix):
				DirAccess.remove_absolute(test_path + suffix)
	print("office_save: %d / %d OK" % [checks - failures, checks])
	quit(1 if failures else 0)


func _timeout() -> void:
	_check(false, "Przekroczony czas testu")
	_finish()


func _scene() -> void:
	change_scene_to_file("res://Sceny/Test.tscn")
	await scene_changed
	game = current_scene
	game.storage.path = test_path
	game.get_node("WorkerStatsTimer").stop()
	await process_frame
	await process_frame


func _point(index: int, click := true) -> void:
	var cell: Control = game.grid.get_child(index)
	var event: InputEventMouse = InputEventMouseMotion.new()
	if click:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = true
		event = button
	event.position = cell.get_rect().get_center()
	game.grid.gui_input.emit(event)


func _place(data: FurnitureData, index: int) -> void:
	catalog.select_furniture(data)
	_point(index)
	_point(index)


func _state() -> Dictionary:
	var state: Dictionary = game.storage.snapshot(game)
	state.erase("saved_at")
	return state


func _run() -> void:
	create_timer(15.0).timeout.connect(_timeout)
	root.size = root.content_scale_size
	var folder := OS.get_environment("TEMP")
	if folder.is_empty():
		folder = ProjectSettings.globalize_path("user://")
	test_path = folder.path_join("sct_test_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
	manager = root.get_node("WorkerManager")
	catalog = root.get_node("CatalogManager")
	await _scene()
	_check(not game.storage.exists(), "Nowy plik testowy")
	_check(game.storage.save_office(game) == OK, "Zapis pustego biura")
	_check(game.storage.load_office(game) == OK, "Odtworzenie pustego biura")
	game.get_node("WorkerStatsTimer").stop()
	game._set_views(true, false)
	await process_frame
	await process_frame

	_place(DESK, 17)
	_place(DESK, 48)
	var desk = game.placed_furniture[0]
	var origin: Vector2 = desk.global_position
	var active: WorkerData = manager.candidates[2]
	var resting: WorkerData = manager.candidates[0]
	manager.hire_worker(active)
	manager.hire_worker(resting)
	game.selected_object = desk
	game.set_facing(desk, true)
	game.assign_employee(active)
	for step in 240:
		game.walks.advance(0.05)
	_check(desk.get_node("SeatedWorker").flip_h, "Postać przy odbitym biurku")
	await _test_click(desk)

	catalog.select_furniture(PLANT)
	_point(8)
	_check(game.grid.get_child(17).hint == Hint.AFFECTED and game.grid.get_child(48).hint == Hint.CLEAR, "Zasięg rośliny")
	_check(active.komfort == 50 and not game.grid.get_child(8).full, "Podgląd nie zmienia stanu")
	_point(17, false)
	_check(game.grid.get_child(17).hint == Hint.BLOCKED and game.grid.get_child(8).hint == Hint.CLEAR, "Podgląd na zajętym polu")
	_point(8)
	_check(active.komfort == 60 and game.grid.get_children().all(func(c): return c.hint == Hint.CLEAR), "Koniec podglądu")
	_place(PLANT, 9)
	game.move_furniture(game.placed_furniture[2])
	_point(7, false)
	_check(active.komfort == 70 and game.calculate_comfort(desk) == 70, "Ruch rośliny nie zmienia bonusu")
	game.cancel_placement()

	active.energy = 96.25
	for tick in 14:
		game.update_worker_stats()
	_check(active.level() == 2 and resting.work_steps == 0, "Doświadczenie wyłącznie w pracy")
	var old := _state()
	game.move_furniture(desk)
	_point(7, false)
	game.set_facing(desk, false)
	_check(desk.global_position != origin and not desk.get_node("SeatedWorker").flip_h, "Odbicie podczas przenoszenia")
	_check(game.catalog.column.get_node("Info").text.contains("50") and active.komfort == 70, "Prognoza komfortu biurka")
	_check(old == _state(), "Zapis pomija niezatwierdzony ruch i odbicie")
	_check(game.storage.save_office(game) == OK, "Nadpisanie zapisu")
	_check(game.storage.save_office(game) == OK, "Kolejny zapis z istniejącą kopią")
	game.cancel_placement()
	_check(desk.get_node("SeatedWorker").flip_h and desk.global_position == origin, "Anulowanie odbicia")
	manager.fire_worker(active)
	_check(not desk.get_node("SeatedWorker").visible, "Zniknięcie postaci po zwolnieniu")
	game.remove_furniture(desk)

	# Nowa scena, bez otwierania budowania. GridContainer nie musiał jeszcze ułożyć pól.
	await _scene()
	for attempt in 2:
		_check(game.storage.load_office(game) == OK, "Wczytanie biura")
		_check(not game.get_node("WorkerStatsTimer").is_stopped(), "Wznowienie symulacji")
		game.get_node("WorkerStatsTimer").stop()
		await process_frame
		_check(old == _state(), "Tożsamość stanu po wczytaniu")
		var restored = game.placed_furniture[0]
		var worker: WorkerData = manager.employees[0]
		_check(restored.global_position.is_equal_approx(origin) and restored.flip_h, "Pozycja na ukrytej siatce")
		_check(restored.assigned_worker == worker and worker.komfort == 70, "Nowe referencje oraz komfort")
		_check(worker.energy == 68.25 and worker.work_steps == 14 and manager.free_workers == 0, "Energia, doświadczenie i limit")
		_check(game.workers.worker_list.get_child_count() == 2 and restored.get_node("SeatedWorker").visible, "Odtworzenie interfejsu i postaci")
		_check(game.grid.get_children().filter(func(c): return c.full).size() == 4, "Zajętość pól")
		_check(catalog.selected_furniture == null and not game.catalog.column.get_node("Info").text.contains("Wybrano"), "Wyczyszczenie katalogu")

	_invalid_saves(old)
	DirAccess.remove_absolute(test_path)
	_check(game.storage.load_office(game) == OK and old == _state(), "Odtworzenie z kopii po przerwanej podmianie")
	_legacy_portraits(old)
	_finish()


func _legacy_portraits(original: Dictionary) -> void:
	var legacy := original.duplicate(true)
	for record in legacy.employees + legacy.candidates:
		record.erase("portrait_slot")
	var file := FileAccess.open(test_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	_check(game.storage.load_office(game) == OK, "Zapis v1 bez numerów portretów")
	var updated := _state()
	for record in updated.employees + updated.candidates:
		if record.employee_id != 1:
			_check(record.portrait_slot >= 0 and record.portrait_slot < 16, "Przydzielone zdjęcie")
	_check(game.storage.save_office(game) == OK and game.storage.load_office(game) == OK, "Zapis po migracji")
	_check(_state() == updated, "Portrety zachowane przy ponownym wczytaniu")
	for record in updated.employees + updated.candidates:
		record.erase("portrait_slot")
	_check(updated == legacy, "Migracja nie zmienia pozostałych danych")


func _test_click(desk) -> void:
	var seated: Sprite2D = desk.get_node("SeatedWorker")
	var point := seated.get_global_transform_with_canvas() * Vector2(9, -4)
	game.selected_object = null
	# Klik bez poprzedniego ruchu myszy. Pozycję wskazuje samo zdarzenie.
	var click := InputEventMouseButton.new()
	click.position = point
	click.global_position = point
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	Input.parse_input_event(click)
	Input.flush_buffered_events()
	await process_frame
	_check(game.furniture_menu.visible and game.selected_object == desk, "PPM na postaci wybiera biurko")
	_check(is_equal_approx(game.furniture_menu.content_scale_factor, 1.0), "Skala menu niezależna od kamery")
	game.furniture_menu.hide()
	click.pressed = false
	Input.parse_input_event(click)
	Input.flush_buffered_events()
	await process_frame


func _invalid_saves(original: Dictionary) -> void:
	var current_desk = game.placed_furniture[0]
	for i in 14:
		var bad := original.duplicate(true)
		match i:
			0: bad.furniture[2].cell = 17
			1: bad.furniture[0].type = 9999
			2: bad.employees[1].employee_id = bad.employees[0].employee_id
			3: bad.employees[0].workplace_id = 9000
			4: bad.employees[0].energy = 103
			5: bad.candidates[0].specialty = -1
			6: bad.version = "obca wersja"
			7: bad.furniture[0].flip = "x"
			8: bad.furniture[1].desk = bad.furniture[0].desk
			9: bad.employees[1].workplace_id = bad.employees[0].workplace_id
			10: bad.columns = null
			12: bad.employees[0].portrait_slot = 16
			13: bad.candidates[0].portrait_slot = "1"
		var file := FileAccess.open(test_path, FileAccess.WRITE)
		file.store_string("{" if i == 11 else JSON.stringify(bad))
		file.close()
		var result: Error = game.storage.load_office(game)
		_check(result == ERR_FILE_CORRUPT and original == _state() and current_desk == game.placed_furniture[0], "Ochrona przed wadliwym zapisem %d" % i)
