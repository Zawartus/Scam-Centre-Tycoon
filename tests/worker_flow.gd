extends SceneTree
# Z katalogu projektu: godot --headless --script res://tests/worker_flow.gd
# Test działa w osobnym procesie. Błędy testu zwracają kod wyjścia 1.

var game
var manager
var failures := 0
var checks := 0
var updates := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _place(data: FurnitureData, index: int) -> Sprite2D:
	# Sygnał grida przyjmuje współrzędne lokalne. Pierwszy klik to podgląd.
	root.get_node("CatalogManager").select_furniture(data)
	var cell: Control = game.grid.get_child(index)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = cell.get_rect().get_center()
	game.grid.gui_input.emit(event)
	game.grid.gui_input.emit(event)
	return game.placed_furniture.back()


func _test_growth() -> void:
	for specialty in WorkerData.SPECIALTIES.size():
		var worker := WorkerData.new()
		worker.specialty = specialty
		for i in WorkerData.STEPS_PER_LEVEL - 1:
			worker.advance_stats(true)
		worker.advance_stats(false)
		_check(worker.level() == 1 and worker.work_steps == WorkerData.STEPS_PER_LEVEL - 1, "Przerwa nie daje awansu")
		worker.advance_stats(true)
		var values := Vector2i(worker.praca_pod_presja, worker.sila_perswazji)
		_check(worker.level() == 2 and values == [Vector2i(52, 50), Vector2i(50, 52), Vector2i(51, 51)][specialty], "Awans zgodny ze specjalizacją")
		worker.praca_pod_presja = 100
		worker.sila_perswazji = 100
		for i in WorkerData.STEPS_PER_LEVEL:
			worker.advance_stats(true)
		_check(worker.praca_pod_presja == 100 and worker.sila_perswazji == 100, "Górna granica umiejętności")


func _run() -> void:
	create_timer(10.0).timeout.connect(_timeout)
	_test_growth()
	manager = root.get_node("WorkerManager")
	change_scene_to_file("res://Sceny/Test.tscn")
	await scene_changed
	game = current_scene
	var timer: Timer = game.get_node("WorkerStatsTimer")
	_check(not timer.is_stopped() and timer.wait_time == 5.0, "Timer statystyk")
	timer.stop()
	game._set_views(true, false)
	await process_frame
	await process_frame

	var offers = manager.candidates.duplicate()
	_check(offers.size() == 3, "Początkowa liczba ofert")
	var first = offers[0]
	var second = offers[1]
	manager.hire_worker(first)
	_check(manager.employees.is_empty() and manager.candidates[0] == first, "Brak biurka")

	var plant = load("res://Sceny/Catalog/Furnitures/plant_1.tres")
	var desk = load("res://Sceny/Catalog/Furnitures/basic_desk.tres")
	var decoration := _place(plant, 8)
	var left = _place(desk, 17)
	_check(manager.free_workers == 1, "Dekoracja i biurko dają jedno miejsce")
	manager.hire_worker(first)
	manager.hire_worker(second)
	_check(manager.employees.size() == 1 and manager.free_workers == 0, "Limit przyjęć")
	_check(manager.candidates.size() == 3 and manager.candidates[1] == second, "Pozostałe oferty")
	var replacement = manager.candidates[0]
	_check(replacement.employee_id != first.employee_id, "Unikalne ID nowej osoby")
	_check(replacement.salary == first.salary and replacement.job == first.job, "Warunki oferty")

	var right = _place(desk, 48)
	manager.hire_worker(second)
	game.selected_object = left
	game.assign_employee(first)
	game.selected_object = right
	game.assign_employee(first)
	_check(not right.has_worker(), "Blokada podwójnego przypisania")
	game.assign_employee(second)
	_check(first.workplace_id != second.workplace_id, "Różne numery stanowisk")
	game.remove_furniture(left)
	_check(game.placed_furniture.has(left), "Ochrona zajętego biurka")
	_check(first.komfort == 60 and second.komfort == 50, "Zasięg pierwszej rośliny")
	_place(plant, 9)
	_check(first.komfort == 70, "Sumowanie komfortu")
	game._set_views(false, true)
	await process_frame

	var card = game.workers.worker_list.get_child(0)
	first.hapiness = 50
	manager.worker_stats_changed.connect(func(): updates += 1)
	timer.timeout.emit()
	_check(updates == 1 and first.hapiness == 51 and first.energy == 98, "Jeden krok symulacji")
	_check(card == game.workers.worker_list.get_child(0) and card.h_bar.value == 51, "Karta bez przebudowy")
	card.rest_button.pressed.emit()
	_check(not left.has_worker() and first.workplace_id == -1, "Odpięcie przez kartę")
	_check(right.assigned_worker == second and manager.free_workers == 0, "Przerwa nie zwalnia miejsca")
	timer.timeout.emit()
	_check(first.komfort == 0 and first.energy == 100 and second.energy == 96, "Odpoczynek i praca")
	game.selected_object = left
	game.assign_employee(first)
	game.remove_furniture(decoration)
	_check(first.komfort == 60 and first.energy == 100, "Usunięcie dekoracji bez upływu czasu")
	manager.fire_worker(first)
	_check(first.workplace_id == -1 and not left.has_worker(), "Automatyczne odpięcie")
	_check(manager.free_workers == 1 and not manager.candidates.has(first), "Zwolnienie pracownika")
	await process_frame
	print("worker_flow: %d / %d OK" % [checks - failures, checks])
	quit(1 if failures else 0)


func _timeout() -> void:
	push_error("Test worker_flow nie zakończył się w 10 s.")
	quit(1)
