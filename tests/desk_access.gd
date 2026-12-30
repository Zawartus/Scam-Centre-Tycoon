extends SceneTree
# godot --headless --path . --script res://tests/desk_access.gd
# Osobny proces, bez zapisu plików biura gracza.

const ChairPath = preload("res://Skrypty/Workers/chair_path.gd")
const Hint = preload("res://Grid/grid_cell.gd").Hint
var game
var manager
var catalog
var access
var picker
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	root.size = root.content_scale_size
	create_timer(15.0).timeout.connect(func(): quit(1))
	manager = root.get_node("WorkerManager")
	catalog = root.get_node("CatalogManager")
	# Jak przy F5, bez klatki na usunięcie starych pól przed _ready().
	# change_scene_to_file() dawało siatce czas na opróżnienie kolejki.
	game = load("res://Sceny/Test.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var count: int = game.grid.width * game.grid.height
	_check(game.grid.get_child_count() == count, "Od pierwszej klatki dokładnie tyle pól, ile ma biuro")
	_check(game.walks.points.size() == count, "Mapa ruchu bez tymczasowych pól")
	game.set_process(false)
	# Układ do testowania przejść i wyposażenia jest większy niż biuro startowe.
	game.book.add_bonus(25000)
	access = game.toolbar.access
	picker = game.picker
	game._set_views(true, false)
	await process_frame
	await process_frame
	_cold_start()
	_reset()
	_chair_bounds()
	_reset()
	_preview()
	_reset()
	_corner()
	_reset()
	_partition()
	_reset()
	_dead_end()
	_reset()
	_approaches()
	_reset()
	_mid_step()
	_reset()
	await process_frame
	print("desk_access: %d / %d OK" % [checks-failures, checks])
	quit(1 if failures else 0)


func _reset() -> void:
	game._set_views(false, false)
	for person in manager.employees.duplicate():
		manager.fire_worker(person)
	for item in game.placed_furniture.duplicate():
		game.remove_furniture(item)
	game._set_views(true, false)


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


func _cold_start() -> void:
	var grid: GridContainer = game.grid
	var walks = game.walks
	var aligned: bool = grid.get_child_count() == walks.points.size()
	for cell: Control in grid.get_children():
		var center := cell.get_global_transform() * (cell.size * 0.5)
		aligned = aligned and center.distance_to(walks.points[cell.get_index()]) < 0.001
	_check(aligned, "Wszystkie punkty ruchu pokrywają się ze środkami widocznych pól")

	# Układ ze zgłoszenia. Trasa zaczyna się przy zatrudnieniu, bez
	# ręcznego podstawiania postaci na pole obok krzesła.
	var desk := _build(0, 27)
	_build(2, 33)
	_build(2, 28, true)
	_build(2, 43)
	game._set_views(false, false)
	var worker: WorkerData = manager.candidates[0]
	manager.hire_worker(worker)
	var actor = walks.actors[worker]
	var floor_rect := Rect2(Vector2.ZERO, grid.size)
	var on_floor := true
	var sitting_down := false
	for i in 600:
		if i == 120:
			game._begin_assignment(worker)
			picker.badges.get_child(0).pressed.emit()
			game._set_views(false, false)
		if i == 160:
			game.camera.pan = Vector2(40, 100)
			game.camera.zoom_factor = 1.12
			game.camera.frame_office()
		if not walks.actors.has(worker):
			break
		var feet: Vector2 = grid.get_global_transform().affine_inverse() * actor.global_position
		on_floor = on_floor and floor_rect.has_point(feet)
		sitting_down = sitting_down or actor.phase == actor.Phase.SIT
		walks.advance(1.0 / 60.0)
	game.camera.reset_view()
	_check(on_floor, "Od zatrudnienia do siadu stopy nie wychodzą za krawędź podłogi")
	_check(sitting_down and not walks.actors.has(worker) and desk.get_node("SeatedWorker").visible,
		"Po pierwszym uruchomieniu pracownik dochodzi do krzesła między drukarkami")


func _chair_bounds() -> void:
	var desk := _build(0, 0)
	var grid: GridContainer = game.grid
	var to_grid := grid.get_global_transform().affine_inverse()
	var floor_rect := Rect2(Vector2.ZERO, grid.size)
	# sample_baked() interpoluje liniowo między tymi punktami. Sprawdzamy
	# też siedzisko, aby objąć ostatni ruch od obrotu do siadu.
	for flipped in [false, true]:
		game.set_facing(desk, flipped)
		var outside := []
		for cell: Control in grid.get_children():
			desk.global_position = game.anchor_position(cell)
			for door in game.walks._neighbors(cell.get_index()):
				var step := ChairPath.new(desk, game.walks.points[door])
				var points := step.curve.get_baked_points()
				points.append(step.seat)
				for point in points:
					if not floor_rect.has_point(to_grid * point):
						outside.append(Vector2i(cell.get_index(), door))
						break
		_check(outside.is_empty(), "Dojścia poza podłogą przy odbiciu %s — %s" % [flipped, outside])


func _preview() -> void:
	# Pole 27 jest ostatnim wspólnym wyjściem z dwóch biurek.
	var left = _build(0, 26)
	var right = _build(0, 28, true)
	for i in [18,25,34,20,29,36]:
		_build(2, i)
	var worker: WorkerData = manager.candidates[0]
	manager.hire_worker(worker)
	game.assign_employee(worker, left)
	var actor = game.walks.actors[worker]
	var route: Array = actor.route.duplicate()
	var count: int = manager.free_workers
	catalog.select_furniture(catalog.furniture_list[1])
	_point(27)
	_check(game.isValid and access.newly_closed.size() == 2, "Jedno pole odcina dwa biurka")
	_check(access.closed.has(left) and access.closed.has(right), "Oznaczenie obu stron")
	_check(game.grid.get_child(27).hint == Hint.CAUTION, "Ostrzeżenie ma osobny kolor")
	_check(not game.grid.get_child(27).full and game.walks.closed_desks().is_empty(), "Podgląd nie zajmuje pól")
	_check(actor.route == route and manager.free_workers == count, "Brak zmiany trasy i etatów")
	_check(game.catalog.column.get_node("Info").text.contains("zasięgu"), "Pozostaje informacja o zasięgu")
	_check(game.toolbar.notice.position.y > access.banner.get_rect().end.y, "Potwierdzenie zapisu nie zasłoni ostrzeżenia")
	_point(25, false)
	_check(not game.isValid and access.newly_closed.is_empty(), "Kolizja ma priorytet")
	_check(game.grid.get_child(25).hint == Hint.BLOCKED, "Zajęte pole pozostaje czerwone")
	_point(27, false)
	game._clear_target()
	_check(not access.banner.visible and not game.object.visible, "Znika komunikat po wyjściu z siatki")
	_point(27)
	_check(access.closed.size() == 2 and access.newly_closed.is_empty(), "Po zatwierdzeniu trwałe znaczniki")
	_check(left.assigned_worker == worker and manager.free_workers == count, "Zachowanie przydziału mimo odcięcia")
	game.selected_object = left
	game.refresh_furniture_menu()
	_check(game.furniture_menu.get_item_text(3).contains("brak dojścia"), "Ostrzeżenie w menu PPM")
	var obstacle = game.placed_furniture.back()
	game.move_furniture(obstacle)
	_point(41, false)
	_check(access.reopened.size() == 2 and access.closed.is_empty(), "Odsunięcie przeszkody otwiera dwa dojścia")
	_check(game.walks.closed_desks().size() == 2, "Rzeczywista mapa jeszcze niezmieniona")
	game.cancel_placement()
	_check(access.closed.size() == 2 and access.reopened.is_empty(), "Anulowanie przywraca oznaczenia")
	game._set_views(false, false)
	_check(not access.visible and access.closed.is_empty(), "Brak znaczników w biurze")
	game._set_views(true, false)
	_check(access.closed.size() == 2, "Ponowne wejście do budowy")
	game.remove_furniture(obstacle)
	_check(not access.banner.visible and access.closed.is_empty(), "Usunięcie przeszkody odświeża ostrzeżenia")
	_check(game.toolbar.notice.position.y == 12, "Powrót powiadomień na zwykłą wysokość")


func _corner() -> void:
	_build(2, 6)
	var blocker = _build(1, 15)
	catalog.select_furniture(catalog.furniture_list[0])
	_point(7)
	_check(access.newly_closed.has(game.object), "Nowe biurko w rogu nie ma wyjścia przez skraj wiersza")
	_check(access.heading.text.contains("Tu nie ma") and not access.heading.text.contains("-1"), "Biurko bez identyfikatora")
	_point(8, false)
	_check(access.closed.is_empty() and not access.banner.visible, "Wolny bok wystarcza")
	_point(8)
	var desk = game.placed_furniture.back()
	game.move_furniture(desk)
	_point(7, false)
	_check(access.newly_closed.has(desk) and access.closed[desk] == 7, "Podgląd przenoszonego biurka")
	game.cancel_placement()
	_check(access.closed.is_empty() and desk.occupied_cells[0].get_index() == 8, "Anulowanie ruchu biurka")
	game.move_furniture(blocker)
	_point(7, false)
	_check(access.closed.is_empty(), "Przeniesienie przy krawędzi siatki")
	game.cancel_placement()
	game.move_furniture(desk)
	_point(7)
	game.move_furniture(blocker)
	_point(8, false)
	_check(access.reopened.has(desk), "Przy przenoszeniu poprzednie pole jest dostępne w podglądzie")
	_point(8)
	_check(game.walks.closed_desks().is_empty(), "Zatwierdzony układ zgadza się z podglądem")


func _partition() -> void:
	var far_desk = _build(0, 17)
	var near_desk = _build(0, 29, true)
	for i in range(4,64,8):
		_build(2, i)
	_check(access.closed.is_empty(), "Oba biurka mają wolny bok")
	var worker: WorkerData = manager.candidates[0]
	manager.hire_worker(worker)
	var actor = game.walks.actors[worker]
	var start: Vector2 = actor.global_position
	var original: Array = actor.route.duplicate()
	game._begin_assignment(worker)
	_check(not access.visible and picker.visible, "Ostrzeżenia budowy nie zasłaniają wyboru biurka")
	_check(picker.routes[far_desk].is_empty(), "Przegroda uniemożliwia dojście mimo wolnego boku")
	_check(picker.preview_desk == near_desk and picker._line.size() > 1, "Domyślnie dostępna trasa")
	_check(picker._distance_text(1) == "Tuż obok" and picker._distance_text(2) == "1 pole", "Dystans do najbliższego stanowiska")
	_check(picker._distance_text(13) == "12 pól" and picker._distance_text(24) == "23 pola", "Odmiana liczby pól")
	_check(game.grid.get_child(17).hint == Hint.CAUTION, "Kolor pola niedostępnego stanowiska")
	game.walks._process(2.0)
	_check(actor.global_position == start and actor.route == original, "Pozycja i trasa pozostają stabilne w trakcie wyboru")
	picker.list.get_child(0).mouse_entered.emit()
	_check(picker.preview_desk == far_desk and picker._line.is_empty(), "Brak fikcyjnej trasy przez przegrodę")
	_check(picker.prompt.text.contains("bez marszu"), "Wyjaśnienie skutku przydziału")
	picker.badges.get_child(1).mouse_entered.emit()
	_check(picker.preview_desk == near_desk and not picker._line.is_empty(), "Podgląd po najechaniu na numer")
	_point(17, false)
	_check(picker.preview_desk == far_desk, "Podgląd myszą na planie")
	_point(29, false)
	var planned: Array = picker.routes[near_desk].duplicate()
	_check(planned.all(func(i): return i % 8 > 4), "Trasa nie przecina mebli")
	picker.list.get_child(1).pressed.emit()
	_check(worker.workplace_id == near_desk.workplace_id and actor.route == planned.slice(1), "Marsz zgodny z podglądem od pozycji startowej")
	_check(picker.routes.is_empty() and not picker.preview_desk and not picker.is_processing(), "Zamknięcie usuwa referencje i zatrzymuje rysowanie")
	_check(game.grid.get_children().all(func(cell): return cell.hint == Hint.CLEAR), "Czyszczenie oznaczeń")
	game.unassign_employee(near_desk)
	game._begin_assignment(worker)
	picker.badges.get_child(0).pressed.emit()
	_check(far_desk.has_worker() and not game.walks.actors.has(worker), "Dozwolony przydział bez marszu")


func _dead_end() -> void:
	# Pole 25 przed krzesłem jest wolne, ale otaczają je cztery meble.
	var desk = _build(0, 17)
	for i in [24,26,33]:
		_build(2, i)
	_build(3, 5)
	var worker: WorkerData = manager.candidates[0]
	manager.hire_worker(worker)
	game.assign_employee(worker, desk)
	for i in 300:
		game.walks.advance(0.05)
	game.unassign_employee(desk)
	var actor = game.walks.actors[worker]
	_check(actor.cell != 25 and actor.coffee, "Wyjście prowadzące do ekspresu zamiast ślepej wnęki")
	for i in 300:
		game.walks.advance(0.05)
	_check(actor.phase == actor.Phase.REST and game.walks._neighbors(5).has(actor.cell), "Pracownik dotarł do ekspresu")


func _approaches() -> void:
	var desk = _build(0, 27)
	var walks = game.walks
	for flipped in [false, true]:
		game.set_facing(desk, flipped)
		for entry in [19,26,28,35]:
			# Ustaw pracownika obok każdego boku, również za monitorem.
			var worker: WorkerData = manager.candidates[0]
			manager.hire_worker(worker)
			var actor = walks.actors[worker]
			actor.cell = entry
			actor.global_position = walks.points[entry]
			actor.route.clear()
			actor.phase = actor.Phase.REST
			var label := "Pole %d, odbicie %s. " % [entry, flipped]
			game._begin_assignment(worker)
			var plan: Array = picker.routes[desk]
			_check(plan == [entry], label + "Bez zbędnego obchodzenia biurka")
			var preview_canvas: Transform2D = game.get_canvas_transform()
			var guide: PackedVector2Array = picker._line.duplicate()
			_check(guide.size() > 2 and guide[0].is_equal_approx(game.get_canvas_transform() * actor.global_position), label + "Linia od stóp")
			picker.badges.get_child(0).pressed.emit()
			var chair = actor._chair
			var opposite: bool = (walks.points[entry].x > desk.global_position.x) != flipped
			_check((chair.length > 100.0) == opposite, label + "Obejście blatu tylko od strony monitora")
			var steps := false
			var pivot := false
			var sit := false
			var smooth := true
			var position: Vector2 = actor.global_position
			var max_error := 0.0
			for i in 200:
				if not walks.actors.has(worker):
					break
				steps = steps or actor._clip in [&"walk_front", &"walk_back"]
				pivot = pivot or actor._clip == &"turn"
				if actor._clip == &"rise":
					sit = true
					smooth = smooth and actor.global_position.distance_to(chair.seat) < 22
				else:
					var nearest := INF
					var current: Vector2 = preview_canvas * actor.global_position
					for p in guide:
						nearest = minf(nearest, current.distance_to(p))
					max_error = maxf(max_error, nearest)
				smooth = smooth and position.distance_to(actor.global_position) < 2.0
				position = actor.global_position
				walks.advance(0.01)
			_check(steps and pivot and sit, label + "Kroki, obrót, siadanie")
			_check(smooth and max_error < 4.0, label + "Płynne podejście zgodne z linią")
			_check(not walks.actors.has(worker) and desk.get_node("SeatedWorker").visible, label + "Jeden pracownik na krześle")
			manager.fire_worker(worker)
			game._set_views(true, false)


func _mid_step() -> void:
	var desk = _build(0, 27)
	var walks = game.walks
	var worker: WorkerData = manager.candidates[0]
	manager.hire_worker(worker)
	var actor = walks.actors[worker]
	game.assign_employee(worker, desk)
	walks.advance(0.1)
	var next: Vector2 = walks.points[actor.route.front()]
	var distance: float = actor.global_position.distance_to(next)
	_build(2, 0)
	walks.advance(0.05)
	_check(actor.global_position.distance_to(next) < distance, "Zmiana z dala od trasy nie cofa do środka pola")
	for i in 200:
		walks.advance(0.05)
	game.unassign_employee(desk)
	walks.advance(0.2)
	actor = walks.actors[worker]
	var position: Vector2 = actor.global_position
	game._begin_assignment(worker)
	_check(picker._line.size() == 2, "Szybki powrót nie prowadzi przez pole wyjściowe")
	picker.badges.get_child(0).pressed.emit()
	_check(actor.global_position.is_equal_approx(position), "Odwrócenie animacji bez zmiany położenia")
	walks.advance(0.25)
	_check(not walks.actors.has(worker) and desk.has_worker(), "Powrót po częściowym wstaniu")
