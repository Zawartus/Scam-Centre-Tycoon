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
	game.set_process(false)
	for candidate in manager.candidates:
		candidate.personality = WorkerData.Personality.FOCUS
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


# JSON może zaokrąglić ostatnią cyfrę ułamka przychodu lub naliczonej pensji.
func _same_snapshot(a, b) -> bool:
	if a is float and b is float:
		return absf(a - b) < 0.000000001
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for key in a:
			if not b.has(key) or not _same_snapshot(a[key], b[key]):
				return false
		return true
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for index in a.size():
			if not _same_snapshot(a[index], b[index]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b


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
	game.set_process(false)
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
	_check(game.catalog.column.get_node("Info").text.contains("37") and active.komfort == 67 and desk.dirt == 17.5, "Prognoza uwzględnia brak światła i brud bez zmiany obecnego komfortu")
	_check(_same_snapshot(old, _state()), "Zapis pomija niezatwierdzony ruch i odbicie")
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
		_check(game.is_processing(), "Wznowienie symulacji")
		game.set_process(false)
		await process_frame
		_check(_same_snapshot(old, _state()), "Tożsamość stanu po wczytaniu")
		var restored = game.placed_furniture[0]
		var worker: WorkerData = manager.employees[0]
		_check(restored.global_position.is_equal_approx(origin) and restored.flip_h, "Pozycja na ukrytej siatce")
		_check(restored.assigned_worker == worker and worker.komfort == 67, "Nowe referencje oraz komfort")
		_check(is_equal_approx(worker.energy, 68.25) and worker.work_steps == 14 and manager.free_workers == 0, "Energia, doświadczenie i limit")
		_check(game.workers.worker_list.get_child_count() == 2 and restored.get_node("SeatedWorker").visible, "Odtworzenie interfejsu i postaci")
		_check(game.grid.get_children().filter(func(c): return c.full).size() == 4, "Zajętość pól")
		_check(catalog.selected_furniture == null and not game.catalog.column.get_node("Info").text.contains("Wybrano"), "Wyczyszczenie katalogu")

	_invalid_saves(old)
	DirAccess.remove_absolute(test_path)
	_check(game.storage.load_office(game) == OK and _same_snapshot(old, _state()), "Odtworzenie z kopii po przerwanej podmianie")
	_legacy_portraits(old)
	_test_branch_saves(old)
	await _test_office_modes()
	_finish()


func _legacy_portraits(original: Dictionary) -> void:
	var legacy := original.duplicate(true)
	for record in legacy.employees + legacy.candidates:
		record.erase("portrait_slot")
	var file := FileAccess.open(test_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy, "", true, true))
	file.close()
	_check(game.storage.load_office(game) == OK, "Zapis bez numerów portretów")
	var updated := _state()
	for record in updated.employees + updated.candidates:
		if record.employee_id != 1:
			_check(record.portrait_slot >= 0 and record.portrait_slot < 16, "Przydzielone zdjęcie")
	_check(game.storage.save_office(game) == OK and game.storage.load_office(game) == OK, "Zapis po migracji")
	_check(_same_snapshot(_state(), updated), "Portrety zachowane przy ponownym wczytaniu")
	for record in updated.employees + updated.candidates:
		record.erase("portrait_slot")
	_check(_same_snapshot(updated, legacy), "Migracja nie zmienia pozostałych danych")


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
		_check(result == ERR_FILE_CORRUPT and _same_snapshot(original, _state()) and current_desk == game.placed_furniture[0], "Ochrona przed wadliwym zapisem %d" % i)


func _write_and_load(data: Dictionary) -> Error:
	var file := FileAccess.open(test_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "", true, true))
	file.close()
	var result: Error = game.storage.load_office(game)
	game.set_process(false)
	return result


func _kinds() -> Array:
	return game.placed_furniture.map(func(item): return item.furniture_data.furniture_id)


