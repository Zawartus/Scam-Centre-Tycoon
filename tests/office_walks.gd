extends SceneTree
# godot --headless --script res://tests/office_walks.gd
# Osobny proces, zatrzymany zegar statystyk i prywatna ścieżka zapisu.

const Actor = preload("res://Skrypty/Workers/walking_worker.gd")
const Art = preload("res://Skrypty/Workers/walk_art.gd")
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
	print("office_walks: %d / %d OK" % [checks - failures, checks])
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


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		await _push(event)


func _click(point: Vector2, which := MOUSE_BUTTON_LEFT) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	await _push(motion)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = which
		event.position = point
		event.global_position = point
		event.pressed = down
		await _push(event)


func _hit(control: Control) -> void:
	await _click(control.get_global_transform_with_canvas() * (control.size / 2))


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
	var folder := OS.get_environment("TEMP")
	if folder.is_empty():
		folder = ProjectSettings.globalize_path("user://")
	test_path = folder.path_join("sct_walks_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
	create_timer(20.0).timeout.connect(_timeout)
	manager = root.get_node("WorkerManager")
	catalog = root.get_node("CatalogManager")
	change_scene_to_file("res://Sceny/Test.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	# Układ do testowania przejść i wyposażenia jest większy niż biuro startowe.
	game.book.add_bonus(25000)
	game.storage.path = test_path
	walks = game.walks
	ui = game.workers
	game._set_views(true, false)
	await _frames(3)
	desk = _build(0, 17)
	other = _build(0, 19, true)
	machine = _build(3, 46)
	_build(2, 33)
	a = manager.candidates[0]
	b = manager.candidates[1]
	manager.hire_worker(a)
	manager.hire_worker(b)
	_check(walks.actors.size() == 2, "Po zatrudnieniu obie osoby widać na planie")
	_check(walks.actors[a].cell != walks.actors[b].cell, "Różne pola wejściowe")
	_check(walks.actors[a].destination != walks.actors[b].destination, "Osobne miejsca przy ekspresie")
	_check(not walks._neighbors(7).has(8) and not walks._neighbors(8).has(7), "Brak przejścia przez skraj wiersza")
	_check(game.assign_employee(a, desk), "Przydział w drodze na przerwę")
	_check(not game.assign_employee(b, desk), "Rezerwacja działa w drodze do biurka")
	_check(game.assign_employee(b, other) and manager.free_workers == 0, "Drugie stanowisko, bez podwójnego slotu")
	_check(not desk.get_node("SeatedWorker").visible and not desk.hits_employee(Vector2(-16,-37)), "Niewidoczna postać nie przyjmuje trafień")
	_advance(12)
	_check(walks.actors.is_empty() and desk.get_node("SeatedWorker").visible, "Zakończenie obu przejść")
	_check(other.get_node("SeatedWorker").flip_h, "Obrócony pracownik po zajęciu miejsca")
	await _ui_break()
	_replan()
	_return_walk()
	_interrupt()
	_save_and_restore()
	_blocked()
	_crowd()
	_art()
	await _frames()
	_finish()


func _ui_break() -> void:
	await _key(KEY_V)
	ui.tabs.current_tab = 1
	await _frames(3)
	_check(ui.locate_button.is_visible_in_tree(), "Przycisk w teczce pracownika")
	await _hit(ui.worker_list.get_child(0).rest_button)
	var walker: Actor = walks.actors[a]
	_check(walker.phase == Actor.Phase.RISE and walker.cell == 25, "Wstawanie po stronie krzesła")
	_check(not desk.has_worker() and not a.has_workplace() and manager.free_workers == 0, "Przerwa nie zwalnia etatu")
	_check(not desk.get_node("SeatedWorker").visible, "Tylko jedna sylwetka")
	var old := walker.global_position
	walks._process(0.8)
	_check(walker.global_position == old, "Teczka nie zasłania rozpoczętego kroku")
	await _hit(ui.locate_button)
	_check(not ui.visible and walks._marker.visible and walks._marker.text.contains(a.employee_name), "Pokaż w biurze wskazuje wybraną osobę")
	_advance(0.8)
	_check(walker.phase == Actor.Phase.WALK and walker.global_position != old, "Ruch po zamknięciu teczki")
	_check(walker.coffee and not walker.route.has(33) and not walker.route.has(46), "Obejście drukarki do ekspresu")
	var first := walker.body.texture
	_advance(0.1)
	_check(walker.body.texture != first, "Zmiana klatki w marszu")
	_check((walker.body.offset + Vector2(0,24)).is_zero_approx(), "Punkt stóp nad cieniem")
	_check(a.energy == 100 and a.work_steps == 0, "Sam ruch nie modyfikuje statystyk")


func _replan() -> void:
	var walker: Actor = walks.actors[a]
	var before := walker.route.duplicate()
	var old := walker.global_position
	game._set_views(true, false)
	game.move_furniture(machine)
	_point(61, false)
	walks._process(0.5)
	_check(walker.route == before and walker.global_position == old, "Podgląd nie zmienia trasy")
	game.cancel_placement()
	_check(walker.route == before, "Anulowanie zachowuje trasę")
	var obstruction: int = before[1]
	_build(2, obstruction)
	_check(not walker.route.has(obstruction) and walker.global_position == old, "Objazd nowego mebla bez skoku")
	game.move_furniture(machine)
	_point(60)
	_check(walker.coffee and walks._neighbors(60).has(walker.destination), "Nowy cel po przeniesieniu ekspresu")
	_advance(12)
	_check(walker.phase == Actor.Phase.REST and walker.coffee and not walks._marker.visible, "Picie kawy i wygaszenie podpisu")
	var cup := walker.body.texture
	_advance(1.7)
	_check(walker.body.texture != cup, "Uniesienie kubka")
	game.remove_furniture(machine)
	_advance(12)
	_check(not walker.coffee and walker.phase == Actor.Phase.REST, "Bez ekspresu pracownik odpoczywa bez kubka")
	_build(1, 39)
	_advance(12)
	_check(walks._neighbors(39).has(walker.cell), "Przerwa obok rośliny")
	_check(walker.global_position.is_equal_approx(game.anchor_position(game.grid.get_child(walker.cell))), "Stopy nad wybranym polem")


func _return_walk() -> void:
	_check(game.assign_employee(a, desk) and a.has_workplace(), "Natychmiastowy przydział w drodze powrotnej")
	var walker: Actor = walks.actors[a]
	var seated = desk.get_node("SeatedWorker")
	game.update_worker_stats()
	_check(a.work_steps == 0 and a.energy == 100 and not seated.visible, "Marsz bez XP ani zużycia energii")
	game.selected_object = desk
	game._on_furniture_menu_pressed(1)
	_check(walker.destination == 18, "Nowa strona dojścia po odbiciu")
	game.move_furniture(desk)
	_point(9)
	_check(walker.destination == 10, "Cel po przeniesieniu zajętego biurka")
	for step in 480:
		if walker.phase == Actor.Phase.SIT:
			break
		walks.advance(0.025)
	_check(walker.phase == Actor.Phase.SIT and not seated.visible, "Osobna faza siadania")
	_advance(1)
	_check(seated.visible and seated.flip_h and not walks.actors.has(a), "Po dojściu pisze tylko jedna postać")
	_check(a.work_steps == 0 and manager.free_workers == 0, "Animacja nie przyznaje doświadczenia")
	game.update_worker_stats()
	_check(a.work_steps == 1, "Doświadczenie po zajęciu krzesła")


func _interrupt() -> void:
	game.unassign_employee(desk)
	_advance(0.25)
	var walker: Actor = walks.actors[a]
	var position := walker.global_position
	game.assign_employee(a, desk)
	_check(walker.phase == Actor.Phase.SIT and walker.global_position == position, "Płynne zawrócenie podczas wstawania")
	_advance(0.1)
	game.unassign_employee(desk)
	_check(walker.phase == Actor.Phase.RISE, "Ponowne wstawanie w trakcie siadania")
	_advance(1)
	position = walker.global_position
	game.assign_employee(a, desk)
	_check(walks.actors[a] == walker and walker.global_position == position, "Zawrócenie bez teleportacji")
	game.unassign_employee(other)
	_advance(0.9)
	manager.fire_worker(b)
	_check(not walks.actors.has(b) and not other.has_worker() and manager.free_workers == 1, "Zwolnienie w marszu")


func _save_and_restore() -> void:
	_check(walks.actors.has(a) and game.storage.save_office(game) == OK, "Zapis podczas powrotu")
	var old: Actor = walks.actors[a]
	_check(game.storage.load_office(game) == OK, "Odtworzenie biura")
	game.set_process(false)
	_check(old.is_queued_for_deletion() and walks.actors.is_empty(), "Wymiana starych referencji")
	a = manager.employees[0]
	desk = game.get_worker_workplace(a)
	_check(desk.get_node("SeatedWorker").visible and a.work_steps == 1, "Po odczycie pracownik siedzi przy właściwym biurku")
	game.unassign_employee(desk)
	_check(game.storage.save_office(game) == OK and game.storage.load_office(game) == OK, "Zapis i odczyt na przerwie")
	game.set_process(false)
	a = manager.employees[0]
	desk = game.placed_furniture[0]
	_check(walks.actors.has(a) and not a.has_workplace(), "Ponowne utworzenie postaci na przerwie")


func _blocked() -> void:
	game._set_views(true, false)
	for i in [1,8,10,17]:
		_build(2, i)
	_check(game.assign_employee(a, desk), "Przydział mimo odciętego biurka")
	_check(not walks.actors.has(a) and desk.get_node("SeatedWorker").visible, "Bez przejścia przez zablokowane pole")
	game.unassign_employee(desk)
	_check(not a.has_workplace() and not walks.actors.has(a), "Brak wyjścia nie tworzy ducha")
	walks.sync_staff()
	_check(not walks.actors.has(a), "Odświeżenie zespołu nie przenosi osoby przez ścianę")
	game.remove_furniture(game.placed_furniture.back())
	_check(walks.actors.has(a) and walks.actors[a].cell == 17, "Wznowienie po otwarciu przejścia")


func _crowd() -> void:
	manager.fire_worker(a)
	for item in game.placed_furniture.duplicate():
		game.remove_furniture(item)
	var desks := []
	for i in [10,12,26,28,42,44]:
		desks.append(_build(0, i, i in [12,28,44]))
		manager.hire_worker(manager.candidates[0])
		game.assign_employee(manager.employees.back(), desks.back())
	_build(1, 6)
	_build(3, 38)
	_build(1, 58)
	_build(2, 32)
	_advance(16)
	_check(walks.actors.is_empty(), "Sześć osób dotarło do biurek")
	for item in desks:
		game.unassign_employee(item)
	var closest := INF
	var spots := {}
	for actor in walks.actors.values():
		spots[actor.destination] = true
	_check(spots.size() == desks.size(), "Sześć różnych celów na wspólnej przerwie")
	for step in 200:
		walks.advance(0.05)
		var group: Array = walks.actors.values()
		for i in group.size():
			for j in i:
				closest = minf(closest, group[i].global_position.distance_to(group[j].global_position))
	_check(closest > 15.0, "Grupa zachowuje odstęp na skrzyżowaniu w tym układzie")
	_check(walks.actors.values().all(func(w): return w.phase == Actor.Phase.REST), "Grupa doszła na przerwę")
	for i in desks.size():
		game.assign_employee(manager.employees[i], desks[i])
	_advance(16)
	_check(walks.actors.is_empty() and manager.free_workers == 0, "Wspólny powrót bez blokady")


func _art() -> void:
	for clip in Art.COUNTS:
		var valid := true
		for i in Art.COUNTS[clip]:
			var frame := Art.frame(clip, i)
			valid = valid and frame.get_size() == Vector2(48,64) and frame == Art.frame(clip, i)
		_check(valid, "Wymiary i pamięć klatek " + str(clip))
