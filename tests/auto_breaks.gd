extends SceneTree
# godot --headless --script res://tests/auto_breaks.gd
# Osobny proces, zatrzymany zegar statystyk i prywatna ścieżka zapisu.

const Actor = preload("res://Skrypty/Workers/walking_worker.gd")
var game
var manager
var catalog
var ui
var walks
var a: WorkerData
var b: WorkerData
var desk
var other
var machine
var test_path: String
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
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(test_path + suffix):
			DirAccess.remove_absolute(test_path + suffix)
	print("auto_breaks: %d / %d OK" % [checks - failures, checks])
	quit(1 if failures else 0)


func _timeout() -> void:
	_check(false, "Przekroczony czas testu ruchu")
	_finish()


func _frames(count := 2) -> void:
	for i in count:
		await process_frame


func _push(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _frames()


func _hit(control: Control) -> void:
	var point := control.get_global_transform_with_canvas() * (control.size / 2)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	await _push(motion)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		await _push(event)


func _point(index: int) -> void:
	var cell: Control = game.grid.get_child(index)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = cell.get_rect().get_center()
	game.grid.gui_input.emit(event)


func _build(index: int, cell: int, flip := false) -> Sprite2D:
	catalog.select_furniture(catalog.furniture_list[index])
	_point(cell)
	game.set_facing(game.object, flip)
	_point(cell)
	return game.placed_furniture.back()


func _advance(seconds: float) -> void:
	for step in roundi(seconds*40):
		walks.advance(0.025)


func _run() -> void:
	root.size = root.content_scale_size
	manager = root.get_node("WorkerManager")
	catalog = root.get_node("CatalogManager")
	game = load("res://Sceny/Test.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	walks = game.walks
	ui = game.workers
	game.set_process(false)
	for candidate in manager.candidates:
		candidate.personality = WorkerData.Personality.FOCUS
	# Układ do testowania przejść i wyposażenia jest większy niż biuro startowe.
	game.book.add_bonus(25000)
	create_timer(20.0).timeout.connect(_timeout)
	var folder := OS.get_environment("TEMP")
	if folder.is_empty():
		folder = "user://"
	test_path = folder.path_join("sct_breaks_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
	game.storage.path = test_path
	game._set_views(true, false)
	await _frames(3)
	desk = _build(0, 17)
	other = _build(0, 21, true)
	machine = _build(3, 43)
	a = manager.candidates[0]
	b = manager.candidates[1]
	manager.hire_worker(a)
	manager.hire_worker(b)
	game.assign_employee(a, desk)
	game.assign_employee(b, other)
	game._set_views(false, false)
	_advance(12)
	_cycle()
	_queue()
	await _controls_and_save()
	_changes()
	_blocked_break()
	_rush_hour()
	await _frames()
	_finish()


func _cycle() -> void:
	a.energy = 24
	game.update_worker_stats()
	_check(is_equal_approx(a.energy, 22) and a.is_tired() and not a.on_auto_break, "Ostrzeżenie przed przerwą")
	game.update_worker_stats()
	_check(is_equal_approx(a.energy, 20) and a.on_auto_break and not a.is_working(), "Próg 20, brak podwójnego kroku")
	_check(a.work_steps == 2 and a.has_workplace() and desk.assigned_worker == a, "Przydział zachowany")
	_check(manager.free_workers == 0 and not game._can_remove_furniture(desk), "Ochrona biurka i etatu")
	_check(not desk.get_node("SeatedWorker").visible and walks.actors.has(a), "Jedna postać podczas przerwy")
	_advance(8)
	_check(walks.actors[a].phase == Actor.Phase.REST and walks.actors[a].coffee, "Przerwa przy ekspresie")
	# Po 50 s odpoczynku przypada koniec dnia i jednorazowa premia 24 energii.
	for i in 11:
		game.update_worker_stats()
	_check(a.on_auto_break and a.work_steps == 2 and is_equal_approx(a.energy, 77), "Regeneracja bez XP")
	game.update_worker_stats()
	_check(not a.on_auto_break and is_equal_approx(a.energy, 80) and a.work_steps == 2, "Powrót bez kosztu drugiego kroku")
	_check(walks.actors[a].desk == desk and a.coffee_place == 0, "Celem jest własne biurko")
	_advance(12)
	_check(not walks.actors.has(a) and desk.get_node("SeatedWorker").visible, "Zakończony powrót")
	game.update_worker_stats()
	_check(a.work_steps == 3 and is_equal_approx(a.energy, 78), "Wznowione naliczanie pracy")


func _queue() -> void:
	b.energy = 22
	game.update_worker_stats()
	a.energy = 22
	game.update_worker_stats()
	_check(b.coffee_place == 1 and a.coffee_place == 2, "Kolejność zgłoszeń, niezależnie od ID")
	var first = walks.actors[b]
	var next = walks.actors[a]
	_check(first.destination != next.destination and first.coffee and not next.coffee, "Osobne miejsca, jeden kubek")
	_advance(7)
	_check(first.phase == Actor.Phase.REST and next.phase == Actor.Phase.REST, "Obie osoby doszły do kolejki")
	_check(first.cup_time > 0 and next.cup_time == 0, "Oczekiwanie bez picia")
	var exclusive := true
	for i in 400:
		walks.advance(0.025)
		exclusive = exclusive and not (first.coffee and next.coffee)
	_check(exclusive and first.had_coffee and not first.coffee, "Jedna obsługa naraz")
	_check(a.coffee_place == 1 and b.coffee_place == 0 and next.coffee, "Kolejka posuwa się samoczynnie")
	_check(next.phase == Actor.Phase.REST and walks._neighbors(43).has(next.cell), "Następna osoba przy ekspresie")


func _controls_and_save() -> void:
	game._set_views(false, true)
	ui.tabs.current_tab = 1
	await _frames(3)
	var card = ui.worker_list.get_child(0)
	var bar: TabBar = ui.tabs.get_tab_bar()
	var tab := bar.get_global_transform_with_canvas() * bar.get_tab_rect(2)
	var button: Rect2 = card.auto_button.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, card.auto_button.size)
	_check(ui.tabs.get_tab_count() == 3 and not tab.intersects(button), "Przycisk przerw nie zasłania sprzątania")
	_check(card.auto_button.visible and card.needs.text.contains("Powrót"), "Teczka objaśnia automatyczny powrót")
	_check(card.rest_button.text == "Odłącz od biurka", "Czytelna alternatywa przerwy ręcznej")
	await _hit(card.auto_button)
	_check(not a.auto_breaks_enabled and not a.on_auto_break and walks.actors[a].desk == desk, "Wyłączenie skraca przerwę")
	_check(b.on_auto_break and b.auto_breaks_enabled, "Ustawienie osobne dla każdej osoby")
	game._set_views(false, false)
	_advance(10)
	game.update_worker_stats()
	_check(is_equal_approx(a.energy, 18) and not a.on_auto_break, "Przy wyłączonej opcji niski poziom nie wysyła na przerwę")
	_check(game.storage.save_office(game) == OK, "Zapis podczas automatycznej przerwy")
	var old = walks.actors[b]
	_check(game.storage.load_office(game) == OK, "Odczyt przerwy")
	game.set_process(false)
	a = manager.employees[0]
	b = manager.employees[1]
	desk = game.get_worker_workplace(a)
	other = game.get_worker_workplace(b)
	machine = game.placed_furniture[2]
	_check(not a.auto_breaks_enabled and b.on_auto_break and b.has_workplace(), "Opcja i rezerwacja w zapisie v1")
	_check(old.is_queued_for_deletion() and walks.actors.has(b) and not other.get_node("SeatedWorker").visible, "Nowa postać bez duplikatu")
	var data: Dictionary = game.storage.snapshot(game)
	data.employees[1].on_auto_break = "true"
	_check(game.storage._prepare(game, data).is_empty(), "Odrzucenie złego typu przerwy")
	data.employees[1].on_auto_break = true
	data.employees[1].workplace_id = -1
	_check(game.storage._prepare(game, data).is_empty(), "Odrzucenie przerwy automatycznej bez rezerwacji")
	for person in data.employees + data.candidates:
		person.erase("auto_breaks_enabled")
		person.erase("on_auto_break")
	var plan: Dictionary = game.storage._prepare(game, data)
	_check(not plan.is_empty() and plan.team[0].auto_breaks_enabled and not plan.team[1].on_auto_break, "Starsze biuro v1")


func _changes() -> void:
	game._set_views(true, false)
	game.move_furniture(other)
	_point(19)
	_check(b.on_auto_break and other.assigned_worker == b, "Rezerwacja podąża za przesuniętym biurkiem")
	game.move_furniture(machine)
	_point(45)
	_check(walks.actors[b].machine == 45 and walks._neighbors(45).has(walks.actors[b].destination), "Przeniesienie ekspresu")
	game.remove_furniture(machine)
	_check(b.coffee_place == 0 and not walks.actors[b].coffee, "Usunięcie ekspresu zwalnia kolejkę")
	_advance(8)
	b.energy = 78
	game.update_worker_stats()
	_advance(12)
	_check(not walks.actors.has(b) and other.get_node("SeatedWorker").visible and other.occupied_cells[0].get_index() == 19,
		"Powrót do przesuniętego biurka bez ekspresu")
	machine = _build(3, 43)
	var second = _build(3, 45)
	game.unassign_employee(desk)
	game.unassign_employee(other)
	_check(a.coffee_place == 1 and b.coffee_place == 1 and walks.actors[a].machine != walks.actors[b].machine, "Równoległa obsługa przez dwa ekspresy")
	game.remove_furniture(second)
	_check(a.coffee_place == 1 and b.coffee_place == 2, "Po usunięciu ekspresu kolejka się łączy")
	manager.fire_worker(a)
	_check(b.coffee_place == 1 and not walks.actors.has(a) and not walks._break_order.has(a), "Zwolnienie pierwszej osoby")
	game.update_worker_stats()
	_check(not b.has_workplace() and not b.on_auto_break, "Ręczna przerwa nie kończy się sama")
	game.assign_employee(b, other)
	_advance(12)


func _blocked_break() -> void:
	for cell in [11,18,20,27]:
		_build(2, cell)
	b.energy = 19
	var steps: int = b.work_steps
	game.update_worker_stats()
	_check(b.on_auto_break and b.work_steps == steps and is_equal_approx(b.energy, 22), "Odpoczynek bez XP także przy odciętym biurku")
	_check(not walks.actors.has(b) and other.get_node("SeatedWorker").visible, "Brak marszu przez meble")
	game.remove_furniture(game.placed_furniture.back())
	_check(walks.actors.has(b) and not other.get_node("SeatedWorker").visible, "Po otwarciu przejścia można wyjść")
	game.unassign_employee(other)
	_check(not b.on_auto_break and not other.has_worker() and not b.has_workplace(), "Zmiana przerwy na ręczną")
	b.energy = 100
	game.update_worker_stats()
	_check(not other.has_worker() and not b.has_workplace(), "Przerwa ręczna nadal pod kontrolą gracza")


func _rush_hour() -> void:
	for worker in manager.employees.duplicate():
		manager.fire_worker(worker)
	for item in game.placed_furniture.duplicate():
		game.remove_furniture(item)
	var desks := []
	for i in [8,10,12,14,24,26,28,30,40,42,45,47]:
		desks.append(_build(0, i, i == 28))
	_build(3, 44)
	_build(1, 55)
	_build(3, 23)
	_build(2, 15, true)
	_build(1, 7)
	game._set_views(false, false)
	for item in desks:
		var person = manager.candidates[0]
		person.personality = WorkerData.Personality.FOCUS
		manager.hire_worker(person)
		game.assign_employee(person, item)
	_advance(24)
	_check(walks.actors.is_empty(), "Dwanaście osób dociera do biurek przez wspólny korytarz")
	for person in manager.employees:
		person.energy = 22
	game.update_worker_stats()
	var served := {}
	var exclusive := true
	var inside := true
	var floor_rect := Rect2(Vector2.ZERO, game.grid.size)
	var to_grid: Transform2D = game.grid.get_global_transform().affine_inverse()
	for tick in 20:
		for frame in 100:
			walks.advance(0.05)
			var busy := {}
			for person in walks.actors:
				var actor = walks.actors[person]
				var feet: Vector2 = to_grid * actor.body.global_position
				inside = inside and floor_rect.has_point(feet)
				if actor.coffee and actor.phase == Actor.Phase.REST:
					exclusive = exclusive and not busy.has(actor.machine)
					busy[actor.machine] = true
					served[person] = true
		game.update_worker_stats()
	_advance(24)
	_check(inside and exclusive, "Wszyscy na podłodze i po jednej osobie przy ekspresie")
	_check(served.size() == desks.size(), "Obie kolejki obsłużyły wszystkich")
	_check(walks.actors.is_empty() and manager.free_workers == 0, "Pełny zespół wrócił na miejsca bez zatoru")