func _test_branch_saves(original: Dictionary) -> void:
	var previous := original.duplicate(true)
	previous.version = 8
	previous.furniture[2].type = 3
	previous.furniture[3].type = 4
	previous.furniture[0].pc_level = 2
	previous.economy.talents.ranks[4] = 1
	for person in previous.employees + previous.candidates:
		for key in ["temperament", "auto_breaks_enabled", "on_auto_break", "portrait_slot"]:
			person.erase(key)
	_check(_write_and_load(previous) == OK, "Zapis z gałęzi Bartka v8")
	_check(_kinds() == [1, 1, 5, 6], "Dawne numery 3 i 4 z v8 oznaczają lampę i klimatyzator")
	_check(game.placed_furniture[0].gear.pc_level == 2 and game.book.talents.ranks[4] == 1, "Sprzęt i talenty z v8")
	_check(game.book.balance == previous.economy.balance and game.book.talents.work == previous.economy.talents.work, "Saldo i postęp v8")
	_check(manager.employees[0].station == game.placed_furniture[0].gear, "Po migracji stanowisko i pracownik korzystają z tego samego sprzętu")

	var first := original.duplicate(true)
	first.version = 1
	first.furniture[2].type = 3
	first.furniture[3].type = 4
	for key in ["economy", "cleaner", "unlocked"]:
		first.erase(key)
	for item in first.furniture:
		for key in ["pc_level", "desk_level", "dirt"]:
			item.erase(key)
	for person in first.employees + first.candidates:
		person["work_steps"] = int(person.work_seconds / 5.0)
		for key in ["personality", "work_seconds", "job_seconds", "job_income", "completed",
			"earned_total", "last_payout", "mistakes", "on_break", "scam_id"]:
			person.erase(key)
	first.employees[0].auto_breaks_enabled = false
	_check(_write_and_load(first) == OK, "Zapis z EnvoMCP v1")
	_check(_kinds() == [1, 1, 3, 4], "Te same numery z v1 oznaczają drukarkę i ekspres")
	var worker: WorkerData = manager.employees[0]
	_check(worker.work_seconds == 70 and worker.level() == 2, "Kroki v1 przeliczone na sekundy tylko raz")
	_check(not worker.auto_breaks_enabled and worker.temperament == first.employees[0].temperament and worker.portrait_slot == first.employees[0].portrait_slot, "Ustawienia przerw, charakter i zdjęcie v1")
	_check(game.book.talents.available() == 2 and game.book.talents.work == 0, "Osobny stan drzewka po zmianie zapisu")


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _test_office_modes() -> void:
	var worker: WorkerData = manager.employees[0]
	var bar = game.toolbar
	var tree = bar.talents
	var progress = game.book.talents
	var comfort := worker.komfort
	_key(KEY_T)
	_check(tree.visible and bar.modal_open() and tree.progress == progress, "T otwiera drzewko wspólne z biurem")
	tree._change(1, 1)
	_check(progress.available() == 2 and not tree.feedback.is_empty(), "Blokada talentu bez rodzica")
	tree._change(4, 1)
	_check(worker.komfort == comfort + 3 and progress.available() == 1, "Ergonomia aktualizuje zajęte biurko")
	tree._change(4, -1)
	_check(worker.komfort == comfort and progress.available() == 2, "Zwrot punktu cofa efekt")
	tree._change(0, 1)
	tree._change(1, 1)
	tree._change(0, -1)
	_check(progress.available() == 0 and progress.ranks[0] == 1 and progress.ranks[1] == 1, "Nie można cofnąć wymaganego talentu")
	_key(KEY_F)
	_check(bar.finance.visible and not tree.visible, "F zastępuje drzewko panelem finansów")
	_key(KEY_C)
	_check(bar.cases.visible and not bar.finance.visible, "C otwiera rozmowy")
	_key(KEY_ESCAPE)
	_check(game.office_visible() and not bar.cases.visible, "Esc wraca do biura")
	game.book.add_bonus(2000)
	game._set_views(true, false)
	await process_frame
	await process_frame
	_place(PLANT, 24)
	_place(catalog.furniture_list[4], 20)
	_place(catalog.furniture_list[5], 30)
	game._set_views(false, false)
	_check(_kinds() == [1, 1, 3, 4, 2, 5, 6], "W biurze mieszczą się wszystkie sześć rodzajów mebli")
	var desk = game.placed_furniture[0]
	_check(game.upgrade_station(desk, true), "Ulepszenie przypisanego komputera")
	game.update_worker_stats(5.0)
	_check(progress.work == 5 and worker.work_seconds == 75, "Jeden zegar pracy i punktów zespołu")
	game.toggle_desk_break(desk)
	game.update_worker_stats(5.0)
	_check(progress.work == 5 and worker.work_seconds == 75, "Rezerwacja na przerwie nie daje punktów")
	manager.set_cleaner(true)
	var state := _state()
	_check(game.storage.save_office(game) == OK and game.storage.load_office(game) == OK, "Zapis po scaleniu v9")
	game.set_process(false)
	_check(_same_snapshot(state, _state()) and manager.cleaner_hired, "Sprzątanie, sprzęt, talenty, przerwa i sześć mebli zachowane w v9")
